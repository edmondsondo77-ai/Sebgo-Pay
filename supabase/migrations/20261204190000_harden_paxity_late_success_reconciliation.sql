-- SebGo Pay
-- Protection des confirmations Paxity tardives et rapprochement manuel.
-- Migration locale : aucune donnÃƒÂ©e de paiement existante n'est supprimÃƒÂ©e.

BEGIN;

-- 1. Ajouter les indicateurs de rapprochement sur la facture.
ALTER TABLE public.escrow
    ADD COLUMN IF NOT EXISTS reconciliation_required boolean
        NOT NULL DEFAULT false,
    ADD COLUMN IF NOT EXISTS reconciliation_reason text,
    ADD COLUMN IF NOT EXISTS reconciliation_detected_at timestamptz;

-- 2. Autoriser le statut de rapprochement sur une tentative.
ALTER TABLE public.paxity_payment_attempts
    DROP CONSTRAINT IF EXISTS paxity_payment_attempts_status_check;

ALTER TABLE public.paxity_payment_attempts
    ADD CONSTRAINT paxity_payment_attempts_status_check
    CHECK (
        status IN (
            'CREATING',
            'PENDING',
            'SUCCEEDED',
            'FAILED',
            'EXPIRED',
            'RECONCILIATION_REQUIRED'
        )
    );

-- 3. Conserver les fonctions existantes sous des noms internes.
ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text)
    RENAME TO reserve_paxity_payment_attempt_legacy_20261204;

ALTER FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
)
    RENAME TO process_paxity_webhook_atomic_legacy_20261204;

-- Les fonctions historiques ne doivent plus ÃƒÂªtre appelables directement
-- par les rÃƒÂ´les API. Les wrappers SECURITY DEFINER les appellent en interne.
REVOKE ALL ON FUNCTION
    public.reserve_paxity_payment_attempt_legacy_20261204(text, text)
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.reserve_paxity_payment_attempt_legacy_20261204(text, text)
    TO postgres;

REVOKE ALL ON FUNCTION
    public.process_paxity_webhook_atomic_legacy_20261204(
        uuid, text, text, text, numeric, text, text
    )
    FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION
    public.process_paxity_webhook_atomic_legacy_20261204(
        uuid, text, text, text, numeric, text, text
    )
    TO postgres;

-- 4. Wrapper de rÃƒÂ©servation : une facture signalÃƒÂ©e ne peut plus
-- recevoir une nouvelle tentative ou rÃƒÂ©utiliser un ancien checkout.
CREATE FUNCTION public.reserve_paxity_payment_attempt(
    p_payment_token text,
    p_idempotency_key text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_escrow public.escrow%ROWTYPE;
BEGIN
    SELECT *
      INTO v_escrow
      FROM public.escrow
     WHERE payment_token = p_payment_token
     FOR UPDATE;

    IF FOUND AND v_escrow.reconciliation_required THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_REQUIRES_RECONCILIATION',
            'reconciliation_required', true
        );
    END IF;

    RETURN public.reserve_paxity_payment_attempt_legacy_20261204(
        p_payment_token,
        p_idempotency_key
    );
END;
$function$;

ALTER FUNCTION public.reserve_paxity_payment_attempt(text, text)
    OWNER TO postgres;

REVOKE ALL ON FUNCTION
    public.reserve_paxity_payment_attempt(text, text)
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.reserve_paxity_payment_attempt(text, text)
    TO service_role;

-- 5. Wrapper webhook : intercepter un succÃƒÂ¨s lorsqu'une autre tentative
-- est active, dÃƒÂ©jÃƒÂ  rÃƒÂ©ussie ou elle-mÃƒÂªme en rapprochement.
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
SET search_path TO ''
AS $function$
DECLARE
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_escrow public.escrow%ROWTYPE;
    v_transaction public.transactions%ROWTYPE;

    v_escrow_id uuid;
    v_event_status text;
    v_session_id text;
    v_provider_tx text;
    v_currency text;
    v_other_attempt_exists boolean;
BEGIN
    v_event_status := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_event_status, ''))
    );

    -- Les ÃƒÂ©vÃƒÂ©nements nÃƒÂ©gatifs conservent le traitement historique.
    IF v_event_status <> 'SUCCEEDED' THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    v_session_id := NULLIF(pg_catalog.btrim(COALESCE(p_session_id, '')), '');
    v_provider_tx := NULLIF(
        pg_catalog.btrim(COALESCE(p_provider_transaction_id, '')),
        ''
    );

    -- Une rÃƒÂ©fÃƒÂ©rence inconnue ou incomplÃƒÂ¨te est laissÃƒÂ©e ÃƒÂ  la fonction
    -- historique afin de conserver ses validations et ses erreurs.
    SELECT a.escrow_id
      INTO v_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND OR v_escrow_id IS NULL THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    -- Ordre de verrouillage identique au traitement historique :
    -- facture, tentative, puis transaction.
    SELECT *
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    SELECT *
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND
       OR v_attempt.escrow_id IS DISTINCT FROM v_escrow.id
       OR v_attempt.payment_token IS DISTINCT FROM
          pg_catalog.btrim(COALESCE(p_payment_token, ''))
       OR (
           v_session_id IS NOT NULL
           AND v_attempt.session_id IS DISTINCT FROM v_session_id
       )
       OR v_provider_tx IS NULL
       OR pg_catalog.length(v_provider_tx) > 200
       OR v_provider_tx ~ '[[:cntrl:]]'
       OR p_provider_amount IS NULL
       OR p_provider_amount IS DISTINCT FROM v_escrow.amount
       OR p_provider_currency IS NULL
       OR pg_catalog.upper(pg_catalog.btrim(p_provider_currency))
          IS DISTINCT FROM pg_catalog.upper(
              pg_catalog.btrim(COALESCE(v_escrow.currency, ''))
          ) THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    IF NULLIF(
        pg_catalog.btrim(COALESCE(v_attempt.provider_transaction_id, '')),
        ''
    ) IS NOT NULL
       AND pg_catalog.btrim(v_attempt.provider_transaction_id)
           IS DISTINCT FROM v_provider_tx THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    SELECT *
      INTO v_transaction
      FROM public.transactions AS t
     WHERE t.payment_token = v_attempt.payment_token
     FOR UPDATE;

    IF NOT FOUND
       OR v_transaction.escrow_id IS DISTINCT FROM v_escrow.id
       OR v_transaction.merchant_id IS DISTINCT FROM v_escrow.merchant_id
       OR v_transaction.amount IS DISTINCT FROM v_escrow.amount
       OR pg_catalog.upper(COALESCE(v_transaction.currency, ''))
          IS DISTINCT FROM pg_catalog.upper(COALESCE(v_escrow.currency, '')) THEN
        RETURN public.process_paxity_webhook_atomic_legacy_20261204(
            p_attempt_id,
            p_session_id,
            p_payment_token,
            p_event_status,
            p_provider_amount,
            p_provider_currency,
            p_provider_transaction_id
        );
    END IF;

    -- Une autre tentative active ou dÃƒÂ©jÃƒÂ  confirmÃƒÂ©e signifie qu'un second
    -- encaissement est possible. Ne jamais confirmer automatiquement.
    SELECT EXISTS (
        SELECT 1
          FROM public.paxity_payment_attempts AS other_attempt
         WHERE other_attempt.escrow_id = v_escrow.id
           AND other_attempt.id <> v_attempt.id
           AND other_attempt.status IN (
               'CREATING',
               'PENDING',
               'SUCCEEDED',
               'RECONCILIATION_REQUIRED'
           )
    )
    INTO v_other_attempt_exists;

    IF v_escrow.reconciliation_required OR v_other_attempt_exists THEN
        UPDATE public.escrow
           SET reconciliation_required = true,
               reconciliation_reason = COALESCE(
                   reconciliation_reason,
                   'MULTIPLE_PAXITY_ATTEMPTS_POSSIBLE'
               ),
               reconciliation_detected_at = COALESCE(
                   reconciliation_detected_at,
                   pg_catalog.now()
               ),
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        -- Enregistrer d'abord le rapprochement indépendamment de l'ID Paxity.
        UPDATE public.paxity_payment_attempts AS current_attempt
           SET status = CASE
                   WHEN current_attempt.status = 'SUCCEEDED' THEN current_attempt.status
                   ELSE 'RECONCILIATION_REQUIRED'
               END,
               updated_at = pg_catalog.now()
         WHERE current_attempt.id = v_attempt.id;

        -- Un conflit d'index unique ne doit pas annuler le rapprochement.
        BEGIN
            IF v_provider_tx IS NOT NULL THEN
                UPDATE public.paxity_payment_attempts
                   SET provider_transaction_id = COALESCE(
                           provider_transaction_id,
                           v_provider_tx
                       ),
                       updated_at = pg_catalog.now()
                 WHERE id = v_attempt.id;
            END IF;
        EXCEPTION
            WHEN unique_violation THEN
                RAISE WARNING
                    'Paxity transaction ID conflict; reconciliation remains required.';
        END;

        RETURN pg_catalog.jsonb_build_object(
            'received', true,
            'status', 'REQUIRES_RECONCILIATION',
            'reconciliation_required', true,
            'reason', 'MULTIPLE_PAXITY_ATTEMPTS_POSSIBLE',
            'automatic_confirmation', false
        );
    END IF;

    -- Aucun conflit dÃƒÂ©tectÃƒÂ© : dÃƒÂ©lÃƒÂ©guer toutes les ÃƒÂ©critures financiÃƒÂ¨res
    -- ÃƒÂ  la fonction historique, qui conserve ses validations atomiques.
    RETURN public.process_paxity_webhook_atomic_legacy_20261204(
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

REVOKE ALL ON FUNCTION
    public.process_paxity_webhook_atomic(
        uuid, text, text, text, numeric, text, text
    )
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.process_paxity_webhook_atomic(
        uuid, text, text, text, numeric, text, text
    )
    TO service_role;

COMMIT;
