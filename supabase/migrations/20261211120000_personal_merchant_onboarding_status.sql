BEGIN;

-- =========================================================
-- 1. Consultation personnelle de la demande marchande
-- =========================================================

CREATE OR REPLACE FUNCTION public.get_my_merchant_onboarding_request()
RETURNS TABLE (
    request_id uuid,
    business_name text,
    business_type text,
    request_status text,
    submitted_at timestamptz,
    rejection_reason text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_user_id uuid := auth.uid();
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    RETURN QUERY
    SELECT
        r.id,
        r.business_name,
        r.business_type,
        r.status,
        r.submitted_at,
        r.rejection_reason
    FROM public.merchant_onboarding_requests AS r
    WHERE r.user_id = v_user_id
    ORDER BY r.submitted_at DESC, r.id DESC
    LIMIT 1;
END;
$function$;

REVOKE ALL ON FUNCTION public.get_my_merchant_onboarding_request()
    FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.get_my_merchant_onboarding_request()
    TO authenticated;


-- =========================================================
-- 2. Soumission protégée contre la modification d'un dossier
--    PENDING et contre une nouvelle demande après APPROVED.
-- =========================================================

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
        SELECT 1
        FROM auth.users AS u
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

    -- Le verrou du profil sérialise les soumissions d'un même compte.
    PERFORM 1
    FROM public.profiles AS p
    WHERE p.id = v_user_id
      AND p.role = 'customer'
      AND p.is_active IS TRUE
      AND p.pin_hash IS NOT NULL
      AND pg_catalog.length(p.pin_hash) >= 50
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'ACTIVE_CUSTOMER_WITH_ACCOUNT_PIN_REQUIRED';
    END IF;

    -- Un dossier en attente ne peut jamais être remplacé.
    IF EXISTS (
        SELECT 1
        FROM public.merchant_onboarding_requests AS r
        WHERE r.user_id = v_user_id
          AND r.status = 'PENDING'
    ) THEN
        RAISE EXCEPTION 'MERCHANT_APPLICATION_ALREADY_PENDING';
    END IF;

    -- Une demande déjà approuvée ne doit pas être resoumise.
    IF EXISTS (
        SELECT 1
        FROM public.merchant_onboarding_requests AS r
        WHERE r.user_id = v_user_id
          AND r.status = 'APPROVED'
    ) THEN
        RAISE EXCEPTION 'MERCHANT_APPLICATION_ALREADY_APPROVED';
    END IF;

    UPDATE public.profiles
    SET
        kyc_status = 'PENDING',
        updated_at = pg_catalog.now()
    WHERE id = v_user_id
      AND role = 'customer'
      AND is_active IS TRUE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'CUSTOMER_PROFILE_UPDATE_FAILED';
    END IF;

    -- Une nouvelle ligne est créée après un rejet.
    -- Aucune ancienne demande n'est supprimée ou écrasée.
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
    RETURNING id INTO v_request_id;

    RETURN v_request_id;
END;
$function$;

-- Les privileges existants de complete_merchant_onboarding sont conserves.

COMMIT;