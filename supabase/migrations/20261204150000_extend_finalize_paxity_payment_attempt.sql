BEGIN;

CREATE OR REPLACE FUNCTION public.finalize_paxity_payment_attempt(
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
    v_provider_tx text;
    v_checkout_url text;
    v_buyer_phone text;
    v_buyer_country text;
    v_payment_method text;
BEGIN
    -- 1. Validation des paramètres.
    IF p_attempt_id IS NULL
       OR NULLIF(pg_catalog.btrim(COALESCE(p_buyer_country, '')), '') IS NULL
       OR NULLIF(pg_catalog.btrim(COALESCE(p_payment_method, '')), '') IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PARAMETERS'
        );
    END IF;

    -- Un identifiant fournisseur est obligatoire pour finaliser.
    v_provider_tx := NULLIF(
        pg_catalog.btrim(COALESCE(p_provider_transaction_id, '')),
        ''
    );

    IF v_provider_tx IS NULL
       OR pg_catalog.length(v_provider_tx) > 200
       OR v_provider_tx ~ '[[:cntrl:]]' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_PROVIDER_TRANSACTION_ID'
        );
    END IF;

    -- 2. Validation de l'URL de paiement.
    v_checkout_url := NULLIF(
        pg_catalog.btrim(COALESCE(p_checkout_url, '')),
        ''
    );

    IF v_checkout_url IS NOT NULL
       AND (
           v_checkout_url !~* '^https://'
           OR v_checkout_url ~ '[[:cntrl:]]'
           OR pg_catalog.length(v_checkout_url) > 2048
       ) THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'INVALID_CHECKOUT_URL'
        );
    END IF;

    v_buyer_phone := NULLIF(
        pg_catalog.btrim(COALESCE(p_buyer_phone, '')),
        ''
    );

    v_buyer_country := pg_catalog.upper(
        pg_catalog.btrim(p_buyer_country)
    );

    v_payment_method := pg_catalog.upper(
        pg_catalog.btrim(p_payment_method)
    );

    -- 3. Identifier la facture liée à la tentative.
    SELECT a.escrow_id
      INTO v_escrow_id
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id;

    IF NOT FOUND OR v_escrow_id IS NULL THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_NOT_FOUND'
        );
    END IF;

    -- 4. Premier verrou : Escrow.
    SELECT *
      INTO v_escrow
      FROM public.escrow AS e
     WHERE e.id = v_escrow_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ESCROW_NOT_FOUND'
        );
    END IF;

    -- 5. Deuxième verrou : tentative.
    SELECT *
      INTO v_attempt
      FROM public.paxity_payment_attempts AS a
     WHERE a.id = p_attempt_id
     FOR UPDATE;

    IF NOT FOUND THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_NOT_FOUND'
        );
    END IF;

    -- 6. Vérification de cohérence.
    IF v_attempt.escrow_id IS DISTINCT FROM v_escrow.id
       OR v_attempt.payment_token IS DISTINCT FROM v_escrow.payment_token THEN
        RAISE EXCEPTION 'Association tentative-facture incohérente'
            USING ERRCODE = '23514';
    END IF;

    -- 7. Ne jamais faire régresser un paiement confirmé.
    IF v_attempt.status = 'SUCCEEDED'
       AND v_escrow.status = 'COMPLETED' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ALREADY_SUCCEEDED',
            'status', 'SUCCEEDED'
        );
    END IF;

    IF v_escrow.status = 'COMPLETED' THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'PAYMENT_ALREADY_COMPLETED'
        );
    END IF;

    -- 8. Vérifier les états autorisés.
    IF v_attempt.status NOT IN ('CREATING', 'PENDING') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ATTEMPT_STATE_CHANGED',
            'attempt_status', v_attempt.status
        );
    END IF;

    IF v_escrow.status NOT IN ('PENDING', 'FAILED', 'EXPIRED') THEN
        RETURN pg_catalog.jsonb_build_object(
            'result', 'ESCROW_STATE_CHANGED',
            'escrow_status', v_escrow.status
        );
    END IF;

    -- 9. Protection contre le remplacement de l'identifiant fournisseur.
    IF v_attempt.status = 'PENDING'
       AND NULLIF(
           pg_catalog.btrim(
               COALESCE(v_attempt.provider_transaction_id, '')
           ),
           ''
       ) IS NOT NULL THEN

        IF v_attempt.provider_transaction_id IS DISTINCT FROM v_provider_tx THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'PROVIDER_TRANSACTION_ID_CONFLICT',
                'status', v_attempt.status
            );
        END IF;

        -- Même identifiant : répétition idempotente.
        -- Ne pas réécrire les données déjà finalisées.
        IF v_escrow.status = 'PENDING' THEN
            RETURN pg_catalog.jsonb_build_object(
                'result', 'FINALIZED',
                'status', 'PENDING',
                'attempt_id', v_attempt.id,
                'checkout_url', v_attempt.checkout_url,
                'expires_at', v_attempt.expires_at,
                'idempotent', true
            );
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'result', 'ESCROW_STATE_CHANGED',
            'escrow_status', v_escrow.status
        );
    END IF;

    -- 10. Mise à jour atomique de la tentative.
    UPDATE public.paxity_payment_attempts
       SET status = 'PENDING',
           provider_transaction_id = v_provider_tx,
           checkout_url = v_checkout_url,
           expires_at = p_expires_at,
           updated_at = pg_catalog.now()
     WHERE id = v_attempt.id;

    -- 10. Mise à jour atomique de l'Escrow.
    UPDATE public.escrow
       SET buyer_phone = v_buyer_phone,
           buyer_country = v_buyer_country,
           payment_method = v_payment_method,
           channel = 'PAXITY',
           status = 'PENDING',
           updated_at = pg_catalog.now()
     WHERE id = v_escrow.id;

    RETURN pg_catalog.jsonb_build_object(
        'result', 'FINALIZED',
        'status', 'PENDING',
        'attempt_id', v_attempt.id,
        'checkout_url', v_checkout_url,
        'expires_at', p_expires_at
    );
END;
$function$;

REVOKE ALL ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION public.finalize_paxity_payment_attempt(
    uuid, text, text, timestamptz, text, text, text
) TO postgres, service_role;

COMMIT;