CREATE UNIQUE INDEX IF NOT EXISTS paxity_payment_attempts_provider_transaction_id_key
ON public.paxity_payment_attempts (provider_transaction_id)
WHERE provider_transaction_id IS NOT NULL
  AND btrim(provider_transaction_id) <> '';
