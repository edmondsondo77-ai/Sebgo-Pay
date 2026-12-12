import {
  type PaymentProviderAdapter,
  type PaymentProviderCreateRequest,
  type PaymentProviderCreateResult,
} from "./payment_provider.ts";

export type ProviderEnvironmentReader = (
  name: string,
) => string | undefined;

export class FakePaymentProvider implements PaymentProviderAdapter {
  readonly name = "FAKE" as const;

  constructor(
    private readonly getEnv: ProviderEnvironmentReader = (name) =>
      Deno.env.get(name),
  ) {}

  validateConfiguration(): void {
    const appEnvironment = (this.getEnv("APP_ENV") ?? "")
      .trim()
      .toLowerCase();

    const deploymentId = (this.getEnv("DENO_DEPLOYMENT_ID") ?? "").trim();

    if (
      appEnvironment !== "local" &&
      appEnvironment !== "development"
    ) {
      throw new Error(
        "FAKE provider is allowed only in an explicit local/development environment.",
      );
    }

    if (deploymentId.length > 0) {
      throw new Error(
        "FAKE provider is disabled in deployed Supabase Edge Functions.",
      );
    }
  }

  async createPayment(
    request: PaymentProviderCreateRequest,
  ): Promise<PaymentProviderCreateResult> {
    this.validateConfiguration();

    return {
      status: "PENDING",
      providerTransactionId: `FAKE-${request.attemptId}`,
      reference: `FAKE-${request.attemptId}`,
      redirectUrl: null,
      expiresAt: null,
    };
  }
}
