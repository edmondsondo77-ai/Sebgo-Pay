BEGIN;

-- ============================================================
-- SEBGO PAY - INTERVENTION 009
-- Durcissement des factures et paiements QR
-- ============================================================

-- ============================================================
-- 1. CREATION / REJEU IDEMPOTENT D'UNE FACTURE QR
-- ============================================================

CREATE OR REPLACE FUNCTION public.create_qr_payment_invoice(
    p_merchant_id uuid,
    p_amount numeric,
    p_currency text,
    p_request_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_customer_id uuid := auth.uid();
    v_currency text;
    v_existing public.qr_payment_requests%ROWTYPE;
    v_merchant public.profiles%ROWTYPE;
    v_escrow public.escrow%ROWTYPE;
    v_transaction public.transactions%ROWTYPE;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_active_attempt_count integer := 0;
    v_succeeded_attempt_count integer := 0;
    v_reconciliation_attempt_count integer := 0;
    v_invalid_attempt_count integer := 0;
    v_invoice_id uuid;
    v_payment_token text;
BEGIN
    IF v_customer_id IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'AUTH_REQUIRED'
        );
    END IF;

    IF p_merchant_id IS NULL
       OR p_request_id IS NULL
       OR p_amount IS NULL
       OR p_amount <= 0
       OR p_amount <> pg_catalog.trunc(p_amount)
       OR p_amount > 1000000000 THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PARAMETERS'
        );
    END IF;

    v_currency := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_currency, ''))
    );

    IF v_currency NOT IN ('XOF', 'XAF') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'UNSUPPORTED_CURRENCY'
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles AS p
        WHERE p.id = v_customer_id
          AND p.is_active IS TRUE
          AND p.role IN ('customer', 'merchant')
    ) THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'CUSTOMER_NOT_ACTIVE'
        );
    END IF;

    IF p_merchant_id = v_customer_id THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'SELF_PAYMENT_FORBIDDEN'
        );
    END IF;

    -- Sérialisation des demandes répétées du même client.
    PERFORM pg_catalog.pg_advisory_xact_lock(
        pg_catalog.hashtextextended(
            v_customer_id::text || ':' || p_request_id::text,
            0
        )
    );

    SELECT *
    INTO v_existing
    FROM public.qr_payment_requests AS r
    WHERE r.customer_id = v_customer_id
      AND r.request_id = p_request_id
    FOR UPDATE;

    IF FOUND THEN
        IF v_existing.merchant_id IS DISTINCT FROM p_merchant_id
           OR v_existing.amount IS DISTINCT FROM p_amount
           OR v_existing.currency IS DISTINCT FROM v_currency THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'REQUEST_ID_CONFLICT'
            );
        END IF;

        -- Ordre de verrouillage : escrow puis tentatives puis transaction.
        SELECT *
        INTO v_escrow
        FROM public.escrow AS e
        WHERE e.id = v_existing.escrow_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'INVOICE_INCONSISTENT'
            );
        END IF;

        -- Deuxième verrou : toutes les tentatives de cette facture, dans un ordre stable.
        -- Le webhook verrouille également escrow puis attempt puis transaction.
        FOR v_attempt IN
            SELECT a.*
            FROM public.paxity_payment_attempts AS a
            WHERE a.escrow_id = v_escrow.id
            ORDER BY a.id
            FOR UPDATE
        LOOP
            IF v_attempt.status IN ('CREATING', 'PENDING') THEN
                v_active_attempt_count := v_active_attempt_count + 1;
            ELSIF v_attempt.status = 'SUCCEEDED' THEN
                v_succeeded_attempt_count := v_succeeded_attempt_count + 1;
            ELSIF v_attempt.status = 'RECONCILIATION_REQUIRED' THEN
                v_reconciliation_attempt_count := v_reconciliation_attempt_count + 1;
            ELSIF v_attempt.status IN ('FAILED', 'EXPIRED') THEN
                NULL;
            ELSE
                v_invalid_attempt_count := v_invalid_attempt_count + 1;
            END IF;

            IF (v_attempt.provider_name IS DISTINCT FROM 'PAXITY'
                AND v_attempt.provider_name IS DISTINCT FROM 'FAKE')
               OR v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token THEN
                v_invalid_attempt_count := v_invalid_attempt_count + 1;
            END IF;
        END LOOP;

        -- Troisième verrou : transaction, après toutes les tentatives.        SELECT *
        INTO v_transaction
        FROM public.transactions AS t
        WHERE t.id = v_existing.transaction_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'INVOICE_INCONSISTENT'
            );
        END IF;

        -- Vérification complète du lien demande / facture / transaction.
        IF v_escrow.customer_id IS DISTINCT FROM v_customer_id
           OR v_escrow.merchant_id IS DISTINCT FROM p_merchant_id
           OR v_escrow.amount IS DISTINCT FROM p_amount
           OR v_escrow.currency IS DISTINCT FROM v_currency
           OR v_escrow.action_type IS DISTINCT FROM 'qr_payment'
           OR v_escrow.payment_token IS NULL
           OR v_transaction.customer_id IS DISTINCT FROM v_customer_id
           OR v_transaction.merchant_id IS DISTINCT FROM p_merchant_id
           OR v_transaction.amount IS DISTINCT FROM p_amount
           OR v_transaction.currency IS DISTINCT FROM v_currency
           OR v_transaction.action_type IS DISTINCT FROM 'qr_payment'
           OR v_transaction.payment_token
                IS DISTINCT FROM v_escrow.payment_token
           OR v_transaction.escrow_id IS DISTINCT FROM v_escrow.id THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'INVOICE_INCONSISTENT'
            );
        END IF;

        -- Une facture marquée pour rapprochement ne peut jamais être réutilisée.
        IF COALESCE(v_escrow.reconciliation_required, false) THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'RECONCILIATION_REQUIRED',
                'status', v_escrow.status,
                'transaction_status', v_transaction.status,
                'already_exists', true
            );
        END IF;

        -- Une facture COMPLETED n'est payée que si les trois registres concordent.
        IF pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.status, ''))) = 'COMPLETED' THEN
            IF v_transaction.status = 'SUCCESS'
               AND v_succeeded_attempt_count = 1
               AND v_active_attempt_count = 0
               AND v_reconciliation_attempt_count = 0
               AND v_invalid_attempt_count = 0
               AND v_escrow.paid_amount IS NOT DISTINCT FROM v_escrow.amount
               AND pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.paid_currency, '')))
                    = pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.currency, ''))) THEN
                RETURN pg_catalog.jsonb_build_object(
                    'result', 'ALREADY_PAID',
                    'transaction_id', v_transaction.id,
                    'escrow_id', v_escrow.id,
                    'status', v_escrow.status,
                    'transaction_status', v_transaction.status,
                    'already_exists', true
                );
            END IF;

            UPDATE public.escrow
               SET reconciliation_required = true,
                   updated_at = pg_catalog.now()
             WHERE id = v_escrow.id;

            RETURN pg_catalog.jsonb_build_object(
                'result', 'RECONCILIATION_REQUIRED',
                'reason', 'QR_PAYMENT_STATE_MISMATCH',
                'status', v_escrow.status,
                'transaction_status', v_transaction.status,
                'already_exists', true
            );
        END IF;

        -- Les états PENDING / FAILED / EXPIRED sont réutilisables uniquement
        -- si aucun registre ne signale un paiement réussi ou un état ambigu.
        IF pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.status, ''))) IN ('PENDING', 'FAILED', 'EXPIRED') THEN
            IF v_transaction.status IS DISTINCT FROM 'PENDING'
               OR v_succeeded_attempt_count > 0
               OR v_reconciliation_attempt_count > 0
               OR v_active_attempt_count > 1
               OR v_invalid_attempt_count > 0 THEN
                UPDATE public.escrow
                   SET reconciliation_required = true,
                       updated_at = pg_catalog.now()
                 WHERE id = v_escrow.id;

                RETURN pg_catalog.jsonb_build_object(
                    'result', 'RECONCILIATION_REQUIRED',
                    'reason', 'QR_PAYMENT_STATE_MISMATCH',
                    'status', v_escrow.status,
                    'transaction_status', v_transaction.status,
                    'active_attempt_count', v_active_attempt_count,
                    'succeeded_attempt_count', v_succeeded_attempt_count,
                    'reconciliation_attempt_count', v_reconciliation_attempt_count,
                    'already_exists', true
                );
            END IF;

            RETURN pg_catalog.jsonb_build_object(
                'result', 'EXISTING',
                'transaction_id', v_transaction.id,
                'escrow_id', v_escrow.id,
                'payment_token', v_escrow.payment_token,
                'status', v_escrow.status,
                'transaction_status', v_transaction.status,
                'already_exists', true,
                'merchant_id', p_merchant_id,
                'amount', p_amount,
                'currency', v_currency
            );
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVOICE_NOT_PAYABLE',
            'status', v_escrow.status,
            'transaction_status', v_transaction.status,
            'already_exists', true
        );
    END IF;

    -- Verrouiller le profil marchand pendant la creation.
    SELECT *
    INTO v_merchant
    FROM public.profiles AS p
    WHERE p.id = p_merchant_id
    FOR SHARE;

    IF NOT FOUND
       OR v_merchant.role IS DISTINCT FROM 'merchant'
       OR v_merchant.is_active IS DISTINCT FROM TRUE
       OR v_merchant.kyc_status IS DISTINCT FROM 'APPROVED' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'MERCHANT_NOT_AVAILABLE'
        );
    END IF;

    v_invoice_id := pg_catalog.gen_random_uuid();
    v_payment_token := pg_catalog.gen_random_uuid()::text;

    INSERT INTO public.escrow (
        id,
        payment_token,
        amount,
        currency,
        merchant_id,
        customer_id,
        status,
        action_type,
        created_at
    )
    VALUES (
        v_invoice_id,
        v_payment_token,
        p_amount,
        v_currency,
        p_merchant_id,
        v_customer_id,
        'PENDING',
        'qr_payment',
        pg_catalog.now()
    );

    INSERT INTO public.transactions (
        id,
        merchant_id,
        customer_id,
        amount,
        currency,
        action_type,
        payment_token,
        recipient_phone,
        escrow_id,
        status,
        created_at
    )
    VALUES (
        v_invoice_id,
        p_merchant_id,
        v_customer_id,
        p_amount,
        v_currency,
        'qr_payment',
        v_payment_token,
        NULL,
        v_invoice_id,
        'PENDING',
        pg_catalog.now()
    );

    INSERT INTO public.qr_payment_requests (
        customer_id,
        request_id,
        merchant_id,
        amount,
        currency,
        escrow_id,
        transaction_id
    )
    VALUES (
        v_customer_id,
        p_request_id,
        p_merchant_id,
        p_amount,
        v_currency,
        v_invoice_id,
        v_invoice_id
    );

    RETURN pg_catalog.jsonb_build_object(
        'result', 'CREATED',
        'transaction_id', v_invoice_id,
        'escrow_id', v_invoice_id,
        'payment_token', v_payment_token,
        'status', 'PENDING',
        'transaction_status', 'PENDING',
        'already_exists', false,
        'merchant_id', p_merchant_id,
        'amount', p_amount,
        'currency', v_currency
    );
END;
$function$;

ALTER FUNCTION public.create_qr_payment_invoice(
    uuid, numeric, text, uuid
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.create_qr_payment_invoice(
    uuid, numeric, text, uuid
) FROM PUBLIC, anon, service_role;

GRANT EXECUTE ON FUNCTION public.create_qr_payment_invoice(
    uuid, numeric, text, uuid
) TO authenticated;

-- ============================================================
-- 2. RESERVATION SECURISEE D'UNE TENTATIVE DE PAIEMENT
-- ============================================================

CREATE OR REPLACE FUNCTION public.reserve_paxity_payment_attempt(
    p_payment_token text,
    p_idempotency_key text,
    p_provider_name text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_escrow public.escrow%ROWTYPE;
    v_merchant public.profiles%ROWTYPE;
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_transaction public.transactions%ROWTYPE;
    v_active_count integer := 0;
    v_succeeded_count integer := 0;
    v_reconciliation_count integer := 0;
    v_invalid_count integer := 0;
    v_status text;
    v_provider text;
BEGIN
    v_provider := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_provider_name, ''))
    );

    IF p_payment_token IS NULL
       OR pg_catalog.btrim(p_payment_token) = ''
       OR p_idempotency_key IS NULL
       OR pg_catalog.btrim(p_idempotency_key) = ''
       OR v_provider NOT IN ('PAXITY', 'FAKE') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PARAMETERS'
        );
    END IF;

    -- Premier verrou : facture.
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

    IF COALESCE(v_escrow.reconciliation_required, false) THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_REQUIRES_RECONCILIATION',
            'reconciliation_required', true
        );
    END IF;

    v_status := pg_catalog.upper(
        COALESCE(v_escrow.status, '')
    );

    IF v_status = 'COMPLETED' THEN
        -- Verrouillage stable : facture (déjà verrouillée), tentatives, transaction.
        FOR v_attempt IN
            SELECT a.*
            FROM public.paxity_payment_attempts AS a
            WHERE a.escrow_id = v_escrow.id
            ORDER BY a.id
            FOR UPDATE
        LOOP
            IF v_attempt.status IN ('CREATING', 'PENDING') THEN
                v_active_count := v_active_count + 1;
            ELSIF v_attempt.status = 'SUCCEEDED' THEN
                v_succeeded_count := v_succeeded_count + 1;
            ELSIF v_attempt.status = 'RECONCILIATION_REQUIRED' THEN
                v_reconciliation_count := v_reconciliation_count + 1;
            ELSIF v_attempt.status IN ('FAILED', 'EXPIRED') THEN
                NULL;
            ELSE
                v_invalid_count := v_invalid_count + 1;
            END IF;

            IF (v_attempt.provider_name IS DISTINCT FROM 'PAXITY'
                AND v_attempt.provider_name IS DISTINCT FROM 'FAKE')
               OR v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token THEN
                v_invalid_count := v_invalid_count + 1;
            END IF;
        END LOOP;

        SELECT t.*
          INTO v_transaction
          FROM public.transactions AS t
         WHERE t.payment_token = v_escrow.payment_token
         FOR UPDATE;

        IF FOUND
           AND v_transaction.escrow_id IS NOT DISTINCT FROM v_escrow.id
           AND v_transaction.payment_token IS NOT DISTINCT FROM v_escrow.payment_token
           AND v_transaction.merchant_id IS NOT DISTINCT FROM v_escrow.merchant_id
           AND v_transaction.customer_id IS NOT DISTINCT FROM v_escrow.customer_id
           AND v_transaction.amount IS NOT DISTINCT FROM v_escrow.amount
           AND pg_catalog.upper(pg_catalog.btrim(COALESCE(v_transaction.currency, '')))
                = pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.currency, '')))
           AND v_transaction.status = 'SUCCESS'
           AND v_succeeded_count = 1
           AND v_active_count = 0
           AND v_reconciliation_count = 0
           AND v_invalid_count = 0
           AND v_escrow.paid_amount IS NOT DISTINCT FROM v_escrow.amount
           AND pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.paid_currency, '')))
                = pg_catalog.upper(pg_catalog.btrim(COALESCE(v_escrow.currency, ''))) THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'ALREADY_PAID',
                'transaction_id', v_transaction.id,
                'escrow_id', v_escrow.id
            );
        END IF;

        UPDATE public.escrow
           SET reconciliation_required = true,
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_REQUIRES_RECONCILIATION',
            'reconciliation_required', true,
            'reason', 'COMPLETED_STATE_MISMATCH'
        );
    END IF;

    -- Les factures QR exigent un marchand toujours approuvé et actif.
    -- Les factures historiques avec customer_id NULL gardent leur circuit.
    IF v_escrow.customer_id IS NOT NULL THEN
        IF v_escrow.action_type IS DISTINCT FROM 'qr_payment' THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'PAYMENT_NOT_AVAILABLE'
            );
        END IF;

        -- Deuxième verrou : profil marchand.
        -- FOR SHARE bloque les changements concurrents de role,
        -- is_active et kyc_status jusqu'à la fin de la réservation.
        SELECT *
        INTO v_merchant
        FROM public.profiles
        WHERE id = v_escrow.merchant_id
        FOR SHARE;

        IF NOT FOUND
           OR v_merchant.role IS DISTINCT FROM 'merchant'
           OR v_merchant.is_active IS DISTINCT FROM TRUE
           OR v_merchant.kyc_status IS DISTINCT FROM 'APPROVED' THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'MERCHANT_NOT_AVAILABLE'
            );
        END IF;
    END IF;

    IF v_status NOT IN ('PENDING', 'FAILED', 'EXPIRED') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_NOT_AVAILABLE'
        );
    END IF;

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

    -- Troisième verrou : tentative existante.
    SELECT *
    INTO v_attempt
    FROM public.paxity_payment_attempts
    WHERE escrow_id = v_escrow.id
      AND status IN ('CREATING', 'PENDING')
    ORDER BY created_at DESC
    LIMIT 1
    FOR UPDATE;

    IF FOUND THEN
        IF v_attempt.provider_name IS DISTINCT FROM v_provider THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'PROVIDER_CONFLICT',
                'existing_provider', v_attempt.provider_name,
                'requested_provider', v_provider
            );
        END IF;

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
        provider_name,
        status
    )
    VALUES (
        v_escrow.id,
        v_escrow.payment_token,
        p_idempotency_key,
        v_provider,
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

ALTER FUNCTION public.reserve_paxity_payment_attempt(
    text, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.reserve_paxity_payment_attempt(
    text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.reserve_paxity_payment_attempt(
    text, text, text
) TO service_role;

COMMENT ON FUNCTION public.reserve_paxity_payment_attempt(
    text, text, text
) IS
'Réserve une tentative de paiement. Les factures QR exigent un marchand approuvé et actif, vérifié sous verrou.';

COMMIT;