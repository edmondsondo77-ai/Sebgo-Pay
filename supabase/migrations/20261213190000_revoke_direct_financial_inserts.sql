BEGIN;

REVOKE INSERT ON TABLE
    public.escrow,
    public.transactions
FROM authenticated;

COMMIT;