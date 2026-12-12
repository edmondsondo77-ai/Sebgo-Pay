-- SebGo Pay : nettoyage des avertissements SQL Paxity.
-- Les validations métier et les appels aux fonctions historiques sont conservés.

BEGIN;

CREATE OR REPLACE FUNCTION public.finalize_paxity_payment_attempt(p_attempt_id uuid, p_provider_transaction_id text, p_buyer_phone text, p_buyer_country text, p_payment_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_escrow_id uuid;
    v_escrow public.escrow%ROWTYPE;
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

    PERFORM 1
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

CREATE OR REPLACE FUNCTION public.finalize_paxity_payment_attempt(p_attempt_id uuid, p_provider_transaction_id text, p_checkout_url text, p_expires_at timestamp with time zone, p_buyer_phone text, p_buyer_country text, p_payment_method text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
    v_escrow_id uuid;
    v_escrow public.escrow%ROWTYPE;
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

    PERFORM 1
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

CREATE OR REPLACE FUNCTION public.process_paxity_webhook_atomic(p_attempt_id uuid, p_session_id text, p_payment_token text, p_event_status text, p_provider_amount numeric DEFAULT NULL::numeric, p_provider_currency text DEFAULT NULL::text, p_provider_transaction_id text DEFAULT NULL::text)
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
    v_other_attempt_exists boolean;
BEGIN
    v_event_status := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_event_status, ''))
    );

    -- Les ├âãÆ├é┬®v├âãÆ├é┬®nements n├âãÆ├é┬®gatifs conservent le traitement historique.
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

    -- Une r├âãÆ├é┬®f├âãÆ├é┬®rence inconnue ou incompl├âãÆ├é┬¿te est laiss├âãÆ├é┬®e ├âãÆ├é┬á la fonction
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

    -- Une autre tentative active ou d├âãÆ├é┬®j├âãÆ├é┬á confirm├âãÆ├é┬®e signifie qu'un second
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

        -- Enregistrer d'abord le rapprochement ind├®pendamment de l'ID Paxity.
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

    -- Aucun conflit d├âãÆ├é┬®tect├âãÆ├é┬® : d├âãÆ├é┬®l├âãÆ├é┬®guer toutes les ├âãÆ├é┬®critures financi├âãÆ├é┬¿res
    -- ├âãÆ├é┬á la fonction historique, qui conserve ses validations atomiques.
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

COMMIT;