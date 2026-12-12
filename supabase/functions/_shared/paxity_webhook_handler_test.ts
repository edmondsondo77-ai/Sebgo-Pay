import {
  createWebhookHandler,
  type WebhookDependencies,
} from "./paxity_webhook_handler.ts";

import {
  assert,
  assertEquals,
  assertFalse,
} from "https://deno.land/std@0.224.0/assert/mod.ts";

import { hmacSha256Hex } from "./paxity_webhook_utils.ts";

const UUID = "f333cc92-63cd-458b-9a3d-fe9875d72108";
const SECRET = "webhook-test-secret";

function fakeAttempt(overrides: Record<string, unknown> = {}) {
  return {
    id: UUID,
    escrow_id: "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa",
    payment_token: "TOKEN-TEST-123",
    session_id: "SESSION-TEST-123",
    status: "PENDING",
    provider_transaction_id: null,
    provider_name: "PAXITY",
    ...overrides,
  };
}

function fakeDependencies(options: {
  attempt?: ReturnType<typeof fakeAttempt> | null;
  rpcResult?: unknown;
} = {}) {
  const calls = {
    client: 0,
    lookup: [] as Array<{ column: string; value: string }>,
    providerFilters: [] as Array<{ column: string; value: string }>,
    rpc: 0,
    rpcArgs: null as Record<string, unknown> | null,
  };

  const env: Record<string, string> = {
    PAXITY_WEBHOOK_SECRET: SECRET,
    SUPABASE_URL: "https://example.supabase.co",
    SUPABASE_SERVICE_ROLE_KEY: "fake-service-role-key",
  };

  const dependencies: WebhookDependencies = {
    getEnv(name) {
      return env[name];
    },

    createAdminClient() {
      calls.client++;

      return {
        from() {
          return {
            select() {
              type MockQuery = {
                eq(column: string, value: string): MockQuery;
                maybeSingle(): Promise<{
                  data: ReturnType<typeof fakeAttempt> | null;
                  error: null;
                }>;
              };

              const query: MockQuery = {
                eq(column: string, value: string) {
                  if (column === "provider_name") {
                    calls.providerFilters.push({ column, value });
                  } else {
                    calls.lookup.push({ column, value });
                  }

                  return query;
                },

                async maybeSingle() {
                  return {
                    data: options.attempt === undefined
                      ? fakeAttempt()
                      : options.attempt,
                    error: null,
                  };
                },
              };

              return query;
            },
          };
        },

        async rpc(_name, args) {
          calls.rpc++;
          calls.rpcArgs = args;

          return {
            data: options.rpcResult ?? { status: "PROCESSED" },
            error: null,
          };
        },
      };
    },
  };

  return { dependencies, calls };
}

async function signedRequest(
  event: Record<string, unknown>,
  secret = SECRET,
): Promise<Request> {
  const rawBody = JSON.stringify(event);
  const timestamp = String(Math.floor(Date.now() / 1000));
  const signature = await hmacSha256Hex(
    secret,
    `${timestamp}.${rawBody}`,
  );

  return new Request("https://localhost/paxity-webhook", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-paxity-signature": `t=${timestamp},v1=${signature}`,
    },
    body: rawBody,
  });
}

function successEvent(overrides: Record<string, unknown> = {}) {
  return {
    type: "checkout.session.succeeded",
    data: {
      session_id: "SESSION-TEST-123",
      metadata: {
        sebgo_attempt_id: UUID,
        sebgo_payment_token: "TOKEN-TEST-123",
      },
      amount: 1500,
      currency: "XOF",
      payments_tx_id: "PAXITY-TX-123",
      ...overrides,
    },
  };
}

Deno.test("OPTIONS retourne 204 sans créer de client Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    new Request("https://localhost/webhook", { method: "OPTIONS" }),
  );

  assertEquals(response.status, 204);
  assertEquals(calls.client, 0);
});

Deno.test("GET est refusé sans accès à Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    new Request("https://localhost/webhook", { method: "GET" }),
  );

  assertEquals(response.status, 405);
  assertEquals(calls.client, 0);
});

Deno.test("Une signature invalide ne crée aucun client Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    new Request("https://localhost/webhook", {
      method: "POST",
      headers: { "x-paxity-signature": "invalid" },
      body: JSON.stringify(successEvent()),
    }),
  );

  assertEquals(response.status, 401);
  assertEquals(calls.client, 0);
});

Deno.test("Un identifiant SebGo inconnu ne déclenche aucun fallback session", async () => {
  const { dependencies, calls } = fakeDependencies({ attempt: null });
  const handler = createWebhookHandler(dependencies);

  const event = successEvent({
    metadata: { sebgo_attempt_id: "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb" },
  });

  const response = await handler(await signedRequest(event));

  assertEquals(response.status, 500);
  assertEquals(calls.lookup.length, 1);
  assertEquals(calls.lookup[0].column, "id");
  assertEquals(calls.rpc, 0);
});

Deno.test("Un session_id différent est rejeté", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent({ session_id: "SESSION-OTHER" })),
  );

  assertEquals(response.status, 409);
  assertEquals(calls.rpc, 0);
});

Deno.test("Un jeton de paiement différent est rejeté", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(
      successEvent({
        metadata: {
          sebgo_attempt_id: UUID,
          sebgo_payment_token: "TOKEN-OTHER",
        },
      }),
    ),
  );

  assertEquals(response.status, 409);
  assertEquals(calls.rpc, 0);
});

Deno.test("Un succès sans identifiant fournisseur est rejeté", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent({ payments_tx_id: "" })),
  );

  assertEquals(response.status, 500);
  assertEquals(calls.rpc, 0);
});

Deno.test("Un événement valide appelle une seule fois le RPC atomique", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent()),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.client, 1);
  assertEquals(calls.rpc, 1);
  assert(calls.rpcArgs !== null);
  assertEquals(calls.rpcArgs.p_event_status, "SUCCEEDED");
  assertEquals(calls.rpcArgs.p_attempt_id, UUID);
  assertEquals(calls.rpcArgs.p_provider_transaction_id, "PAXITY-TX-123");
  assertEquals(calls.providerFilters, [
    { column: "provider_name", value: "PAXITY" },
  ]);
});

Deno.test("transaction_id permet le fallback sans session ni metadata", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent({
      session_id: undefined,
      metadata: {},
      payments_tx_id: undefined,
      transaction_id: "PAXITY-TX-123",
    })),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.lookup.length, 1);
  assertEquals(calls.lookup[0].column, "provider_transaction_id");
  assertEquals(calls.lookup[0].value, "PAXITY-TX-123");
  assertEquals(calls.rpc, 1);
  assertEquals(calls.rpcArgs?.p_provider_transaction_id, "PAXITY-TX-123");
});

Deno.test("session_id explicite inconnu interdit le fallback fournisseur", async () => {
  const { dependencies, calls } = fakeDependencies({ attempt: null });
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent({
      session_id: "SESSION-UNKNOWN",
      metadata: {},
      payments_tx_id: undefined,
      transaction_id: "PAXITY-TX-123",
    })),
  );

  assertEquals(response.status, 500);
  assertEquals(calls.lookup.length, 1);
  assertEquals(calls.lookup[0].column, "session_id");
  assertEquals(calls.rpc, 0);
});
Deno.test("Un événement inconnu ne déclenche aucune écriture SQL", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest({
      type: "checkout.session.unknown",
      data: { session_id: "SESSION-TEST-123" },
    }),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.client, 0);
  assertEquals(calls.rpc, 0);
});

Deno.test("Signature absente : aucun client Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    new Request("https://localhost/webhook", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify(successEvent()),
    }),
  );

  assertEquals(response.status, 401);
  assertEquals(calls.client, 0);
  assertEquals(calls.rpc, 0);
});

Deno.test("JSON invalide signé : aucun client Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const rawBody = '{"type":';
  const timestamp = String(Math.floor(Date.now() / 1000));
  const signature = await hmacSha256Hex(
    SECRET,
    `${timestamp}.${rawBody}`,
  );

  const response = await handler(
    new Request("https://localhost/webhook", {
      method: "POST",
      headers: {
        "content-type": "application/json",
        "x-paxity-signature": `t=${timestamp},v1=${signature}`,
      },
      body: rawBody,
    }),
  );

  assertEquals(response.status, 400);
  assertEquals(calls.client, 0);
  assertEquals(calls.rpc, 0);
});

Deno.test("Corps supérieur à 64 Ko : aucun client Supabase", async () => {
  const { dependencies, calls } = fakeDependencies();
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    new Request("https://localhost/webhook", {
      method: "POST",
      body: "x".repeat(64 * 1024 + 1),
    }),
  );

  assertEquals(response.status, 413);
  assertEquals(calls.client, 0);
  assertEquals(calls.rpc, 0);
});

// Un succès tardif avec conflit doit être reçu sans confirmation automatique.
Deno.test("Un conflit de tentatives exige un rapprochement manuel", async () => {
  const { dependencies, calls } = fakeDependencies({
    rpcResult: {
      received: true,
      status: "REQUIRES_RECONCILIATION",
      reconciliation_required: true,
      reason: "MULTIPLE_PAXITY_ATTEMPTS_POSSIBLE",
      automatic_confirmation: false,
    },
  });

  const handler = createWebhookHandler(dependencies);
  const response = await handler(
    await signedRequest(successEvent()),
  );

  const body = await response.json();

  assertEquals(response.status, 200);
  assertEquals(calls.rpc, 1);
  assertEquals(body.status, "REQUIRES_RECONCILIATION");
  assertEquals(body.received, true);
  assertEquals(body.automatic_confirmation, false);
});

Deno.test("Le webhook Paxity rejette une tentative FAKE", async () => {
  const { dependencies, calls } = fakeDependencies({
    attempt: fakeAttempt({ provider_name: "FAKE" }),
  });
  const handler = createWebhookHandler(dependencies);

  const response = await handler(
    await signedRequest(successEvent()),
  );

  const body = await response.json();

  assertEquals(response.status, 409);
  assertEquals(body.error, "PAYMENT_PROVIDER_MISMATCH");
  assertEquals(calls.rpc, 0);
  assertEquals(calls.providerFilters, [
    { column: "provider_name", value: "PAXITY" },
  ]);
});
