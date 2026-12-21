import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createPaymentProvider } from "./payment_provider_factory.ts";

Deno.test("Une configuration fournisseur absente est refusée", () => {
  let rejected = false;

  try {
    createPaymentProvider(() => undefined);
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});

Deno.test("PAXITY peut être sélectionné explicitement", () => {
  const provider = createPaymentProvider(() => "PAXITY");

  assertEquals(provider.name, "PAXITY");
});

Deno.test("FAKE peut être sélectionné explicitement en local", () => {
  const env: Record<string, string> = {
    PAYMENT_PROVIDER: "FAKE",
    APP_ENV: "local",
    SUPABASE_URL: "http://kong:8000",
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

Deno.test("FAKE est refuse pour le projet de production", () => {
  const env: Record<string, string> = {
    PAYMENT_PROVIDER: "FAKE",
    APP_ENV: "staging",
    SUPABASE_URL: "https://ectruwhkrwnnzmpnyiue.supabase.co",
    DENO_DEPLOYMENT_ID: "production-deployment",
  };

  let rejected = false;
  try {
    createPaymentProvider((name) => env[name]);
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});
