import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createPaymentProvider } from "./payment_provider_factory.ts";

Deno.test("PAXITY reste le fournisseur par défaut", () => {
  const provider = createPaymentProvider(() => undefined);

  assertEquals(provider.name, "PAXITY");
});

Deno.test("FAKE peut être sélectionné explicitement en local", () => {
  const env: Record<string, string> = {
    PAYMENT_PROVIDER: "FAKE",
    APP_ENV: "local",
  };

  const provider = createPaymentProvider((name) => env[name]);

  assertEquals(provider.name, "FAKE");
  provider.validateConfiguration();
});

Deno.test("Un fournisseur inconnu est refusé", () => {
  let rejected = false;

  try {
    createPaymentProvider(() => "UNKNOWN");
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});
