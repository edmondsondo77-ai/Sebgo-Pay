
BEGIN;

-- =========================================================
-- 1. Nouveau rôle par défaut
-- Les profils déjà existants ne sont pas modifiés.
-- =========================================================

ALTER TABLE public.profiles
    ALTER COLUMN role SET DEFAULT 'customer';

-- =========================================================
-- 2. Demandes d'onboarding marchand
-- =========================================================

CREATE TABLE IF NOT EXISTS public.merchant_onboarding_requests (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),

    user_id uuid NOT NULL
        REFERENCES public.profiles(id) ON DELETE RESTRICT,

    business_name text NOT NULL,
    business_type text NOT NULL,
    registration_number text,
    business_description text,

    status text NOT NULL DEFAULT 'PENDING'
        CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED')),

    submitted_at timestamptz NOT NULL DEFAULT now(),
    reviewed_at timestamptz,

    reviewed_by uuid
        REFERENCES public.profiles(id) ON DELETE RESTRICT,

    rejection_reason text,

    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),

    CONSTRAINT merchant_onboarding_business_name_check
        CHECK (length(btrim(business_name)) > 0),

    CONSTRAINT merchant_onboarding_business_type_check
        CHECK (length(btrim(business_type)) > 0)
);

-- Une seule demande en attente par utilisateur.
CREATE UNIQUE INDEX IF NOT EXISTS
    merchant_onboarding_one_pending_per_user
ON public.merchant_onboarding_requests(user_id)
WHERE status = 'PENDING';

CREATE INDEX IF NOT EXISTS
    merchant_onboarding_status_idx
ON public.merchant_onboarding_requests(status);

CREATE INDEX IF NOT EXISTS
    merchant_onboarding_user_idx
ON public.merchant_onboarding_requests(user_id);

-- =========================================================
-- 3. Registre des administrateurs
-- L'ajout d'un administrateur sera manuel et contrôlé.
-- =========================================================

CREATE TABLE IF NOT EXISTS public.admin_users (
    user_id uuid PRIMARY KEY
        REFERENCES public.profiles(id) ON DELETE RESTRICT,

    is_active boolean NOT NULL DEFAULT true,
    created_at timestamptz NOT NULL DEFAULT now()
);

-- =========================================================
-- 4. Sécurité RLS des nouvelles tables
-- =========================================================

ALTER TABLE public.merchant_onboarding_requests
    ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.admin_users
    ENABLE ROW LEVEL SECURITY;

-- Aucun accès direct aux tables par les utilisateurs.
REVOKE ALL ON TABLE public.merchant_onboarding_requests
    FROM PUBLIC, anon, authenticated, service_role;

REVOKE ALL ON TABLE public.admin_users
    FROM PUBLIC, anon, authenticated, service_role;

-- =========================================================
-- 5. Création des nouveaux profils comme clients
-- =========================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
    INSERT INTO public.profiles (
        id,
        phone,
        role,
        updated_at
    )
    VALUES (
        NEW.id,
        NEW.phone,
        'customer',
        pg_catalog.now()
    )
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$function$;

REVOKE ALL ON FUNCTION public.handle_new_user()
    FROM PUBLIC, anon, authenticated, service_role;

-- =========================================================
-- 6. Remplacement de l'ancien onboarding
-- L'ancien RPC à quatre paramètres est supprimé.
-- =========================================================

DROP FUNCTION IF EXISTS public.complete_merchant_onboarding(
    text, text, text, text
);

CREATE OR REPLACE FUNCTION public.complete_merchant_onboarding(
    p_full_name text,
    p_country_code text,
    p_currency text,
    p_pin text,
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
    v_user_id uuid;
    v_crypto_schema text;
    v_pin_hash text;
    v_existing_pin_hash text;
    v_role text;
    v_request_id uuid;
BEGIN
    v_user_id := auth.uid();

    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM auth.users AS u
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

    IF NULLIF(pg_catalog.btrim(p_business_name), '') IS NULL THEN
        RAISE EXCEPTION 'INVALID_BUSINESS_NAME';
    END IF;

    IF NULLIF(pg_catalog.btrim(p_business_type), '') IS NULL THEN
        RAISE EXCEPTION 'INVALID_BUSINESS_TYPE';
    END IF;

    IF NOT (
        (p_country_code IN ('BF','CI','SN','ML','BJ','TG','NE','GW')
            AND p_currency = 'XOF')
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

    SELECT p.pin_hash, p.role
    INTO v_existing_pin_hash, v_role
    FROM public.profiles AS p
    WHERE p.id = v_user_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'PROFILE_NOT_FOUND';
    END IF;

    IF v_role IS DISTINCT FROM 'customer' THEN
        RAISE EXCEPTION 'CUSTOMER_ACCOUNT_REQUIRED';
    END IF;

    IF v_existing_pin_hash IS NOT NULL THEN
        RAISE EXCEPTION 'PIN_ALREADY_CONFIGURED';
    END IF;

    -- Localiser pgcrypto.
    SELECT n.nspname
    INTO v_crypto_schema
    FROM pg_catalog.pg_proc AS g
    JOIN pg_catalog.pg_namespace AS n
        ON n.oid = g.pronamespace
    WHERE g.proname = 'gen_salt'
      AND g.pronargs = 2
      AND g.proargtypes[0] = 'text'::pg_catalog.regtype
      AND g.proargtypes[1] = 'integer'::pg_catalog.regtype
      AND EXISTS (
          SELECT 1
          FROM pg_catalog.pg_proc AS c
          WHERE c.pronamespace = n.oid
            AND c.proname = 'crypt'
            AND c.pronargs = 2
            AND c.proargtypes[0] = 'text'::pg_catalog.regtype
            AND c.proargtypes[1] = 'text'::pg_catalog.regtype
      )
    ORDER BY
        CASE n.nspname
            WHEN 'extensions' THEN 0
            WHEN 'public' THEN 1
            ELSE 2
        END
    LIMIT 1;

    IF v_crypto_schema IS NULL THEN
        RAISE EXCEPTION 'PGCRYPTO_NOT_FOUND';
    END IF;

    EXECUTE pg_catalog.format(
        'SELECT %1$I.crypt($1, %1$I.gen_salt($2, $3))',
        v_crypto_schema
    )
    INTO v_pin_hash
    USING p_pin, 'bf', 12;

    IF v_pin_hash IS NULL
       OR pg_catalog.length(v_pin_hash) < 50 THEN
        RAISE EXCEPTION 'PIN_HASH_FAILED';
    END IF;

    -- Le profil reste client pendant l'examen administratif.
    UPDATE public.profiles
    SET
        full_name = pg_catalog.btrim(p_full_name),
        country_code = p_country_code,
        currency = p_currency,
        pin_hash = v_pin_hash,
        kyc_status = 'PENDING',
        updated_at = pg_catalog.now()
    WHERE id = v_user_id
      AND role = 'customer';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'PROFILE_UPDATE_FAILED';
    END IF;

    -- Création ou actualisation de la demande en attente.
    INSERT INTO public.merchant_onboarding_requests (
        user_id,
        business_name,
        business_type,
        registration_number,
        business_description
    )
    VALUES (
        v_user_id,
        pg_catalog.btrim(p_business_name),
        pg_catalog.btrim(p_business_type),
        NULLIF(pg_catalog.btrim(p_registration_number), ''),
        NULLIF(pg_catalog.btrim(p_business_description), '')
    )
    ON CONFLICT (user_id)
    WHERE status = 'PENDING'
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

REVOKE ALL ON FUNCTION public.complete_merchant_onboarding(
    text, text, text, text, text, text, text, text
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.complete_merchant_onboarding(
    text, text, text, text, text, text, text, text
) TO authenticated;

-- =========================================================
-- 7. Décision administrative
-- =========================================================

CREATE OR REPLACE FUNCTION public.review_merchant_onboarding_request(
    p_request_id uuid,
    p_decision text,
    p_rejection_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_admin_id uuid;
    v_user_id uuid;
    v_status text;
    v_pin_hash text;
    v_is_active boolean;
BEGIN
    v_admin_id := auth.uid();

    IF v_admin_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.admin_users AS a
        WHERE a.user_id = v_admin_id
          AND a.is_active = true
    ) THEN
        RAISE EXCEPTION 'ADMIN_REQUIRED';
    END IF;

    IF p_decision NOT IN ('APPROVED', 'REJECTED') THEN
        RAISE EXCEPTION 'INVALID_DECISION';
    END IF;

    IF p_decision = 'REJECTED'
       AND NULLIF(pg_catalog.btrim(p_rejection_reason), '') IS NULL THEN
        RAISE EXCEPTION 'REJECTION_REASON_REQUIRED';
    END IF;

    SELECT r.user_id, r.status
    INTO v_user_id, v_status
    FROM public.merchant_onboarding_requests AS r
    WHERE r.id = p_request_id
    FOR UPDATE;

    IF NOT FOUND OR v_status <> 'PENDING' THEN
        RAISE EXCEPTION 'REQUEST_NOT_PENDING';
    END IF;

    SELECT p.pin_hash, p.is_active
    INTO v_pin_hash, v_is_active
    FROM public.profiles AS p
    WHERE p.id = v_user_id
      AND p.role = 'customer'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'CUSTOMER_PROFILE_NOT_FOUND';
    END IF;

    IF p_decision = 'APPROVED' THEN
        IF v_pin_hash IS NULL OR pg_catalog.length(v_pin_hash) < 50 THEN
            RAISE EXCEPTION 'MERCHANT_PIN_NOT_CONFIGURED';
        END IF;

        IF v_is_active IS DISTINCT FROM true THEN
            RAISE EXCEPTION 'ACCOUNT_INACTIVE';
        END IF;

        UPDATE public.profiles
        SET
            role = 'merchant',
            kyc_status = 'APPROVED',
            updated_at = pg_catalog.now()
        WHERE id = v_user_id
          AND role = 'customer';
    ELSE
        UPDATE public.profiles
        SET
            kyc_status = 'REJECTED',
            updated_at = pg_catalog.now()
        WHERE id = v_user_id
          AND role = 'customer';
    END IF;

    UPDATE public.merchant_onboarding_requests
    SET
        status = p_decision,
        reviewed_at = pg_catalog.now(),
        reviewed_by = v_admin_id,
        rejection_reason = CASE
            WHEN p_decision = 'REJECTED'
            THEN pg_catalog.btrim(p_rejection_reason)
            ELSE NULL
        END,
        updated_at = pg_catalog.now()
    WHERE id = p_request_id;
END;
$function$;

REVOKE ALL ON FUNCTION public.review_merchant_onboarding_request(
    uuid, text, text
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.review_merchant_onboarding_request(
    uuid, text, text
) TO authenticated;

-- =========================================================
-- 8. Vérification du PIN marchand
-- Ajout du contrôle rôle + activation.
-- Les autres protections anti-bruteforce sont conservées.
-- =========================================================

CREATE OR REPLACE FUNCTION public.verify_merchant_pin(p_pin text)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user_id uuid;
    v_stored_hash text;
    v_crypto_schema text;
    v_matches boolean := false;
    v_failed_attempts integer;
    v_locked_until timestamptz;
BEGIN
    v_user_id := auth.uid();

    IF v_user_id IS NULL THEN
        RETURN false;
    END IF;

    -- Un client ou un compte suspendu ne peut pas utiliser
    -- la vérification du PIN marchand.
    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = v_user_id
          AND p.role = 'merchant'
          AND p.is_active IS TRUE
          AND p.kyc_status = 'APPROVED'
    ) THEN
        RETURN false;
    END IF;

    INSERT INTO public.merchant_pin_security (user_id)
    VALUES (v_user_id)
    ON CONFLICT (user_id) DO NOTHING;

    SELECT s.failed_attempts, s.locked_until
    INTO v_failed_attempts, v_locked_until
    FROM public.merchant_pin_security AS s
    WHERE s.user_id = v_user_id
    FOR UPDATE;

    IF v_locked_until IS NOT NULL
       AND v_locked_until > pg_catalog.now() THEN
        RETURN false;
    END IF;

    IF v_locked_until IS NOT NULL
       AND v_locked_until <= pg_catalog.now() THEN
        UPDATE public.merchant_pin_security
        SET
            failed_attempts = 0,
            locked_until = NULL,
            updated_at = pg_catalog.now()
        WHERE user_id = v_user_id;

        v_failed_attempts := 0;
    END IF;

    SELECT p.pin_hash
    INTO v_stored_hash
    FROM public.profiles AS p
    WHERE p.id = v_user_id;

    SELECT n.nspname
    INTO v_crypto_schema
    FROM pg_catalog.pg_proc AS g
    JOIN pg_catalog.pg_namespace AS n
      ON n.oid = g.pronamespace
    WHERE g.proname = 'gen_salt'
      AND g.proargtypes[0] = 'text'::pg_catalog.regtype
      AND EXISTS (
          SELECT 1
          FROM pg_catalog.pg_proc AS c
          WHERE c.pronamespace = n.oid
            AND c.proname = 'crypt'
            AND c.pronargs = 2
            AND c.proargtypes[0] = 'text'::pg_catalog.regtype
            AND c.proargtypes[1] = 'text'::pg_catalog.regtype
      )
    ORDER BY CASE n.nspname
        WHEN 'extensions' THEN 0
        WHEN 'public' THEN 1
        ELSE 2
    END
    LIMIT 1;

    IF v_crypto_schema IS NULL THEN
        RAISE EXCEPTION 'PGCRYPTO_NOT_FOUND';
    END IF;

    IF p_pin IS NOT NULL
       AND p_pin ~ '^[0-9]{4}$'
       AND v_stored_hash IS NOT NULL
       AND pg_catalog.length(v_stored_hash) >= 50 THEN

        EXECUTE pg_catalog.format(
            'SELECT %I.crypt($1, $2) = $2',
            v_crypto_schema
        )
        INTO v_matches
        USING p_pin, v_stored_hash;

        v_matches := COALESCE(v_matches, false);
    END IF;

    IF v_matches THEN
        UPDATE public.merchant_pin_security
        SET
            failed_attempts = 0,
            locked_until = NULL,
            updated_at = pg_catalog.now()
        WHERE user_id = v_user_id;

        RETURN true;
    END IF;

    v_failed_attempts := COALESCE(v_failed_attempts, 0) + 1;

    UPDATE public.merchant_pin_security
    SET
        failed_attempts = v_failed_attempts,
        locked_until = CASE
            WHEN v_failed_attempts >= 5
            THEN pg_catalog.now() + interval '15 minutes'
            ELSE NULL
        END,
        updated_at = pg_catalog.now()
    WHERE user_id = v_user_id;

    RETURN false;
END;
$function$;

REVOKE ALL ON FUNCTION public.verify_merchant_pin(text)
    FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.verify_merchant_pin(text)
    TO authenticated;

COMMIT;
