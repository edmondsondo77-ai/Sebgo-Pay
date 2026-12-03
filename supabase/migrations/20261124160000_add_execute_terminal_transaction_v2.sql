
-- ============================================================
-- SebGo Pay
-- Migration : restauration de execute_terminal_transaction_v2
-- Source : définition vérifiée sur la base Supabase distante
-- ============================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.execute_terminal_transaction_v2(
    p_action_type text,
    p_amount numeric,
    p_currency text,
    p_id text,
    p_merchant_id text,
    p_recipient_phone text DEFAULT NULL::text,
    p_timestamp timestamp with time zone DEFAULT now()
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
    v_id uuid;
    v_merchant_id uuid;
    v_action text;
    v_currency text;
    v_token text;
    v_timestamp timestamptz;
    v_recipient_phone text;
    v_existing public.transactions%ROWTYPE;
BEGIN
    -- 1. Vérification des identifiants.
    IF p_id IS NULL OR p_merchant_id IS NULL THEN
        RAISE EXCEPTION
            'Identifiant de transaction ou marchand manquant.';
    END IF;

    BEGIN
        v_id := p_id::uuid;
        v_merchant_id := p_merchant_id::uuid;
    EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Identifiant UUID invalide.';
    END;

    -- 2. Normalisation.
    v_action := lower(pg_catalog.btrim(p_action_type));
    v_currency := upper(pg_catalog.btrim(p_currency));
    v_recipient_phone :=
        NULLIF(pg_catalog.btrim(p_recipient_phone), '');
    v_timestamp := COALESCE(p_timestamp, now());

    -- 3. Validation.
    IF v_action IS NULL OR
       v_action NOT IN ('share', 'p2p', 'p2p_transfer') THEN
        RAISE EXCEPTION 'Type d''action non autorisé.';
    END IF;

    IF p_amount IS NULL OR
       p_amount <= 0 OR
       p_amount > 1000000000 THEN
        RAISE EXCEPTION 'Montant invalide.';
    END IF;

    IF v_currency IS NULL OR
       v_currency !~ '^[A-Z]{3}$' THEN
        RAISE EXCEPTION 'Devise invalide.';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM public.profiles p
        WHERE p.id = v_merchant_id
          AND p.role = 'merchant'
          AND p.is_active IS TRUE
    ) THEN
        RAISE EXCEPTION 'Marchand inexistant ou inactif.';
    END IF;

    IF v_action IN ('p2p', 'p2p_transfer') THEN
        IF v_recipient_phone IS NULL OR
           v_recipient_phone !~ '^\+?[0-9]{6,19}$' THEN
            RAISE EXCEPTION 'Numéro du bénéficiaire invalide.';
        END IF;
    ELSIF v_recipient_phone IS NOT NULL THEN
        RAISE EXCEPTION
            'Numéro bénéficiaire interdit pour cette action.';
    END IF;

    -- 4. Protection contre les doublons.
    PERFORM pg_catalog.pg_advisory_xact_lock(
        pg_catalog.hashtextextended(v_id::text, 0)
    );

    SELECT *
    INTO v_existing
    FROM public.transactions
    WHERE id = v_id
    FOR UPDATE;

    -- 5. Récupération d'une transaction existante.
    IF FOUND THEN
        IF v_existing.merchant_id IS DISTINCT FROM v_merchant_id
           OR v_existing.amount IS DISTINCT FROM p_amount
           OR v_existing.currency IS DISTINCT FROM v_currency
           OR v_existing.action_type IS DISTINCT FROM v_action
           OR v_existing.recipient_phone
                IS DISTINCT FROM v_recipient_phone THEN
            RAISE EXCEPTION
                'Identifiant déjà utilisé pour une autre transaction.';
        END IF;

        v_token := v_existing.payment_token;

        IF v_action = 'share' THEN
            IF v_token IS NULL OR NOT EXISTS (
                SELECT 1
                FROM public.escrow e
                WHERE e.id = v_id
                  AND e.merchant_id = v_merchant_id
                  AND e.payment_token = v_token
                  AND e.amount = p_amount
                  AND e.currency = v_currency
            ) THEN
                RAISE EXCEPTION
                    'Facture associée incohérente ou manquante.';
            END IF;

            IF v_existing.escrow_id IS DISTINCT FROM v_id THEN
                RAISE EXCEPTION
                    'Association transaction-facture incohérente.';
            END IF;
        END IF;

        RETURN pg_catalog.jsonb_build_object(
            'transaction_id', v_id,
            'payment_token', v_token,
            'status', v_existing.status,
            'already_exists', true
        );
    END IF;

    -- 6. Génération du token exclusivement côté serveur.
    IF v_action = 'share' THEN
        v_token := pg_catalog.gen_random_uuid()::text;
    ELSE
        v_token := NULL;
    END IF;

    -- 7. Création de la facture SHARE.
    IF v_action = 'share' THEN
        INSERT INTO public.escrow (
            id,
            payment_token,
            amount,
            currency,
            merchant_id,
            status,
            action_type,
            created_at
        )
        VALUES (
            v_id,
            v_token,
            p_amount,
            v_currency,
            v_merchant_id,
            'PENDING',
            'share',
            v_timestamp
        );
    END IF;

    -- 8. Création de la transaction.
    INSERT INTO public.transactions (
        id,
        merchant_id,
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
        v_id,
        v_merchant_id,
        p_amount,
        v_currency,
        v_action,
        v_token,
        v_recipient_phone,
        CASE WHEN v_action = 'share' THEN v_id ELSE NULL END,
        'PENDING',
        v_timestamp
    );

    RETURN pg_catalog.jsonb_build_object(
        'transaction_id', v_id,
        'payment_token', v_token,
        'status', 'PENDING',
        'already_exists', false
    );
END;
$function$;

-- ============================================================
-- Permissions : accès exclusivement serveur
-- ============================================================

REVOKE ALL ON FUNCTION
public.execute_terminal_transaction_v2(
    text,
    numeric,
    text,
    text,
    text,
    text,
    timestamp with time zone
)
FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
public.execute_terminal_transaction_v2(
    text,
    numeric,
    text,
    text,
    text,
    text,
    timestamp with time zone
)
TO postgres, service_role;

COMMIT;
