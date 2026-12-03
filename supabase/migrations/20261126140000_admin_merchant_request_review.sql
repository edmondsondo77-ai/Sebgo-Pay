-- SebGo Pay : consultation sécurisée et contrôle renforcé des administrateurs.
-- Migration additive : ne modifie aucune migration déjà appliquée.
-- Déploiement uniquement après vérification de l'historique distant.

BEGIN;

-- =========================================================
-- 1. Consultation des demandes marchandes par les admins actifs
-- =========================================================

CREATE OR REPLACE FUNCTION public.list_merchant_onboarding_requests(
    p_status text DEFAULT 'PENDING',
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0
)
RETURNS TABLE (
    request_id uuid,
    user_id uuid,
    business_name text,
    business_type text,
    registration_number text,
    business_description text,
    request_status text,
    submitted_at timestamptz,
    reviewed_at timestamptz,
    reviewed_by uuid,
    rejection_reason text
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_admin_id uuid := auth.uid();
BEGIN
    IF v_admin_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.admin_users AS a
        JOIN public.profiles AS admin_profile
          ON admin_profile.id = a.user_id
        WHERE a.user_id = v_admin_id
          AND a.is_active IS TRUE
          AND admin_profile.is_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'ADMIN_REQUIRED';
    END IF;

    IF p_status IS NOT NULL
       AND p_status NOT IN ('PENDING', 'APPROVED', 'REJECTED') THEN
        RAISE EXCEPTION 'INVALID_REQUEST_STATUS';
    END IF;

    IF p_limit IS NULL OR p_limit < 1 OR p_limit > 100 THEN
        RAISE EXCEPTION 'INVALID_LIMIT';
    END IF;

    IF p_offset IS NULL OR p_offset < 0 THEN
        RAISE EXCEPTION 'INVALID_OFFSET';
    END IF;

    RETURN QUERY
    SELECT
        r.id,
        r.user_id,
        r.business_name,
        r.business_type,
        r.registration_number,
        r.business_description,
        r.status,
        r.submitted_at,
        r.reviewed_at,
        r.reviewed_by,
        r.rejection_reason
    FROM public.merchant_onboarding_requests AS r
    WHERE p_status IS NULL OR r.status = p_status
    ORDER BY r.submitted_at DESC, r.id DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$function$;

REVOKE ALL ON FUNCTION public.list_merchant_onboarding_requests(
    text, integer, integer
) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.list_merchant_onboarding_requests(
    text, integer, integer
) TO authenticated;


-- =========================================================
-- 2. Renforcement de la décision administrative
-- L'admin doit être actif dans admin_users ET profiles.
-- Le PIN du demandeur n'est jamais modifié ici.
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
    v_admin_id uuid := auth.uid();
    v_user_id uuid;
    v_status text;
    v_pin_hash text;
    v_is_active boolean;
BEGIN
    IF v_admin_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.admin_users AS a
        JOIN public.profiles AS admin_profile
          ON admin_profile.id = a.user_id
        WHERE a.user_id = v_admin_id
          AND a.is_active IS TRUE
          AND admin_profile.is_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'ADMIN_REQUIRED';
    END IF;

    IF p_decision IS NULL
       OR p_decision NOT IN ('APPROVED', 'REJECTED') THEN
        RAISE EXCEPTION 'INVALID_DECISION';
    END IF;

    IF p_request_id IS NULL THEN
        RAISE EXCEPTION 'REQUEST_ID_REQUIRED';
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
            RAISE EXCEPTION 'ACCOUNT_PIN_NOT_CONFIGURED';
        END IF;

        IF v_is_active IS DISTINCT FROM TRUE THEN
            RAISE EXCEPTION 'ACCOUNT_INACTIVE';
        END IF;

        UPDATE public.profiles
        SET
            role = 'merchant',
            kyc_status = 'APPROVED',
            updated_at = pg_catalog.now()
        WHERE id = v_user_id
          AND role = 'customer';

        IF NOT FOUND THEN
            RAISE EXCEPTION 'MERCHANT_APPROVAL_FAILED';
        END IF;
    ELSE
        UPDATE public.profiles
        SET
            kyc_status = 'REJECTED',
            updated_at = pg_catalog.now()
        WHERE id = v_user_id
          AND role = 'customer';

        IF NOT FOUND THEN
            RAISE EXCEPTION 'MERCHANT_REJECTION_FAILED';
        END IF;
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

COMMIT;
