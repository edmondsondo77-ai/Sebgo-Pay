BEGIN;

-- ============================================================
-- SEBGO PAY - INTERVENTION 009
-- Cohérence atomique facture / tentative / transaction FAKE
-- ============================================================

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
    v_transaction public.transactions%ROWTYPE;
    v_expected_provider_transaction_id text;
BEGIN
    -- Lecture initiale non verrouillante pour déterminer la facture.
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

    -- Premier verrou : facture.
    SELECT e.*
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_initial_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_NOT_FOUND');
    END IF;

    -- Deuxième verrou : tentative.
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
       OR v_escrow.channel IS DISTINCT FROM 'FAKE' THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PROVIDER_MISMATCH');
    END IF;

    v_expected_provider_transaction_id := 'FAKE-' || p_attempt_id::text;

    IF v_attempt.provider_transaction_id IS DISTINCT FROM v_expected_provider_transaction_id
       OR p_provider_transaction_id IS DISTINCT FROM v_expected_provider_transaction_id THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_TRANSACTION_ID_MISMATCH'
        );
    END IF;

    IF v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token
       OR v_escrow.payment_token IS NULL THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        IF v_attempt.status IS DISTINCT FROM 'SUCCEEDED' THEN
            UPDATE public.paxity_payment_attempts
               SET status = 'RECONCILIATION_REQUIRED',
                   updated_at = pg_catalog.now()
             WHERE id = v_attempt.id;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED',
            'reason', 'FAKE_PAYMENT_STATE_MISMATCH'
        );
    END IF;

    -- Troisième verrou : transaction retrouvée par le token unique.
    SELECT t.*
      INTO v_transaction
      FROM public.transactions AS t
     WHERE t.payment_token = v_escrow.payment_token
     FOR UPDATE;

    IF NOT FOUND THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        IF v_attempt.status IS DISTINCT FROM 'SUCCEEDED' THEN
            UPDATE public.paxity_payment_attempts
               SET status = 'RECONCILIATION_REQUIRED',
                   updated_at = pg_catalog.now()
             WHERE id = v_attempt.id;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED',
            'reason', 'FAKE_PAYMENT_STATE_MISMATCH',
            'detail', 'TRANSACTION_NOT_FOUND'
        );
    END IF;

    -- Le lien transaction / facture doit être strictement identique.
    IF v_transaction.payment_token IS DISTINCT FROM v_escrow.payment_token
       OR v_transaction.escrow_id IS DISTINCT FROM v_escrow.id
       OR v_transaction.merchant_id IS DISTINCT FROM v_escrow.merchant_id
       OR v_transaction.customer_id IS DISTINCT FROM v_escrow.customer_id
       OR v_transaction.amount IS DISTINCT FROM v_escrow.amount
       OR pg_catalog.upper(pg_catalog.btrim(COALESCE(v_transaction.currency, '')))
            IS DISTINCT FROM pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.currency, ''))) THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        IF v_attempt.status IS DISTINCT FROM 'SUCCEEDED' THEN
            UPDATE public.paxity_payment_attempts
               SET status = 'RECONCILIATION_REQUIRED',
                   updated_at = pg_catalog.now()
             WHERE id = v_attempt.id;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED',
            'reason', 'FAKE_PAYMENT_STATE_MISMATCH',
            'detail', 'TRANSACTION_LINK_MISMATCH'
        );
    END IF;

    IF v_escrow.amount IS NULL
       OR v_escrow.amount <= 0
       OR v_escrow.currency IS NULL
       OR pg_catalog.btrim(v_escrow.currency) = '' THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        IF v_attempt.status IS DISTINCT FROM 'SUCCEEDED' THEN
            UPDATE public.paxity_payment_attempts
               SET status = 'RECONCILIATION_REQUIRED',
                   updated_at = pg_catalog.now()
             WHERE id = v_attempt.id;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED',
            'reason', 'FAKE_PAYMENT_STATE_MISMATCH',
            'detail', 'INVALID_INVOICE_AMOUNT_OR_CURRENCY'
        );
    END IF;

    -- Idempotence uniquement si les trois registres et les montants concordent.
    IF v_escrow.status = 'COMPLETED'
       AND v_attempt.status = 'SUCCEEDED'
       AND v_transaction.status = 'SUCCESS'
       AND v_escrow.reconciliation_required IS FALSE
       AND v_escrow.paid_amount IS NOT DISTINCT FROM v_escrow.amount
       AND pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.paid_currency, '')))
            = pg_catalog.upper(pg_catalog.btrim(v_escrow.currency)) THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ALREADY_CONFIRMED');
    END IF;

    -- Toute finalisation partielle ou tout état antérieur ambigu est bloqué.
    IF v_escrow.reconciliation_required IS DISTINCT FROM false
       OR v_escrow.status IS DISTINCT FROM 'PENDING'
       OR v_attempt.status IS DISTINCT FROM 'PENDING'
       OR v_transaction.status IS DISTINCT FROM 'PENDING'
       OR (v_escrow.paid_amount IS NOT NULL
           AND v_escrow.paid_amount IS DISTINCT FROM v_escrow.amount)
       OR (v_escrow.paid_currency IS NOT NULL
           AND pg_catalog.upper(pg_catalog.btrim(v_escrow.paid_currency))
                IS DISTINCT FROM pg_catalog.upper(pg_catalog.btrim(v_escrow.currency))) THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        IF v_attempt.status IS DISTINCT FROM 'SUCCEEDED' THEN
            UPDATE public.paxity_payment_attempts
               SET status = 'RECONCILIATION_REQUIRED',
                   updated_at = pg_catalog.now()
             WHERE id = v_attempt.id;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'RECONCILIATION_REQUIRED',
            'reason', 'FAKE_PAYMENT_STATE_MISMATCH'
        );
    END IF;

    -- Finalisation atomique des trois registres.
    UPDATE public.transactions
       SET status = 'SUCCESS',
           updated_at = pg_catalog.now()
     WHERE id = v_transaction.id
       AND payment_token = v_escrow.payment_token
       AND status = 'PENDING';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'FAKE_TRANSACTION_STATE_CHANGED';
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
        RAISE EXCEPTION 'FAKE_ESCROW_STATE_CHANGED';
    END IF;

    UPDATE public.paxity_payment_attempts
       SET status = 'SUCCEEDED',
           updated_at = pg_catalog.now()
     WHERE id = v_attempt.id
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

COMMENT ON FUNCTION public.confirm_fake_payment_atomic(uuid, text)
    IS 'Confirme atomiquement facture, tentative et transaction FAKE après vérification de leur cohérence.';

COMMIT;