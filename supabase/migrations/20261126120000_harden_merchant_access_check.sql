 -- SebGo Pay : contrôle centralisé de l'accès marchand.
-- Migration additive : ne modifie aucune migration déjà appliquée.

BEGIN;

CREATE OR REPLACE FUNCTION public.is_merchant_onboarding_complete()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
    SELECT EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = auth.uid()
          AND p.role = 'merchant'
          AND p.is_active IS TRUE
          AND p.kyc_status = 'APPROVED'
          AND NULLIF(pg_catalog.btrim(p.full_name), '') IS NOT NULL
          AND NULLIF(pg_catalog.btrim(p.country_code), '') IS NOT NULL
          AND NULLIF(pg_catalog.btrim(p.currency), '') IS NOT NULL
          AND p.pin_hash IS NOT NULL
          AND pg_catalog.length(p.pin_hash) >= 50
    );
$function$;

REVOKE ALL ON FUNCTION public.is_merchant_onboarding_complete()
    FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.is_merchant_onboarding_complete()
    TO authenticated;

COMMIT;
