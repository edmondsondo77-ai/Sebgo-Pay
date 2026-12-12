CREATE OR REPLACE FUNCTION public.reserve_paxity_payment_attempt(
    p_payment_token text,
    p_idempotency_key text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_escrow public.escrow%ROWTYPE;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_status text;
BEGIN
    IF p_payment_token IS NULL
       OR pg_catalog.btrim(p_payment_token) = ''
       OR p_idempotency_key IS NULL
       OR pg_catalog.btrim(p_idempotency_key) = '' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PARAMETERS'
        );
    END IF;

    SELECT *
    INTO v_escrow
    FROM public.escrow
    WHERE payment_token = p_payment_token
    FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_NOT_FOUND'
        );
    END IF;

    v_status := pg_catalog.upper(
        COALESCE(v_escrow.status, '')
    );

    IF v_status = 'COMPLETED' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ALREADY_PAID'
        );
    END IF;

    IF v_status NOT IN ('PENDING', 'FAILED', 'EXPIRED') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_NOT_AVAILABLE'
        );
    END IF;

    -- Validation financière avant toute réservation.
    IF v_escrow.amount IS NULL
       OR v_escrow.amount <= 0
       OR v_escrow.amount <> pg_catalog.trunc(v_escrow.amount)
       OR v_escrow.amount > 9007199254740991 THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_INVOICE_AMOUNT'
        );
    END IF;

    IF pg_catalog.upper(
        pg_catalog.btrim(COALESCE(v_escrow.currency, ''))
    ) NOT IN ('XOF', 'XAF') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'UNSUPPORTED_INVOICE_CURRENCY'
        );
    END IF;

    SELECT *
    INTO v_attempt
    FROM public.paxity_payment_attempts
    WHERE escrow_id = v_escrow.id
      AND status IN ('CREATING', 'PENDING')
    ORDER BY created_at DESC
    LIMIT 1
    FOR UPDATE;

    IF FOUND THEN
        IF v_attempt.status = 'CREATING' THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'CREATION_IN_PROGRESS',
                'attempt', pg_catalog.to_jsonb(v_attempt)
            );
        END IF;

        IF v_attempt.status = 'PENDING' THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'EXISTING_PENDING',
                'attempt', pg_catalog.to_jsonb(v_attempt),
                'amount', v_escrow.amount,
                'currency', v_escrow.currency
            );
        END IF;
    END IF;

    INSERT INTO public.paxity_payment_attempts (
        escrow_id,
        payment_token,
        idempotency_key,
        status
    )
    VALUES (
        v_escrow.id,
        v_escrow.payment_token,
        p_idempotency_key,
        'CREATING'
    )
    RETURNING *
    INTO v_attempt;

    RETURN pg_catalog.jsonb_build_object(
        'result', 'CREATED',
        'attempt', pg_catalog.to_jsonb(v_attempt),
        'amount', v_escrow.amount,
        'currency', v_escrow.currency
    );

EXCEPTION
    WHEN unique_violation THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_ATTEMPT_CONFLICT'
        );
END;
$function$;

ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text)
    OWNER TO postgres;

REVOKE ALL ON FUNCTION public.reserve_paxity_payment_attempt(text, text)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.reserve_paxity_payment_attempt(text, text)
    TO service_role;