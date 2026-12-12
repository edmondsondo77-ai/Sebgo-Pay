
BEGIN;

CREATE OR REPLACE FUNCTION public.process_paxity_webhook_atomic(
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
    v_currency text;
    v_paid_currency text;
    v_provider_tx text;
    v_session_id text;
BEGIN
    -- 1. Validation des paramètres.
    v_session_id := NULLIF(pg_catalog.btrim(COALESCE(p_session_id, '')), '');

    IF p_attempt_id IS NULL
       OR NULLIF(pg_catalog.btrim(COALESCE(p_payment_token, '')), '') IS NULL THEN
        RAISE EXCEPTION 'Références de paiement manquantes'
            USING ERRCODE = '22023';
    END IF;

    v_event_status := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_event_status, ''))
    );

    IF v_event_status NOT IN ('SUCCEEDED', 'FAILED', 'EXPIRED') THEN
        RAISE EXCEPTION 'Statut webhook non autorisé : %', v_event_status
            USING ERRCODE = '22023';
    END IF;

    -- 2. Première lecture sans verrouillage.
    -- Elle sert uniquement à identifier la facture à verrouiller.
    SELECT a.escrow_id
      INTO v_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND OR v_escrow_id IS NULL THEN
        RAISE EXCEPTION 'Tentative introuvable ou facture associée manquante'
            USING ERRCODE = 'P0002';
    END IF;

    -- 3. Premier verrou : facture escrow.
    SELECT *
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Facture escrow introuvable'
            USING ERRCODE = 'P0002';
    END IF;

    -- 4. Deuxième verrou : tentative de paiement.
    SELECT *
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Tentative introuvable'
            USING ERRCODE = 'P0002';
    END IF;

    -- Vérification après verrouillage : l'association n'a pas changé.
    IF v_attempt.escrow_id IS DISTINCT FROM v_escrow.id THEN
        RAISE EXCEPTION 'Association tentative-facture incohérente'
            USING ERRCODE = '23514';
    END IF;

    -- La session est facultative pour l'API directe.
    -- Si elle est fournie, elle doit correspondre.
    IF (
        v_session_id IS NOT NULL
        AND v_attempt.session_id IS DISTINCT FROM v_session_id
    ) OR v_attempt.payment_token IS DISTINCT FROM
         pg_catalog.btrim(p_payment_token) THEN
        RAISE EXCEPTION 'Références webhook différentes de la tentative'
            USING ERRCODE = '23514';
    END IF;

    v_provider_tx := NULLIF(
        pg_catalog.btrim(COALESCE(p_provider_transaction_id, '')),
        ''
    );

    IF v_provider_tx IS NOT NULL
       AND (
           pg_catalog.length(v_provider_tx) > 200
           OR v_provider_tx ~ '[[:cntrl:]]'
       ) THEN
        RAISE EXCEPTION 'Identifiant fournisseur invalide'
            USING ERRCODE = '22023';
    END IF;

    -- Un succès doit obligatoirement contenir l'identifiant fournisseur.
    IF v_event_status = 'SUCCEEDED'
       AND v_provider_tx IS NULL THEN
        RAISE EXCEPTION 'Identifiant fournisseur obligatoire pour un succès'
            USING ERRCODE = '22023';
    END IF;

    -- Un identifiant fournisseur déjà enregistré ne peut jamais être remplacé.
    IF v_provider_tx IS NOT NULL
       AND NULLIF(
           pg_catalog.btrim(
               COALESCE(v_attempt.provider_transaction_id, '')
           ),
           ''
       ) IS NOT NULL
       AND pg_catalog.btrim(v_attempt.provider_transaction_id)
           IS DISTINCT FROM v_provider_tx THEN
        RAISE EXCEPTION 'Identifiant fournisseur différent de la tentative'
            USING ERRCODE = '23514';
    END IF;

    -- Vérification du token entre la tentative et la facture.
    IF v_escrow.payment_token IS DISTINCT FROM v_attempt.payment_token THEN
        RAISE EXCEPTION 'Jeton incohérent entre tentative et facture'
            USING ERRCODE = '23514';
    END IF;

    -- 5. Troisième verrou : transaction.
    SELECT *
      INTO v_transaction
      FROM public.transactions AS t
     WHERE t.payment_token = v_attempt.payment_token
     FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Transaction associée introuvable'
            USING ERRCODE = 'P0002';
    END IF;

    IF v_transaction.escrow_id IS DISTINCT FROM v_escrow.id
       OR v_transaction.merchant_id IS DISTINCT FROM v_escrow.merchant_id
       OR v_transaction.amount IS DISTINCT FROM v_escrow.amount
       OR pg_catalog.upper(COALESCE(v_transaction.currency, '')) <>
          pg_catalog.upper(COALESCE(v_escrow.currency, '')) THEN
        RAISE EXCEPTION 'Transaction et facture incohérentes'
            USING ERRCODE = '23514';
    END IF;

    -- 6. Une notification négative ne peut pas annuler un paiement réussi.
    IF v_attempt.status = 'SUCCEEDED'
       OR v_escrow.status = 'COMPLETED' THEN

        IF v_event_status <> 'SUCCEEDED' THEN
            RETURN pg_catalog.jsonb_build_object(
                'received', true,
                'ignored', true,
                'reason', 'PAYMENT_ALREADY_COMPLETED'
            );
        END IF;
    END IF;

    -- 7. Traitement d'un paiement confirmé par Paxity.
    IF v_event_status = 'SUCCEEDED' THEN

        IF p_provider_amount IS NULL
           OR p_provider_amount <= 0
           OR p_provider_currency IS NULL
           OR NULLIF(pg_catalog.btrim(p_provider_currency), '') IS NULL THEN
            RAISE EXCEPTION 'Montant ou devise prestataire manquant'
                USING ERRCODE = '22023';
        END IF;

        v_currency := pg_catalog.upper(
            pg_catalog.btrim(COALESCE(v_escrow.currency, ''))
        );

        v_paid_currency := pg_catalog.upper(
            pg_catalog.btrim(p_provider_currency)
        );

        IF p_provider_amount IS DISTINCT FROM v_escrow.amount
           OR v_paid_currency <> v_currency THEN
            RAISE EXCEPTION 'Montant ou devise différents de la facture'
                USING ERRCODE = '23514';
        END IF;

        -- Cas d'un webhook déjà traité.
        IF v_escrow.status = 'COMPLETED' THEN

            IF v_escrow.paid_amount IS DISTINCT FROM p_provider_amount
               OR pg_catalog.upper(COALESCE(v_escrow.paid_currency, '')) <>
                  v_paid_currency
               OR v_transaction.status <> 'SUCCESS'
               OR v_attempt.status <> 'SUCCEEDED' THEN
                RAISE EXCEPTION 'État déjà terminé mais données incohérentes'
                    USING ERRCODE = '23514';
            END IF;

            RETURN pg_catalog.jsonb_build_object(
                'received', true,
                'status', 'SUCCEEDED',
                'already_processed', true
            );
        END IF;

        IF v_escrow.status NOT IN (
            'PENDING',
            'LOCKED',
            'FAILED',
            'EXPIRED'
        ) THEN
            RAISE EXCEPTION
                'État de facture non autorisé pour confirmation : %',
                v_escrow.status
                USING ERRCODE = '23514';
        END IF;

        -- Un succès tardif reste possible après un événement négatif.
        IF v_attempt.status NOT IN (
            'CREATING',
            'PENDING',
            'FAILED',
            'EXPIRED'
        ) THEN
            RAISE EXCEPTION
                'État de tentative non autorisé pour confirmation : %',
                v_attempt.status
                USING ERRCODE = '23514';
        END IF;

        -- Les trois écritures restent atomiques.
        UPDATE public.transactions
           SET status = 'SUCCESS',
               channel = 'PAXITY',
               updated_at = pg_catalog.now()
         WHERE id = v_transaction.id;

        UPDATE public.escrow
           SET status = 'COMPLETED',
               paid_amount = p_provider_amount,
               paid_currency = v_paid_currency,
               payment_method = 'PAXITY',
               channel = 'PAXITY',
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id;

        UPDATE public.paxity_payment_attempts
           SET status = 'SUCCEEDED',
               provider_transaction_id =
                   COALESCE(v_provider_tx, provider_transaction_id),
               updated_at = pg_catalog.now()
         WHERE id = v_attempt.id;

        RETURN pg_catalog.jsonb_build_object(
            'received', true,
            'status', 'SUCCEEDED',
            'already_processed', false
        );
    END IF;

    -- 8. Échec ou expiration : seule la tentative est clôturée.
    -- La facture reste payable.
    IF v_attempt.status = v_event_status THEN
        RETURN pg_catalog.jsonb_build_object(
            'received', true,
            'status', v_event_status,
            'already_processed', true
        );
    END IF;

    IF v_attempt.status NOT IN ('CREATING', 'PENDING') THEN
        RETURN pg_catalog.jsonb_build_object(
            'received', true,
            'ignored', true,
            'reason', 'ATTEMPT_NOT_ACTIVE'
        );
    END IF;

    UPDATE public.paxity_payment_attempts
       SET status = v_event_status,
           provider_transaction_id =
               COALESCE(v_provider_tx, provider_transaction_id),
           updated_at = pg_catalog.now()
     WHERE id = v_attempt.id;

    RETURN pg_catalog.jsonb_build_object(
        'received', true,
        'status', v_event_status,
        'already_processed', false
    );
END;
$function$;

-- Protection des permissions.
REVOKE ALL ON FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.process_paxity_webhook_atomic(
    uuid, text, text, text, numeric, text, text
) TO postgres, service_role;



-- Durcissement de la fonction de réservation des tentatives Paxity.
-- Toutes les fonctions système sont explicitement qualifiées.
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

COMMIT;