import { PaxityPaymentProvider } from "./paxity_payment_provider.ts";
import type { PaymentProviderAdapter } from "./payment_provider.ts";
import {
  FakePaymentProvider,
  type ProviderEnvironmentReader,
} from "./fake_payment_provider.ts";

export function createPaymentProvider(
  getEnv: ProviderEnvironmentReader = (name) => Deno.env.get(name),
): PaymentProviderAdapter {
  const selectedProvider = (getEnv("PAYMENT_PROVIDER") ?? "PAXITY")
    .trim()
    .toUpperCase();

  switch (selectedProvider) {
    case "PAXITY":
      return new PaxityPaymentProvider();

    case "FAKE":
      return new FakePaymentProvider(getEnv);

    default:
      throw new Error("Unsupported PAYMENT_PROVIDER configuration.");
  }
}
