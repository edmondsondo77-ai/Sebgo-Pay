BEGIN;

-- Détecte les créations Paxity bloquées depuis au moins 10 minutes.
-- Ne déclare jamais le paiement échoué et ne relance aucun débit.

DO $precheck$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'paxity_payment_attempts'
          AND column_name IN (
              'provider_name',
              'created_at',
              'status',
              'escrow_id'
          )
        GROUP BY table_name
        HAVING count(*) = 4
    ) THEN
        RAISE EXCEPTION
            'Colonnes requises absentes de paxity_payment_attempts';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = 'public'
          AND table_name = 'escrow'
          AND column_name IN (
              'reconciliation_required',
              'reconciliation_reason',
              'reconciliation_detected_at'
          )
        GROUP BY table_name
        HAVING count(*) = 3
    ) THEN
        RAISE EXCEPTION
            'Colonnes de réconciliation absentes de escrow';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint c
        WHERE c.conrelid =
            'public.paxity_payment_attempts'::regclass
          AND c.contype = 'c'
          AND pg_catalog.pg_get_constraintdef(c.oid)
              ILIKE '%RECONCILIATION_REQUIRED%'
    ) THEN
        RAISE EXCEPTION
            'La contrainte de statut ne permet pas RECONCILIATION_REQUIRED';
    END IF;
END;
$precheck$;

CREATE OR REPLACE FUNCTION
    public.reconcile_stale_paxity_creations()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $function$
DECLARE
    v_count integer := 0;
    v_now timestamptz := pg_catalog.clock_timestamp();
BEGIN
    WITH candidates AS MATERIALIZED (
        SELECT
            e.id AS escrow_id,
            a.id AS attempt_id
        FROM public.escrow e
        JOIN public.paxity_payment_attempts a
          ON a.escrow_id = e.id
        WHERE a.provider_name = 'PAXITY'
          AND a.status = 'CREATING'
          AND a.created_at <= v_now - interval '10 minutes'
          AND COALESCE(e.reconciliation_required, false) = false
        ORDER BY a.created_at ASC
        LIMIT 100
        FOR UPDATE OF e SKIP LOCKED
    ),
    updated_attempts AS (
        UPDATE public.paxity_payment_attempts a
           SET status = 'RECONCILIATION_REQUIRED',
               updated_at = v_now
          FROM candidates c
         WHERE a.id = c.attempt_id
           AND a.provider_name = 'PAXITY'
           AND a.status = 'CREATING'
        RETURNING a.escrow_id
    )
    UPDATE public.escrow e
       SET reconciliation_required = true,
           reconciliation_reason = COALESCE(
               e.reconciliation_reason,
               'PAXITY_CREATION_TIMEOUT'
           ),
           reconciliation_detected_at = COALESCE(
               e.reconciliation_detected_at,
               v_now
           )
      FROM (
          SELECT DISTINCT escrow_id
          FROM updated_attempts
      ) changed
     WHERE e.id = changed.escrow_id;

    GET DIAGNOSTICS v_count = ROW_COUNT;

    RETURN v_count;
END;
$function$;

ALTER FUNCTION public.reconcile_stale_paxity_creations()
    OWNER TO postgres;

REVOKE ALL ON FUNCTION
    public.reconcile_stale_paxity_creations()
    FROM PUBLIC, anon, authenticated;

GRANT EXECUTE ON FUNCTION
    public.reconcile_stale_paxity_creations()
    TO service_role;

COMMIT;