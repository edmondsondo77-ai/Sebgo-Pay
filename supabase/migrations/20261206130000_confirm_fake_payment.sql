BEGIN;

CREATE OR REPLACE FUNCTION public.confirm_fake_payment_atomic(
    p_attempt_id uuid,
    p_provider_transaction_id text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_initial_escrow_id uuid;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_escrow public.escrow%ROWTYPE;
BEGIN
    SELECT a.escrow_id
      INTO v_initial_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ATTEMPT_NOT_FOUND');
    END IF;

    IF v_initial_escrow_id IS NULL THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_NOT_FOUND');
    END IF;

    SELECT e.*
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_initial_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_NOT_FOUND');
    END IF;

    SELECT a.*
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ATTEMPT_NOT_FOUND');
    END IF;

    IF v_attempt.provider_name IS DISTINCT FROM 'FAKE'
       OR v_attempt.escrow_id IS DISTINCT FROM v_initial_escrow_id
       OR v_escrow.channel IS DISTINCT FROM 'FAKE'
    THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PROVIDER_MISMATCH');
    END IF;

    IF v_attempt.provider_transaction_id IS DISTINCT FROM
       ('FAKE-' || p_attempt_id::text)
       OR p_provider_transaction_id IS DISTINCT FROM
       ('FAKE-' || p_attempt_id::text)
    THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_TRANSACTION_ID_MISMATCH'
        );
    END IF;

    IF v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_ESCROW_MISMATCH'
        );
    END IF;

    IF v_escrow.status = 'COMPLETED'
       AND v_attempt.status = 'SUCCEEDED'
    THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ALREADY_CONFIRMED');
    END IF;

    IF v_escrow.reconciliation_required IS DISTINCT FROM false THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED'
        );
    END IF;

    IF v_escrow.status IS DISTINCT FROM 'PENDING'
       OR v_attempt.status IS DISTINCT FROM 'PENDING'
    THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PAYMENT_STATE'
        );
    END IF;

    IF v_escrow.amount IS NULL
       OR v_escrow.amount <= 0
       OR v_escrow.currency IS NULL
       OR pg_catalog.btrim(v_escrow.currency) = ''
    THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_ESCROW_AMOUNT_OR_CURRENCY'
        );
    END IF;

    IF v_escrow.paid_amount IS NOT NULL
       AND v_escrow.paid_amount IS DISTINCT FROM v_escrow.amount
    THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PAID_AMOUNT_CONFLICT');
    END IF;

    IF v_escrow.paid_currency IS NOT NULL
       AND pg_catalog.upper(v_escrow.paid_currency)
           IS DISTINCT FROM pg_catalog.upper(v_escrow.currency)
    THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PAID_CURRENCY_CONFLICT');
    END IF;

    UPDATE public.escrow
       SET status = 'COMPLETED',
           paid_amount = amount,
           paid_currency = currency,
           updated_at = pg_catalog.now()
     WHERE id = v_escrow.id
       AND status = 'PENDING'
       AND reconciliation_required = false;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_STATE_CHANGED');
    END IF;

    UPDATE public.paxity_payment_attempts
       SET status = 'SUCCEEDED',
           updated_at = pg_catalog.now()
     WHERE id = p_attempt_id
       AND provider_name = 'FAKE'
       AND status = 'PENDING';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAKE_ATTEMPT_STATE_CHANGED';
    END IF;

    RETURN pg_catalog.jsonb_build_object(
        'result', 'CONFIRMED',
        'amount', v_escrow.amount,
        'currency', v_escrow.currency
    );
END;
$function$;

ALTER FUNCTION public.confirm_fake_payment_atomic(uuid, text)
    OWNER TO postgres;

REVOKE ALL ON FUNCTION public.confirm_fake_payment_atomic(uuid, text)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.confirm_fake_payment_atomic(uuid, text)
    TO service_role;

COMMIT;