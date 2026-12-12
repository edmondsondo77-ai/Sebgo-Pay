export type ConfirmationDependencies = {
  getEnv(name: string): string | undefined;
  confirm(
    attemptId: string,
    providerTransactionId: string,
  ): Promise<{ data: unknown; error: unknown }>;
};

const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

function constantTimeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let difference = 0;
  for (let i = 0; i < a.length; i++) {
    difference |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return difference === 0;
}

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

export function createFakePaymentConfirmationHandler(
  dependencies: ConfirmationDependencies,
) {
  return async (request: Request): Promise<Response> => {
    const environment = (
      dependencies.getEnv("APP_ENV") ?? ""
    ).trim().toLowerCase();

    const deploymentId = (
      dependencies.getEnv("DENO_DEPLOYMENT_ID") ?? ""
    ).trim();

    const secret = (
      dependencies.getEnv("FAKE_PAYMENT_CONFIRMATION_SECRET") ?? ""
    ).trim();

    if (environment !== "local" && environment !== "development") {
      return json({ error: "FAKE_CONFIRMATION_DISABLED" }, 403);
    }

    if (deploymentId.length > 0) {
      return json({ error: "DEPLOYED_ENVIRONMENT_FORBIDDEN" }, 403);
    }

    if (!secret) {
      return json({ error: "FAKE_CONFIRMATION_SECRET_NOT_CONFIGURED" }, 503);
    }

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204 });
    }

    if (request.method !== "POST") {
      return json({ error: "METHOD_NOT_ALLOWED" }, 405);
    }

    const suppliedSecret = request.headers.get("x-fake-confirmation-secret") ??
      "";

    if (!constantTimeEqual(secret, suppliedSecret)) {
      return json({ error: "INVALID_CONFIRMATION_SECRET" }, 401);
    }

    let body: unknown;
    try {
      body = await request.json();
    } catch {
      return json({ error: "INVALID_JSON" }, 400);
    }

    if (
      typeof body !== "object" ||
      body === null ||
      !("attempt_id" in body) ||
      !("provider_transaction_id" in body)
    ) {
      return json({ error: "INVALID_PARAMETERS" }, 400);
    }

    const values = body as Record<string, unknown>;
    const attemptId = values.attempt_id;
    const transactionId = values.provider_transaction_id;

    if (
      typeof attemptId !== "string" ||
      !UUID_PATTERN.test(attemptId) ||
      typeof transactionId !== "string" ||
      transactionId !== `FAKE-${attemptId}`
    ) {
      return json({ error: "INVALID_FAKE_TRANSACTION" }, 400);
    }

    try {
      const { data, error } = await dependencies.confirm(
        attemptId,
        transactionId,
      );

      if (error) {
        return json({ error: "CONFIRMATION_DATABASE_ERROR" }, 500);
      }

      const result =
        typeof data === "object" && data !== null && "result" in data
          ? (data as Record<string, unknown>).result
          : null;

      if (result === "CONFIRMED" || result === "ALREADY_CONFIRMED") {
        return json({ result, details: data });
      }

      if (result === "ATTEMPT_NOT_FOUND" || result === "ESCROW_NOT_FOUND") {
        return json({ result }, 404);
      }

      return json({ result: result ?? "UNKNOWN_CONFIRMATION_RESULT" }, 409);
    } catch {
      return json({ error: "CONFIRMATION_INTERNAL_ERROR" }, 500);
    }
  };
}
