import { PaxityPaymentProvider } from "./paxity_payment_provider.ts";
import { PaymentProviderError } from "./payment_provider.ts";

function assert(condition: boolean, message: string): void {
  if (!condition) throw new Error(message);
}

function assertEqual<T>(actual: T, expected: T, message: string): void {
  if (actual !== expected) {
    throw new Error(`${message}: expected ${expected}, received ${actual}`);
  }
}

const request = {
  attemptId: "attempt-test-001",
  escrowId: "escrow-test-001",
  amount: 5000,
  currency: "XOF" as const,
  paymentMethod: "WAVE_SN",
  providerMethod: "WAVE",
  countryCode: "SN",
  customerPhone: "+221770000000",
  idempotencyKey: "idempotency-test-001",
  description: "Test SebGo Pay",
  metadata: {
    reference: "SEBGO-attempt-test-001",
    sebgo_attempt_id: "attempt-test-001",
    sebgo_escrow_id: "escrow-test-001",
    sebgo_payment_token: "test-token",
    payment_method: "WAVE_SN",
  },
};

Deno.test("PaxityPaymentProvider - tests complémentaires de sécurité", async () => {
  const provider = new PaxityPaymentProvider();
  const originalFetch = globalThis.fetch;

  const originalEnv = {
    apiKey: Deno.env.get("PAXITY_API_KEY"),
    organizationId: Deno.env.get("PAXITY_ORGANIZATION_ID"),
    baseUrl: Deno.env.get("PAXITY_API_BASE_URL"),
    environment: Deno.env.get("PAXITY_ENV"),
  };

  const restore = (name: string, value: string | undefined) => {
    if (value === undefined) {
      Deno.env.delete(name);
    } else {
      Deno.env.set(name, value);
    }
  };

  try {
    // 1. Une configuration sans clé API doit être refusée.
    Deno.env.delete("PAXITY_API_KEY");

    let configurationRejected = false;

    try {
      provider.validateConfiguration();
    } catch (error) {
      configurationRejected = error instanceof Error &&
        error.message === "PAXITY_CONFIGURATION_MISSING";
    }

    assert(
      configurationRejected,
      "Une clé API absente doit empêcher la validation de configuration",
    );

    // Préparer une configuration de test fictive.
    Deno.env.set("PAXITY_API_KEY", "TEST_ONLY_NOT_A_REAL_KEY");
    Deno.env.set(
      "PAXITY_ORGANIZATION_ID",
      "efd0b546-678b-4b60-a292-3498c1b79e7c",
    );
    Deno.env.set("PAXITY_API_BASE_URL", "https://api-v2.paxity.io");
    Deno.env.set("PAXITY_ENV", "test");

    provider.validateConfiguration();

    // 2. Vérifier les en-têtes et toutes les métadonnées transmises.
    let capturedUrl = "";
    let capturedInit: RequestInit | undefined;

    globalThis.fetch = async (input, init) => {
      capturedUrl = String(input);
      capturedInit = init;

      return new Response(
        JSON.stringify({
          id: "provider-transaction-002",
          redirect_url: "https://checkout-v2.paxity.io/session/test",
          expires_at: "2026-12-05T12:00:00.000Z",
        }),
        { status: 200 },
      );
    };

    const result = await provider.createPayment(request);

    assertEqual(
      result.status,
      "PENDING",
      "Une création ne doit jamais être déclarée réussie",
    );

    assertEqual(
      capturedUrl,
      "https://api-v2.paxity.io/v2/external/transactions",
      "Endpoint Paxity",
    );

    const headers = new Headers(capturedInit?.headers);

    assertEqual(
      headers.get("Idempotency-Key"),
      request.idempotencyKey,
      "Clé d'idempotence exacte",
    );

    assertEqual(
      headers.get("X-Api-Key"),
      "TEST_ONLY_NOT_A_REAL_KEY",
      "Clé API transmise dans l'en-tête",
    );

    assertEqual(
      headers.get("organizationId"),
      "efd0b546-678b-4b60-a292-3498c1b79e7c",
      "Organisation Paxity",
    );

    assertEqual(
      headers.get("X-Paxity-Env"),
      "test",
      "Environnement Paxity",
    );

    const payload = JSON.parse(String(capturedInit?.body));

    assertEqual(payload.amount_minor, request.amount, "Montant exact");
    assertEqual(payload.currency, request.currency, "Devise exacte");
    assertEqual(payload.method, request.providerMethod, "Méthode fournisseur");
    assertEqual(payload.country, request.countryCode, "Pays exact");
    assertEqual(
      payload.customer.phone,
      request.customerPhone,
      "Téléphone exact",
    );

    assertEqual(
      payload.metadata.sebgo_attempt_id,
      request.metadata.sebgo_attempt_id,
      "Identifiant de tentative transmis",
    );

    assertEqual(
      payload.metadata.sebgo_escrow_id,
      request.metadata.sebgo_escrow_id,
      "Identifiant escrow transmis",
    );

    assertEqual(
      payload.metadata.sebgo_payment_token,
      request.metadata.sebgo_payment_token,
      "Jeton de paiement transmis",
    );

    assertEqual(
      payload.metadata.reference,
      request.metadata.reference,
      "Référence SebGo transmise",
    );

    // 3. Une réponse HTTP 200 incomplète reste PENDING.
    globalThis.fetch = async () =>
      new Response(
        JSON.stringify({ message: "Request accepted" }),
        { status: 200 },
      );

    const incompleteResult = await provider.createPayment(request);

    assertEqual(
      incompleteResult.status,
      "PENDING",
      "Une réponse incomplète ne doit pas devenir SUCCESS",
    );

    assertEqual(
      incompleteResult.providerTransactionId,
      null,
      "Identifiant absent",
    );

    assertEqual(
      incompleteResult.redirectUrl,
      null,
      "URL absente",
    );

    assertEqual(
      incompleteResult.expiresAt,
      null,
      "Expiration absente",
    );

    console.log("Configuration absente : validée");
    console.log("Idempotence et métadonnées : validées");
    console.log("Réponse HTTP 200 incomplète : validée");
  } finally {
    globalThis.fetch = originalFetch;

    restore("PAXITY_API_KEY", originalEnv.apiKey);
    restore("PAXITY_ORGANIZATION_ID", originalEnv.organizationId);
    restore("PAXITY_API_BASE_URL", originalEnv.baseUrl);
    restore("PAXITY_ENV", originalEnv.environment);
  }
});
