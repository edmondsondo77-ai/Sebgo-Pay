-- PIN personnel unique pour chaque compte SebGo Pay.
-- Migration additive : ne modifie aucune migration déjà appliquée.
BEGIN;

CREATE OR REPLACE FUNCTION public.has_account_pin_configured()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user_id uuid := auth.uid();
    v_configured boolean;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    SELECT p.pin_hash IS NOT NULL
       AND pg_catalog.length(p.pin_hash) >= 50
    INTO v_configured
    FROM public.profiles AS p
    WHERE p.id = v_user_id
      AND p.is_active = true;

    RETURN COALESCE(v_configured, false);
END;
$function$;

REVOKE ALL ON FUNCTION public.has_account_pin_configured()
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.has_account_pin_configured()
    TO authenticated;

CREATE OR REPLACE FUNCTION public.complete_customer_registration(
    p_full_name text,
    p_country_code text,
    p_currency text,
    p_pin text
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user_id uuid := auth.uid();
    v_role text;
    v_existing_pin_hash text;
    v_crypto_schema text;
    v_pin_hash text;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM auth.users AS u
        WHERE u.id = v_user_id
          AND u.phone_confirmed_at IS NOT NULL
          AND NULLIF(pg_catalog.btrim(u.phone), '') IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'PHONE_NOT_VERIFIED';
    END IF;

    IF p_pin IS NULL OR p_pin !~ '^[0-9]{4}$' THEN
        RAISE EXCEPTION 'INVALID_PIN';
    END IF;

    IF NULLIF(pg_catalog.btrim(p_full_name), '') IS NULL THEN
        RAISE EXCEPTION 'INVALID_NAME';
    END IF;

    IF NOT (
        (p_country_code IN ('BF','CI','SN','ML','BJ','TG','NE','GW') AND p_currency = 'XOF')
        OR (p_country_code = 'GH' AND p_currency = 'GHS')
        OR (p_country_code = 'NG' AND p_currency = 'NGN')
        OR (p_country_code = 'GN' AND p_currency = 'GNF')
        OR (p_country_code = 'GM' AND p_currency = 'GMD')
        OR (p_country_code = 'LR' AND p_currency = 'LRD')
        OR (p_country_code = 'SL' AND p_currency = 'SLL')
        OR (p_country_code = 'CV' AND p_currency = 'CVE')
    ) THEN
        RAISE EXCEPTION 'INVALID_COUNTRY_CURRENCY';
    END IF;

    SELECT p.role, p.pin_hash
    INTO v_role, v_existing_pin_hash
    FROM public.profiles AS p
    WHERE p.id = v_user_id
      AND p.is_active = true
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'PROFILE_NOT_FOUND_OR_INACTIVE';
    END IF;

    IF v_role IS DISTINCT FROM 'customer' THEN
        RAISE EXCEPTION 'CUSTOMER_ACCOUNT_REQUIRED';
    END IF;

    IF v_existing_pin_hash IS NOT NULL THEN
        RAISE EXCEPTION 'PIN_ALREADY_CONFIGURED';
    END IF;

    SELECT n.nspname
    INTO v_crypto_schema
    FROM pg_catalog.pg_proc AS g
    JOIN pg_catalog.pg_namespace AS n ON n.oid = g.pronamespace
    WHERE g.proname = 'gen_salt'
      AND g.pronargs = 2
      AND g.proargtypes[0] = 'text'::pg_catalog.regtype
      AND g.proargtypes[1] = 'integer'::pg_catalog.regtype
      AND EXISTS (
          SELECT 1 FROM pg_catalog.pg_proc AS c
          WHERE c.pronamespace = n.oid
            AND c.proname = 'crypt'
            AND c.pronargs = 2
            AND c.proargtypes[0] = 'text'::pg_catalog.regtype
            AND c.proargtypes[1] = 'text'::pg_catalog.regtype
      )
    ORDER BY CASE n.nspname WHEN 'extensions' THEN 0 WHEN 'public' THEN 1 ELSE 2 END
    LIMIT 1;

    IF v_crypto_schema IS NULL THEN
        RAISE EXCEPTION 'PGCRYPTO_NOT_FOUND';
    END IF;

    EXECUTE pg_catalog.format(
        'SELECT %1$I.crypt($1, %1$I.gen_salt($2, $3))',
        v_crypto_schema
    ) INTO v_pin_hash USING p_pin, 'bf', 12;

    IF v_pin_hash IS NULL OR pg_catalog.length(v_pin_hash) < 50 THEN
        RAISE EXCEPTION 'PIN_HASH_FAILED';
    END IF;

    UPDATE public.profiles
    SET full_name = pg_catalog.btrim(p_full_name),
        country_code = p_country_code,
        currency = p_currency,
        pin_hash = v_pin_hash,
        updated_at = pg_catalog.now()
    WHERE id = v_user_id
      AND role = 'customer'
      AND pin_hash IS NULL;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'CUSTOMER_REGISTRATION_FAILED';
    END IF;

    RETURN true;
END;
$function$;

REVOKE ALL ON FUNCTION public.complete_customer_registration(text, text, text, text)
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_customer_registration(text, text, text, text)
    TO authenticated;

-- L'ancien RPC créait le PIN pendant la demande marchand.
-- On supprime cette signature et on la remplace par une version sans PIN.
DROP FUNCTION IF EXISTS public.complete_merchant_onboarding(
    text, text, text, text, text, text, text, text
);

CREATE OR REPLACE FUNCTION public.complete_merchant_onboarding(
    p_business_name text,
    p_business_type text,
    p_registration_number text DEFAULT NULL,
    p_business_description text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user_id uuid := auth.uid();
    v_request_id uuid;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM auth.users AS u
        WHERE u.id = v_user_id
          AND u.phone_confirmed_at IS NOT NULL
          AND NULLIF(pg_catalog.btrim(u.phone), '') IS NOT NULL
    ) THEN
        RAISE EXCEPTION 'PHONE_NOT_VERIFIED';
    END IF;

    IF NULLIF(pg_catalog.btrim(p_business_name), '') IS NULL THEN
        RAISE EXCEPTION 'INVALID_BUSINESS_NAME';
    END IF;
    IF NULLIF(pg_catalog.btrim(p_business_type), '') IS NULL THEN
        RAISE EXCEPTION 'INVALID_BUSINESS_TYPE';
    END IF;

    PERFORM 1
    FROM public.profiles AS p
    WHERE p.id = v_user_id
      AND p.role = 'customer'
      AND p.is_active = true
      AND p.pin_hash IS NOT NULL
      AND pg_catalog.length(p.pin_hash) >= 50
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'ACTIVE_CUSTOMER_WITH_ACCOUNT_PIN_REQUIRED';
    END IF;

    UPDATE public.profiles
    SET kyc_status = 'PENDING', updated_at = pg_catalog.now()
    WHERE id = v_user_id AND role = 'customer';

    INSERT INTO public.merchant_onboarding_requests (
        user_id, business_name, business_type,
        registration_number, business_description
    ) VALUES (
        v_user_id,
        pg_catalog.btrim(p_business_name),
        pg_catalog.btrim(p_business_type),
        NULLIF(pg_catalog.btrim(p_registration_number), ''),
        NULLIF(pg_catalog.btrim(p_business_description), '')
    )
    ON CONFLICT (user_id) WHERE status = 'PENDING'
    DO UPDATE SET
        business_name = EXCLUDED.business_name,
        business_type = EXCLUDED.business_type,
        registration_number = EXCLUDED.registration_number,
        business_description = EXCLUDED.business_description,
        submitted_at = pg_catalog.now(),
        updated_at = pg_catalog.now()
    RETURNING id INTO v_request_id;

    RETURN v_request_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.complete_merchant_onboarding(text, text, text, text)
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_merchant_onboarding(text, text, text, text)
    TO authenticated;

COMMIT;
