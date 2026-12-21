import {
  type PaymentProviderAdapter,
  type PaymentProviderCreateRequest,
  type PaymentProviderCreateResult,
} from "./payment_provider.ts";
import { assertFakeEnvironment } from "./fake_environment.ts";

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
    assertFakeEnvironment(this.getEnv);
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
