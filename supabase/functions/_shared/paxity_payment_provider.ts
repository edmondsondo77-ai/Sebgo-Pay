import {
  type PaymentProviderAdapter,
  type PaymentProviderCreateRequest,
  type PaymentProviderCreateResult,
  PaymentProviderError,
} from "./payment_provider.ts";

type JsonObject = Record<string, unknown>;

function isObject(value: unknown): value is JsonObject {
  return (
    typeof value === "object" &&
    value !== null &&
    !Array.isArray(value)
  );
}

function getString(value: unknown): string | null {
  return typeof value === "string" && value.trim() ? value.trim() : null;
}

function extractTransactionId(body: JsonObject): string | null {
  const keys = [
    "transaction_id",
    "transactionId",
    "payment_id",
    "paymentId",
    "id",
  ];

  for (const key of keys) {
    const value = getString(body[key]);
    if (value) return value;
  }

  if (isObject(body.data)) {
    for (const key of keys) {
      const value = getString(body.data[key]);
      if (value) return value;
    }
  }

  return null;
}

function extractCheckoutUrl(body: JsonObject): string | null {
  const data = isObject(body.data) ? body.data : body;
  const value = getString(data.redirect_url);

  if (!value) return null;

  try {
    const url = new URL(value);
    return url.protocol === "https:" ? url.toString() : null;
  } catch {
    return null;
  }
}

function extractExpiryDate(body: JsonObject): string | null {
  const data = isObject(body.data) ? body.data : body;
  const value = getString(data.expires_at);

  if (!value) return null;

  const timestamp = Date.parse(value);
  return Number.isFinite(timestamp) ? new Date(timestamp).toISOString() : null;
}

function extractProviderMessage(body: JsonObject | null): string | null {
  if (!body) return null;

  return (
    getString(body.message) ??
      getString(body.error_description) ??
      getString(body.error)
  );
}

export class PaxityPaymentProvider implements PaymentProviderAdapter {
  readonly name = "PAXITY" as const;

  private getConfiguration() {
    const apiKey = Deno.env.get("PAXITY_API_KEY");
    const organizationId = Deno.env.get("PAXITY_ORGANIZATION_ID") ??
      "efd0b546-678b-4b60-a292-3498c1b79e7c";

    const baseUrl = (
      Deno.env.get("PAXITY_API_BASE_URL") ??
        "https://api-v2.paxity.io"
    ).replace(/\/+$/, "");

    const environment = Deno.env.get("PAXITY_ENV") ?? "test";

    if (!apiKey?.trim() || !organizationId.trim()) {
      throw new Error("PAXITY_CONFIGURATION_MISSING");
    }

    let parsedUrl: URL;

    try {
      parsedUrl = new URL(baseUrl);
    } catch {
      throw new Error("PAXITY_BASE_URL_INVALID");
    }

    if (parsedUrl.protocol !== "https:") {
      throw new Error("PAXITY_BASE_URL_MUST_USE_HTTPS");
    }

    // La clé API ne doit être envoyée qu'à l'hôte officiel Paxity.
    // Aucun port personnalisé, identifiant, chemin ou paramètre n'est accepté.
    if (parsedUrl.hostname.toLowerCase() !== "api-v2.paxity.io") {
      throw new Error("PAXITY_BASE_URL_HOST_NOT_ALLOWED");
    }

    if (
      (parsedUrl.port !== "" && parsedUrl.port !== "443") ||
      parsedUrl.username !== "" ||
      parsedUrl.password !== "" ||
      (parsedUrl.pathname !== "" && parsedUrl.pathname !== "/") ||
      parsedUrl.search !== "" ||
      parsedUrl.hash !== ""
    ) {
      throw new Error("PAXITY_BASE_URL_COMPONENT_NOT_ALLOWED");
    }

    return {
      apiKey,
      organizationId,
      baseUrl,
      environment,
    };
  }

  validateConfiguration(): void {
    this.getConfiguration();
  }

  async createPayment(
    request: PaymentProviderCreateRequest,
  ): Promise<PaymentProviderCreateResult> {
    const config = this.getConfiguration();

    const payload = {
      currency: request.currency,
      method: request.providerMethod,
      country: request.countryCode,
      customer: {
        phone: request.customerPhone,
      },
      description: request.description,
      metadata: request.metadata,
      amount_minor: request.amount,
    };

    let response: Response;

    try {
      response = await fetch(
        `${config.baseUrl}/v2/external/transactions`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
            "organizationId": config.organizationId,
            "X-Paxity-Env": config.environment,
            "X-Api-Key": config.apiKey,
            "Idempotency-Key": request.idempotencyKey,
          },
          body: JSON.stringify(payload),
          signal: AbortSignal.timeout(20000),
        },
      );
    } catch {
      throw new PaymentProviderError({
        message: "PAXITY_REQUEST_OUTCOME_UNKNOWN",
        outcome: "UNKNOWN",
      });
    }

    let responseText: string;

    try {
      responseText = await response.text();
    } catch {
      throw new PaymentProviderError({
        message: "PAXITY_RESPONSE_READ_UNKNOWN",
        outcome: "UNKNOWN",
        httpStatus: response.status,
      });
    }

    let body: JsonObject | null = null;

    try {
      const parsed: unknown = responseText ? JSON.parse(responseText) : null;

      if (isObject(parsed)) body = parsed;
    } catch {
      // Une réponse illisible ne permet pas de conclure à un refus.
    }

    if (response.status < 200 || response.status >= 300) {
      const rejected = response.status >= 400 && response.status < 500;

      throw new PaymentProviderError({
        message: rejected
          ? "PAXITY_REQUEST_REJECTED"
          : "PAXITY_REQUEST_OUTCOME_UNKNOWN",
        outcome: rejected ? "REJECTED" : "UNKNOWN",
        httpStatus: response.status,
        providerMessage: extractProviderMessage(body),
      });
    }

    if (!body) {
      throw new PaymentProviderError({
        message: "PAXITY_RESPONSE_INVALID",
        outcome: "UNKNOWN",
        httpStatus: response.status,
      });
    }

    return {
      status: "PENDING",
      providerTransactionId: extractTransactionId(body),
      reference: request.metadata.reference ??
        `SEBGO-${request.attemptId}`,
      redirectUrl: extractCheckoutUrl(body),
      expiresAt: extractExpiryDate(body),
    };
  }
}
