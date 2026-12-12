CREATE OR REPLACE FUNCTION public.finalize_payment_attempt(
    p_attempt_id uuid,
    p_provider_transaction_id text,
    p_checkout_url text,
    p_expires_at timestamp with time zone,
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
    v_attempt public.paxity_payment_attempts%ROWTYPE;
    v_escrow public.escrow%ROWTYPE;
    v_initial_escrow_id uuid;
    v_buyer_phone text;
    v_buyer_country text;
    v_payment_method text;
BEGIN
    -- Première lecture sans verrou : la branche Paxity délègue
    -- directement aux fonctions qui verrouillent escrow en premier.
    SELECT a.*
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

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

    v_buyer_phone := NULLIF(pg_catalog.btrim(p_buyer_phone), '');
    v_buyer_country := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_buyer_country, ''))
    );
    v_payment_method := pg_catalog.upper(
        pg_catalog.btrim(COALESCE(p_payment_method, ''))
    );

    IF v_buyer_country = '' OR v_payment_method = '' THEN
        RETURN pg_catalog.jsonb_build_object('result', 'INVALID_PARAMETERS');
    END IF;

    v_initial_escrow_id := v_attempt.escrow_id;

    IF v_initial_escrow_id IS NULL THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_NOT_FOUND');
    END IF;

    -- Ordre de verrouillage cohérent avec les fonctions Paxity :
    -- escrow d'abord, puis tentative.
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

    -- Vérification de l'association après acquisition des verrous.
    IF v_attempt.provider_name IS DISTINCT FROM 'FAKE'
       OR v_attempt.escrow_id IS DISTINCT FROM v_initial_escrow_id
    THEN
        RETURN pg_catalog.jsonb_build_object('result', 'PROVIDER_MISMATCH');
    END IF;

    IF v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ATTEMPT_ESCROW_MISMATCH');
    END IF;

    IF v_escrow.status IS DISTINCT FROM 'PENDING' THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_STATE_CHANGED');
    END IF;

    -- Ne jamais écraser des métadonnées préexistantes différentes.
    IF (v_escrow.buyer_phone IS NOT NULL
        AND v_escrow.buyer_phone IS DISTINCT FROM v_buyer_phone)
       OR (v_escrow.buyer_country IS NOT NULL
        AND pg_catalog.upper(pg_catalog.btrim(v_escrow.buyer_country))
            IS DISTINCT FROM v_buyer_country)
       OR (v_escrow.payment_method IS NOT NULL
        AND pg_catalog.upper(pg_catalog.btrim(v_escrow.payment_method))
            IS DISTINCT FROM v_payment_method)
       OR (v_escrow.channel IS NOT NULL
        AND pg_catalog.upper(pg_catalog.btrim(v_escrow.channel))
            IS DISTINCT FROM 'FAKE')
    THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ESCROW_METADATA_CONFLICT'
        );
    END IF;

    -- Appel idempotent : même tentative, même référence.
    -- Les métadonnées manquantes sont complétées sans créer de paiement.
    IF v_attempt.status = 'PENDING' THEN
        IF v_attempt.provider_transaction_id
            IS DISTINCT FROM p_provider_transaction_id
        THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'PROVIDER_TRANSACTION_ID_CONFLICT'
            );
        END IF;

        UPDATE public.escrow
           SET buyer_phone = COALESCE(buyer_phone, v_buyer_phone),
               buyer_country = COALESCE(buyer_country, v_buyer_country),
               payment_method = COALESCE(payment_method, v_payment_method),
               channel = 'FAKE',
               updated_at = pg_catalog.now()
         WHERE id = v_escrow.id
           AND status = 'PENDING';

        RETURN pg_catalog.jsonb_build_object('result', 'FINALIZED');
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

    UPDATE public.escrow
       SET buyer_phone = COALESCE(buyer_phone, v_buyer_phone),
           buyer_country = COALESCE(buyer_country, v_buyer_country),
           payment_method = COALESCE(payment_method, v_payment_method),
           channel = 'FAKE',
           updated_at = pg_catalog.now()
     WHERE id = v_escrow.id
       AND status = 'PENDING';

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object('result', 'ESCROW_STATE_CHANGED');
    END IF;

    RETURN pg_catalog.jsonb_build_object('result', 'FINALIZED');
END;
$function$;