/**
 * Contrat commun des fournisseurs de paiement SebGo Pay.
 *
 * Réservé aux Supabase Edge Functions.
 * La création d'une demande ne confirme jamais un paiement.
 */

export type PaymentProviderName = "PAXITY" | "FAKE";

export type PaymentCurrency = "XOF" | "XAF";

export type PaymentProviderFailureOutcome =
  | "REJECTED"
  | "UNKNOWN";

export interface PaymentProviderCreateRequest {
  readonly attemptId: string;
  readonly escrowId: string;
  readonly amount: number;
  readonly currency: PaymentCurrency;
  readonly paymentMethod: string;
  readonly providerMethod: string;
  readonly countryCode: string;
  readonly customerPhone: string;
  readonly idempotencyKey: string;
  readonly description: string;
  readonly metadata: Readonly<Record<string, string>>;
}

export interface PaymentProviderCreateResult {
  readonly status: "PENDING";
  readonly providerTransactionId?: string | null;
  readonly reference?: string | null;
  readonly redirectUrl?: string | null;
  readonly expiresAt?: string | null;
}

export class PaymentProviderError extends Error {
  readonly outcome: PaymentProviderFailureOutcome;
  readonly httpStatus: number | null;
  readonly providerMessage: string | null;

  constructor(params: {
    message: string;
    outcome: PaymentProviderFailureOutcome;
    httpStatus?: number | null;
    providerMessage?: string | null;
  }) {
    super(params.message);

    this.name = "PaymentProviderError";
    this.outcome = params.outcome;
    this.httpStatus = params.httpStatus ?? null;
    this.providerMessage = params.providerMessage ?? null;
  }
}

export interface PaymentProviderAdapter {
  readonly name: PaymentProviderName;

  validateConfiguration(): void;

  createPayment(
    request: PaymentProviderCreateRequest,
  ): Promise<PaymentProviderCreateResult>;
}
