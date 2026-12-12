BEGIN;

-- ============================================================
-- 1. IDENTITE DU FOURNISSEUR
-- Les anciennes tentatives sont considérées comme Paxity.
-- ============================================================

ALTER TABLE public.paxity_payment_attempts
    ADD COLUMN IF NOT EXISTS provider_name text;

UPDATE public.paxity_payment_attempts
   SET provider_name = 'PAXITY'
 WHERE provider_name IS NULL;

ALTER TABLE public.paxity_payment_attempts
    ALTER COLUMN provider_name SET DEFAULT 'PAXITY',
    ALTER COLUMN provider_name SET NOT NULL;

DO $migration$
BEGIN
    IF NOT EXISTS (
        SELECT 1
          FROM pg_constraint
         WHERE conrelid = 'public.paxity_payment_attempts'::regclass
           AND conname = 'paxity_payment_attempts_provider_name_check'
    ) THEN
        ALTER TABLE public.paxity_payment_attempts
            ADD CONSTRAINT paxity_payment_attempts_provider_name_check
            CHECK (provider_name IN ('PAXITY', 'FAKE'));
    END IF;
END;
$migration$;

COMMENT ON COLUMN public.paxity_payment_attempts.provider_name
    IS 'Identité réelle de l’adaptateur ayant créé la tentative : PAXITY ou FAKE.';

-- L'index existant paxity_one_active_attempt_per_escrow_idx
-- est volontairement conservé : une seule tentative active
-- par facture, tous fournisseurs confondus.

-- ============================================================
-- 2. RESERVATION : VERSION HISTORIQUE CONSERVEE
-- ============================================================

ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text)
    RENAME TO reserve_paxity_payment_attempt_paxity_guarded_20261205;

REVOKE ALL ON FUNCTION
    public.reserve_paxity_payment_attempt_paxity_guarded_20261205(text, text)
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.reserve_paxity_payment_attempt_paxity_guarded_20261205(text, text)
    TO postgres;

CREATE FUNCTION public.reserve_paxity_payment_attempt(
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
    v_attempt public.paxity_payment_attempts%ROWTYPE;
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
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ALREADY_PAID'
        );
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

ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text, text)
    OWNER TO postgres;

REVOKE ALL ON FUNCTION public.reserve_paxity_payment_attempt(text, text, text)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.reserve_paxity_payment_attempt(text, text, text)
    TO service_role;

-- Compatibilite avec les appels historiques : deux paramètres = Paxity.
CREATE FUNCTION public.reserve_paxity_payment_attempt(
    p_payment_token text,
    p_idempotency_key text
)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $function$
    SELECT public.reserve_paxity_payment_attempt(
        p_payment_token,
        p_idempotency_key,
        'PAXITY'
    );
$function$;

ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text)
    OWNER TO postgres;

REVOKE ALL ON FUNCTION public.reserve_paxity_payment_attempt(text, text)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.reserve_paxity_payment_attempt(text, text)
    TO service_role;

-- ============================================================
-- 3. PROTECTION DES DEUX FINALISATIONS
-- Les anciennes fonctions restent disponibles en interne.
-- ============================================================

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
)
RENAME TO finalize_paxity_payment_attempt_paxity_guarded_20261205;

REVOKE ALL ON FUNCTION
    public.finalize_paxity_payment_attempt_paxity_guarded_20261205(
        uuid, text, text, text, text
    )
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.finalize_paxity_payment_attempt_paxity_guarded_20261205(
        uuid, text, text, text, text
    )
    TO postgres;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
)
RENAME TO finalize_paxity_payment_attempt_extended_paxity_guarded_20261205;

REVOKE ALL ON FUNCTION
    public.finalize_paxity_payment_attempt_extended_paxity_guarded_20261205(
        uuid, text, text, timestamptz, text, text, text
    )
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.finalize_paxity_payment_attempt_extended_paxity_guarded_20261205(
        uuid, text, text, timestamptz, text, text, text
    )
    TO postgres;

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
SET search_path = ''
AS $function$
DECLARE
    v_provider text;
BEGIN
    SELECT a.provider_name
      INTO v_provider
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF FOUND AND v_provider IS DISTINCT FROM 'PAXITY' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_MISMATCH',
            'expected_provider', 'PAXITY'
        );
    END IF;

    RETURN public.finalize_paxity_payment_attempt_paxity_guarded_20261205(
        p_attempt_id,
        p_provider_transaction_id,
        p_buyer_phone,
        p_buyer_country,
        p_payment_method
    );
END;
$function$;

ALTER FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, text, text
) TO service_role;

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
SET search_path = ''
AS $function$
DECLARE
    v_provider text;
BEGIN
    SELECT a.provider_name
      INTO v_provider
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF FOUND AND v_provider IS DISTINCT FROM 'PAXITY' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_MISMATCH',
            'expected_provider', 'PAXITY'
        );
    END IF;

    RETURN public.finalize_paxity_payment_attempt_extended_paxity_guarded_20261205(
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
    uuid, text, text, timestamptz, text, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) TO service_role;

-- ============================================================
-- 4. WEBHOOK PAXITY : REFUS EXPLICITE DES TENTATIVES FAKE
-- La logique historique reste inchangée pour les tentatives Paxity.
-- ============================================================

ALTER FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
)
RENAME TO process_paxity_webhook_atomic_paxity_guarded_20261205;

REVOKE ALL ON FUNCTION
    public.process_paxity_webhook_atomic_paxity_guarded_20261205(
        uuid, text, text, text, numeric, text, text
    )
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.process_paxity_webhook_atomic_paxity_guarded_20261205(
        uuid, text, text, text, numeric, text, text
    )
    TO postgres;

CREATE FUNCTION public.process_paxity_webhook_atomic(
    p_attempt_id uuid,
    p_session_id text,
    p_payment_token text,
    p_event_status text,
    p_provider_amount numeric DEFAULT NULL,
    p_provider_currency text DEFAULT NULL,
    p_provider_transaction_id text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_provider text;
BEGIN
    -- Refuser toute corrélation vers une tentative non-Paxity.
    -- Tous les identifiants fournis sont contrôlés, sans fallback permissif.
    IF EXISTS (
        SELECT 1
          FROM public.paxity_payment_attempts AS a
         WHERE a.provider_name IS DISTINCT FROM 'PAXITY'
           AND (
                (p_attempt_id IS NOT NULL AND a.id = p_attempt_id)
                OR
                (p_session_id IS NOT NULL AND a.session_id = p_session_id)
                OR
                (
                    p_provider_transaction_id IS NOT NULL
                    AND a.provider_transaction_id = p_provider_transaction_id
                )
           )
    ) THEN
        RETURN pg_catalog.jsonb_build_object(
            'received', false,
            'result', 'PROVIDER_MISMATCH',
            'expected_provider', 'PAXITY'
        );
    END IF;

    RETURN public.process_paxity_webhook_atomic_paxity_guarded_20261205(
        p_attempt_id,
        p_session_id,
        p_payment_token,
        p_event_status,
        p_provider_amount,
        p_provider_currency,
        p_provider_transaction_id
    );
END;
$function$;

ALTER FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
) TO service_role;


-- ============================================================
-- FINALISATION GÉNÉRIQUE DES TENTATIVES FAKE / PAXITY
-- ============================================================

CREATE FUNCTION public.finalize_payment_attempt(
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
SET search_path = ''
AS $function$
DECLARE
    v_attempt public.paxity_payment_attempts%ROWTYPE;
BEGIN
    SELECT a.*
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ATTEMPT_NOT_FOUND');
    END IF;

    IF v_attempt.provider_name = 'PAXITY' THEN
        RETURN public.finalize_paxity_payment_attempt(
            p_attempt_id,
            p_provider_transaction_id,
            p_checkout_url,
            p_expires_at,
            p_buyer_phone,
            p_buyer_country,
            p_payment_method
        );
    END IF;

    IF v_attempt.provider_name IS DISTINCT FROM 'FAKE' THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PROVIDER_MISMATCH');
    END IF;

    IF p_provider_transaction_id IS DISTINCT FROM
        ('FAKE-' || p_attempt_id::text)
        OR p_checkout_url IS NOT NULL
        OR p_expires_at IS NOT NULL
    THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_RESPONSE_MISMATCH'
        );
    END IF;

    IF v_attempt.status = 'PENDING' THEN
        IF v_attempt.provider_transaction_id = p_provider_transaction_id THEN
            RETURN pg_catalog.jsonb_build_object('result', 'FINALIZED');
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'PROVIDER_TRANSACTION_ID_CONFLICT'
        );
    END IF;

    IF v_attempt.status <> 'CREATING' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_NOT_FINALIZABLE'
        );
    END IF;

    BEGIN
        UPDATE public.paxity_payment_attempts
           SET status = 'PENDING',
               provider_transaction_id = p_provider_transaction_id,
               checkout_url = NULL,
               expires_at = NULL,
               updated_at = pg_catalog.now()
         WHERE id = p_attempt_id
           AND provider_name = 'FAKE'
           AND status = 'CREATING';

    EXCEPTION
        WHEN unique_violation THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'PROVIDER_TRANSACTION_ID_CONFLICT'
            );
    END;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_NOT_FINALIZABLE'
        );
    END IF;

    RETURN pg_catalog.jsonb_build_object('result', 'FINALIZED');
END;
$function$;

ALTER FUNCTION public.finalize_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) OWNER TO postgres;

REVOKE ALL ON FUNCTION public.finalize_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.finalize_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) TO service_role;

COMMIT;