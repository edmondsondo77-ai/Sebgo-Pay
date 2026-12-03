-- ============================================================
-- SebGo Pay
-- Migration : support des paiements QR
-- Date : 26 novembre 2026
-- ============================================================

BEGIN;

-- 1. Ajouter l'identité du client payeur.

ALTER TABLE public.escrow
    ADD COLUMN IF NOT EXISTS customer_id uuid;

ALTER TABLE public.transactions
    ADD COLUMN IF NOT EXISTS customer_id uuid;


-- 2. Ajouter les références vers profiles.

DO $migration$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.escrow'::regclass
          AND conname = 'escrow_customer_id_fkey'
    ) THEN
        ALTER TABLE public.escrow
            ADD CONSTRAINT escrow_customer_id_fkey
            FOREIGN KEY (customer_id)
            REFERENCES public.profiles(id)
            ON DELETE RESTRICT;
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint
        WHERE conrelid = 'public.transactions'::regclass
          AND conname = 'transactions_customer_id_fkey'
    ) THEN
        ALTER TABLE public.transactions
            ADD CONSTRAINT transactions_customer_id_fkey
            FOREIGN KEY (customer_id)
            REFERENCES public.profiles(id)
            ON DELETE RESTRICT;
    END IF;
END;
$migration$;


-- 3. Index pour les recherches par client.

CREATE INDEX IF NOT EXISTS idx_escrow_customer_id
    ON public.escrow(customer_id)
    WHERE customer_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_transactions_customer_id
    ON public.transactions(customer_id)
    WHERE customer_id IS NOT NULL;


-- 4. Vérifier les doublons avant de garantir l'unicité.

DO $migration$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM public.transactions
        WHERE payment_token IS NOT NULL
        GROUP BY payment_token
        HAVING COUNT(*) > 1
    ) THEN
        RAISE EXCEPTION
            'Migration interrompue : payment_token dupliqué.';
    END IF;
END;
$migration$;


-- 5. Garantir l'unicité des jetons non nuls.

CREATE UNIQUE INDEX IF NOT EXISTS
    transactions_payment_token_unique_idx
ON public.transactions(payment_token)
WHERE payment_token IS NOT NULL;


-- 6. Documenter les colonnes.

COMMENT ON COLUMN public.escrow.customer_id IS
    'Client authentifié ayant initié le paiement. NULL pour les anciennes opérations.';

COMMENT ON COLUMN public.transactions.customer_id IS
    'Client authentifié ayant initié la transaction. NULL pour les anciennes opérations.';

COMMIT;
