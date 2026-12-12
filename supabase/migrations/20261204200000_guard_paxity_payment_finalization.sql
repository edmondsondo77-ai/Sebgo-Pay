-- SebGo Pay
-- EmpÃªcher la finalisation automatique d'une tentative lorsque
-- sa facture est dÃ©jÃ  signalÃ©e pour rapprochement manuel.
-- Migration locale prÃ©parÃ©e : ne pas appliquer sans validation.

BEGIN;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) RENAME TO finalize_paxity_payment_attempt_legacy_20261204;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) RENAME TO finalize_paxity_payment_attempt_legacy_20261204;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt_legacy_20261204(
    uuid, text, text, text, text
) FROM PUBLIC, anon, authenticated, service_role;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt_legacy_20261204(
    uuid, text, text, timestamptz, text, text, text
) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt_legacy_20261204(
    uuid, text, text, text, text
) TO postgres;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt_legacy_20261204(
    uuid, text, text, timestamptz, text, text, text
) TO postgres;

CREATE FUNCTION public.finalize_paxity_payment_attempt(
    p_attempt_id uuid,
    p_provider_transaction_id text,
    p_buyer_phone text,
    p_buyer_country text,
    p_payment_method text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_escrow_id uuid;
    v_escrow public.escrow%ROWTYPE;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
BEGIN
    SELECT a.escrow_id
      INTO v_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND OR v_escrow_id IS NULL THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    SELECT *
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    SELECT *
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    IF v_escrow.reconciliation_required THEN
        UPDATE public.paxity_payment_attempts
           SET status = CASE
                   WHEN status = 'SUCCEEDED' THEN status
                   ELSE 'RECONCILIATION_REQUIRED'
               END,
               updated_at = pg_catalog.now()
         WHERE id = p_attempt_id;

        BEGIN
            IF p_provider_transaction_id IS NOT NULL
               AND pg_catalog.length(p_provider_transaction_id) <= 200
               AND p_provider_transaction_id !~ '[[:cntrl:]]' THEN
                UPDATE public.paxity_payment_attempts
                   SET provider_transaction_id = COALESCE(
                           provider_transaction_id,
                           p_provider_transaction_id
                       ),
                       updated_at = pg_catalog.now()
                 WHERE id = p_attempt_id;
            END IF;
        EXCEPTION
            WHEN unique_violation THEN
                RAISE WARNING
                    'Paxity transaction ID conflict; reconciliation remains required.';
        END;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'REQUIRES_RECONCILIATION',
            'status', 'REQUIRES_RECONCILIATION',
            'automatic_confirmation', false,
            'attempt_id', p_attempt_id
        );
    END IF;

    RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
        p_attempt_id,
        p_provider_transaction_id,
        p_buyer_phone,
        p_buyer_country,
        p_payment_method
    );
END;
$function$;

CREATE FUNCTION public.finalize_paxity_payment_attempt(
    p_attempt_id uuid,
    p_provider_transaction_id text,
    p_checkout_url text,
    p_expires_at timestamptz,
    p_buyer_phone text,
    p_buyer_country text,
    p_payment_method text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_escrow_id uuid;
    v_escrow public.escrow%ROWTYPE;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
BEGIN
    SELECT a.escrow_id
      INTO v_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND OR v_escrow_id IS NULL THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_checkout_url,
            p_expires_at,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    SELECT *
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_checkout_url,
            p_expires_at,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    SELECT *
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
            p_attempt_id,
            p_provider_transaction_id,
            p_checkout_url,
            p_expires_at,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    IF v_escrow.reconciliation_required THEN
        UPDATE public.paxity_payment_attempts
           SET status = CASE
                   WHEN status = 'SUCCEEDED' THEN status
                   ELSE 'RECONCILIATION_REQUIRED'
               END,
               checkout_url = CASE
                   WHEN p_checkout_url LIKE 'https://%'
                    AND pg_catalog.length(p_checkout_url) <= 2048
                    AND p_checkout_url !~ '[[:cntrl:]]'
                   THEN COALESCE(checkout_url, p_checkout_url)
                   ELSE checkout_url
               END,
               expires_at = COALESCE(expires_at, p_expires_at),
               updated_at = pg_catalog.now()
         WHERE id = p_attempt_id;

        BEGIN
            IF p_provider_transaction_id IS NOT NULL
               AND pg_catalog.length(p_provider_transaction_id) <= 200
               AND p_provider_transaction_id !~ '[[:cntrl:]]' THEN
                UPDATE public.paxity_payment_attempts
                   SET provider_transaction_id = COALESCE(
                           provider_transaction_id,
                           p_provider_transaction_id
                       ),
                       updated_at = pg_catalog.now()
                 WHERE id = p_attempt_id;
            END IF;
        EXCEPTION
            WHEN unique_violation THEN
                RAISE WARNING
                    'Paxity transaction ID conflict; reconciliation remains required.';
        END;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'REQUIRES_RECONCILIATION',
            'status', 'REQUIRES_RECONCILIATION',
            'automatic_confirmation', false,
            'attempt_id', p_attempt_id
        );
    END IF;

    RETURN public.finalize_paxity_payment_attempt_legacy_20261204(
        p_attempt_id,
        p_provider_transaction_id,
        p_checkout_url,
        p_expires_at,
        p_buyer_phone,
        p_buyer_country,
        p_payment_method
    );
END;
$function$;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) OWNER TO postgres;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) FROM PUBLIC, anon, authenticated;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) TO service_role;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) TO service_role;

COMMIT;