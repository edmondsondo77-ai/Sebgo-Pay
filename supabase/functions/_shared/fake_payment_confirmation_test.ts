import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  createFakePaymentConfirmationHandler,
} from "./fake_payment_confirmation.ts";

const ATTEMPT_ID = "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa";
const TRANSACTION_ID = `FAKE-${ATTEMPT_ID}`;
const SECRET = "local-test-secret";

function dependencies(options: {
  environment?: string;
  deploymentId?: string;
  secret?: string;
  result?: unknown;
} = {}) {
  const calls = { count: 0 };

  const handler = createFakePaymentConfirmationHandler({
    getEnv(name) {
      if (name === "APP_ENV") return options.environment ?? "local";
      if (name === "DENO_DEPLOYMENT_ID") return options.deploymentId ?? "";
      if (name === "FAKE_PAYMENT_CONFIRMATION_SECRET") {
        return options.secret ?? SECRET;
      }
      return undefined;
    },

    async confirm() {
      calls.count++;
      return {
        data: options.result ?? { result: "CONFIRMED" },
        error: null,
      };
    },
  });

  return { handler, calls };
}

function request(body: unknown, secret = SECRET): Request {
  return new Request("http://localhost/fake-payment-confirmation", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-fake-confirmation-secret": secret,
    },
    body: JSON.stringify(body),
  });
}

Deno.test("Refuse un environnement non local", async () => {
  const { handler, calls } = dependencies({ environment: "production" });
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: TRANSACTION_ID,
  }));
  assertEquals(response.status, 403);
  assertEquals(calls.count, 0);
});

Deno.test("Refuse un déploiement Deno", async () => {
  const { handler, calls } = dependencies({
    deploymentId: "deployed-function",
  });
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: TRANSACTION_ID,
  }));
  assertEquals(response.status, 403);
  assertEquals(calls.count, 0);
});

Deno.test("Refuse un secret incorrect", async () => {
  const { handler, calls } = dependencies();
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: TRANSACTION_ID,
  }, "wrong-secret"));
  assertEquals(response.status, 401);
  assertEquals(calls.count, 0);
});

Deno.test("Refuse une transaction incorrecte", async () => {
  const { handler, calls } = dependencies();
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: "PAXITY-TRANSACTION",
  }));
  assertEquals(response.status, 400);
  assertEquals(calls.count, 0);
});

Deno.test("Confirme une demande FAKE valide", async () => {
  const { handler, calls } = dependencies();
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: TRANSACTION_ID,
  }));
  assertEquals(response.status, 200);
  assertEquals(calls.count, 1);
  assertEquals((await response.json()).result, "CONFIRMED");
});

Deno.test("Une confirmation répétée reste idempotente", async () => {
  const { handler } = dependencies({
    result: { result: "ALREADY_CONFIRMED" },
  });
  const response = await handler(request({
    attempt_id: ATTEMPT_ID,
    provider_transaction_id: TRANSACTION_ID,
  }));
  assertEquals(response.status, 200);
  assertEquals((await response.json()).result, "ALREADY_CONFIRMED");
});
