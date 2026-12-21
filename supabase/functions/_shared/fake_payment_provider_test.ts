import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { FakePaymentProvider } from "./fake_payment_provider.ts";

const request = {
  attemptId: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
  escrowId: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb",
  amount: 1500,
  currency: "XOF" as const,
  paymentMethod: "WAVE_SN",
  providerMethod: "WAVE",
  countryCode: "SN",
  customerPhone: "+221770000000",
  idempotencyKey: "fake-idempotency-001",
  description: "Test Fake",
  metadata: {},
};

Deno.test("Fake exige explicitement un environnement local", () => {
  const provider = new FakePaymentProvider((name) => {
    if (name === "APP_ENV") return "local";
    if (name === "PAYMENT_PROVIDER") return "FAKE";
    if (name === "SUPABASE_URL") return "http://kong:8000";
    return undefined;
  });

  provider.validateConfiguration();
});

Deno.test("Fake refuse un environnement non déclaré", () => {
  const provider = new FakePaymentProvider(() => undefined);

  let rejected = false;

  try {
    provider.validateConfiguration();
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});

Deno.test("Fake refuse un environnement déployé", () => {
  const provider = new FakePaymentProvider((name) => {
    if (name === "APP_ENV") return "development";
    if (name === "DENO_DEPLOYMENT_ID") return "deployed-function";
    return undefined;
  });

  let rejected = false;

  try {
    provider.validateConfiguration();
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});

Deno.test("Fake crée uniquement une tentative PENDING", async () => {
  const provider = new FakePaymentProvider((name) => {
    if (name === "APP_ENV") return "local";
    if (name === "PAYMENT_PROVIDER") return "FAKE";
    if (name === "SUPABASE_URL") return "http://kong:8000";
    return undefined;
  });

  const result = await provider.createPayment(request);

  assertEquals(result.status, "PENDING");
  assertEquals(
    result.providerTransactionId,
    `FAKE-${request.attemptId}`,
  );
  assertEquals(result.redirectUrl, null);
  assertEquals(result.expiresAt, null);
});

Deno.test("Fake accepte le staging explicitement configuré", () => {
  const provider = new FakePaymentProvider((name) => {
    if (name === "APP_ENV") return "staging";
    if (name === "PAYMENT_PROVIDER") return "FAKE";
    if (name === "SUPABASE_URL") {
      return "https://hekiswqvcfkbnhbqrzzd.supabase.co";
    }
    if (name === "DENO_DEPLOYMENT_ID") {
      return "hekiswqvcfkbnhbqrzzd_fake-payment-confirmation_1";
    }
    return undefined;
  });

  provider.validateConfiguration();
});

Deno.test("Fake refuse le projet de production", () => {
  const provider = new FakePaymentProvider((name) => {
    if (name === "APP_ENV") return "staging";
    if (name === "PAYMENT_PROVIDER") return "FAKE";
    if (name === "SUPABASE_URL") {
      return "https://ectruwhkrwnnzmpnyiue.supabase.co";
    }
    if (name === "DENO_DEPLOYMENT_ID") return "production-deployment";
    return undefined;
  });

  let rejected = false;
  try {
    provider.validateConfiguration();
  } catch {
    rejected = true;
  }

  assertEquals(rejected, true);
});
