BEGIN;

CREATE TABLE public.qr_payment_requests (
    customer_id uuid NOT NULL
        REFERENCES public.profiles(id) ON DELETE RESTRICT,
    request_id uuid NOT NULL,
    merchant_id uuid NOT NULL
        REFERENCES public.profiles(id) ON DELETE RESTRICT,
    amount numeric NOT NULL,
    currency text NOT NULL,
    escrow_id uuid NOT NULL
        REFERENCES public.escrow(id) ON DELETE RESTRICT,
    transaction_id uuid NOT NULL
        REFERENCES public.transactions(id) ON DELETE RESTRICT,
    created_at timestamptz NOT NULL DEFAULT pg_catalog.now(),

    CONSTRAINT qr_payment_requests_pkey
        PRIMARY KEY (customer_id, request_id),

    CONSTRAINT qr_payment_requests_amount_check
        CHECK (amount > 0 AND amount = pg_catalog.trunc(amount)),

    CONSTRAINT qr_payment_requests_currency_check
        CHECK (currency IN ('XOF', 'XAF'))
);

ALTER TABLE public.qr_payment_requests ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON TABLE public.qr_payment_requests
    FROM PUBLIC, anon, authenticated, service_role;

CREATE INDEX qr_payment_requests_merchant_created_idx
    ON public.qr_payment_requests (merchant_id, created_at DESC);



COMMIT;