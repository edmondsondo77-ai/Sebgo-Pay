import { PaxityPaymentProvider } from "./paxity_payment_provider.ts";
import { assertFakeEnvironment } from "./fake_environment.ts";
import type { PaymentProviderAdapter } from "./payment_provider.ts";
import {
  FakePaymentProvider,
  type ProviderEnvironmentReader,
} from "./fake_payment_provider.ts";

export function createPaymentProvider(
  getEnv: ProviderEnvironmentReader = (name) => Deno.env.get(name),
): PaymentProviderAdapter {
  const configuredProvider = getEnv("PAYMENT_PROVIDER");

  if (!configuredProvider?.trim()) {
    throw new Error("PAYMENT_PROVIDER must be explicitly configured.");
  }

  const selectedProvider = configuredProvider.trim().toUpperCase();

  switch (selectedProvider) {
    case "PAXITY":
      return new PaxityPaymentProvider();

    case "FAKE":
      assertFakeEnvironment(getEnv);
      return new FakePaymentProvider(getEnv);

    default:
      throw new Error("Unsupported PAYMENT_PROVIDER configuration.");
  }
}
