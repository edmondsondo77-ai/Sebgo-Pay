import {
  getAttemptIdFromDirectPayload,
  getPaymentTokenFromDirectPayload,
  getProviderAmount,
  getProviderCurrency,
  getProviderTransactionId,
  hmacSha256Hex,
  isObject,
  readBodyLimited,
  verifySignature,
} from "./paxity_webhook_utils.ts";

import {
  assert,
  assertEquals,
  assertFalse,
  assertNotEquals,
} from "https://deno.land/std@0.224.0/assert/mod.ts";

const UUID = "f333cc92-63cd-458b-9a3d-fe9875d72108";

function assertNull(actual: unknown): void {
  assertEquals(actual, null);
}

Deno.test("isObject accepte les objets et rejette les tableaux", () => {
  assert(isObject({ id: UUID }));
  assertFalse(isObject(null));
  assertFalse(isObject([]));
  assertFalse(isObject("texte"));
});

Deno.test("getProviderAmount accepte un entier positif", () => {
  assertEquals(getProviderAmount({ amount: 1500 }), 1500);
  assertEquals(getProviderAmount({ amount_minor: "2500" }), 2500);
});

Deno.test("getProviderAmount rejette les valeurs invalides", () => {
  assertNull(getProviderAmount({}));
  assertNull(getProviderAmount({ amount: 0 }));
  assertNull(getProviderAmount({ amount: -10 }));
  assertNull(getProviderAmount({ amount: 10.5 }));
  assertNull(getProviderAmount({ amount: "abc" }));
  assertNull(getProviderAmount({ amount: "" }));
});

Deno.test("getProviderCurrency normalise la devise", () => {
  assertEquals(getProviderCurrency({ currency: " xof " }), "XOF");
  assertEquals(getProviderCurrency({ currency: "xaf" }), "XAF");
  assertNull(getProviderCurrency({ currency: 123 }));
  assertNull(getProviderCurrency({ currency: " " }));
});

Deno.test("getProviderTransactionId valide et normalise l'identifiant", () => {
  assertEquals(
    getProviderTransactionId({ payments_tx_id: "  PAX-123  " }),
    "PAX-123",
  );
  assertEquals(
    getProviderTransactionId({ transaction_id: "TX-456" }),
    "TX-456",
  );
  assertNull(getProviderTransactionId({ payments_tx_id: " " }));
  assertNull(
    getProviderTransactionId({ payments_tx_id: "bad\nvalue" }),
  );
  assertNull(
    getProviderTransactionId({ payments_tx_id: "x".repeat(201) }),
  );
});

Deno.test("getAttemptIdFromDirectPayload lit les métadonnées", () => {
  assertEquals(
    getAttemptIdFromDirectPayload({
      metadata: { sebgo_attempt_id: UUID },
    }),
    UUID,
  );

  assertEquals(
    getAttemptIdFromDirectPayload({
      reference: `SEBGO-${UUID}`,
    }),
    UUID,
  );

  assertNull(
    getAttemptIdFromDirectPayload({
      metadata: { sebgo_attempt_id: "not-a-uuid" },
    }),
  );
});

Deno.test("getPaymentTokenFromDirectPayload lit le jeton", () => {
  assertEquals(
    getPaymentTokenFromDirectPayload({
      metadata: { sebgo_payment_token: "TOKEN-123" },
    }),
    "TOKEN-123",
  );

  assertNull(getPaymentTokenFromDirectPayload({}));
});

Deno.test("verifySignature accepte une signature HMAC valide", async () => {
  const secret = "test-secret-only";
  const rawBody = '{"type":"test.event"}';
  const timestamp = String(Math.floor(Date.now() / 1000));
  const digest = await hmacSha256Hex(secret, `${timestamp}.${rawBody}`);

  assert(
    await verifySignature(
      rawBody,
      `t=${timestamp},v1=${digest}`,
      secret,
    ),
  );
});

Deno.test("verifySignature rejette une signature incorrecte", async () => {
  const timestamp = String(Math.floor(Date.now() / 1000));

  assertFalse(
    await verifySignature(
      '{"type":"test.event"}',
      `t=${timestamp},v1=${"0".repeat(64)}`,
      "test-secret-only",
    ),
  );
});

Deno.test("verifySignature rejette une signature absente ou mal formée", async () => {
  assertFalse(await verifySignature("{}", null, "secret"));
  assertFalse(await verifySignature("{}", "invalid", "secret"));
  assertFalse(
    await verifySignature(
      "{}",
      `t=${Date.now()},v1=invalid`,
      "secret",
    ),
  );
});

Deno.test("verifySignature rejette une signature expirée", async () => {
  const secret = "test-secret-only";
  const rawBody = "{}";
  const oldTimestamp = String(Math.floor(Date.now() / 1000) - 600);
  const digest = await hmacSha256Hex(
    secret,
    `${oldTimestamp}.${rawBody}`,
  );

  assertFalse(
    await verifySignature(
      rawBody,
      `t=${oldTimestamp},v1=${digest}`,
      secret,
    ),
  );
});

Deno.test("readBodyLimited lit un corps dans la limite", async () => {
  const request = new Request("https://localhost/webhook", {
    method: "POST",
    body: '{"ok":true}',
  });

  assertEquals(await readBodyLimited(request, 100), '{"ok":true}');
});

Deno.test("readBodyLimited rejette un corps trop volumineux", async () => {
  const request = new Request("https://localhost/webhook", {
    method: "POST",
    body: "1234567890",
  });

  assertNull(await readBodyLimited(request, 5));
});
