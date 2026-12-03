 import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const PUBLIC_ORIGIN = "https://sebgo-pay-web.pages.dev";

const corsHeaders = {
  "Access-Control-Allow-Origin": PUBLIC_ORIGIN,
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Content-Type": "application/json",
};

const PAXITY_BASE_URL = (
  Deno.env.get("PAXITY_API_BASE_URL") ?? "https://api-v2.paxity.io"
).replace(/\/+$/, "");

const PAXITY_ORGANIZATION_ID =
  Deno.env.get("PAXITY_ORGANIZATION_ID") ??
  "efd0b546-678b-4b60-a292-3498c1b79e7c";

const PAXITY_ENV = Deno.env.get("PAXITY_ENV") ?? "test";

const dialCodes: Record<string, string> = {
  BF: "+226",
  CI: "+225",
  SN: "+221",
  ML: "+223",
  BJ: "+229",
  TG: "+228",
  NE: "+227",
  GW: "+245",
  GH: "+233",
  NG: "+234",
  GM: "+220",
  GN: "+224",
  LR: "+231",
  SL: "+232",
  CV: "+238",
  MR: "+222",
};

type JsonObject = Record<string, unknown>;

type PaymentAttempt = {
  id: string;
  status: string;
  idempotency_key: string;
  provider_transaction_id?: string | null;
};

type PaymentMethodConfig = {
  country: string;
  providerMethod: string;
  provider: "PAXITY" | "SEBGO";
};

/**
 * Seule la correspondance confirmée par l'exemple API fourni est activée
 * par défaut. Les autres codes doivent être ajoutés dans le secret
 * PAXITY_METHOD_MAP après confirmation dans le catalogue/compte Paxity.
 *
 * Exemple de secret :
 * {
 *   "WAVE_SN": "WAVE",
 *   "ORANGE_BF": "<code officiel confirmé>",
 *   "MTN_CI": "<code officiel confirmé>"
 * }
 */
const DEFAULT_PAYMENT_METHODS: Record<string, PaymentMethodConfig> = {
  WAVE_SN: {
    country: "SN",
    providerMethod: "WAVE",
    provider: "PAXITY",
  },
  SOLDE_SEBGO: {
    country: "*",
    providerMethod: "INTERNAL_WALLET",
    provider: "SEBGO",
  },
};

function loadPaymentMethods(): Record<string, PaymentMethodConfig> {
  const raw = Deno.env.get("PAXITY_METHOD_MAP");
  if (!raw) return DEFAULT_PAYMENT_METHODS;

  let parsed: unknown;
  try {
    parsed = JSON.parse(raw);
  } catch {
    throw new Error("PAXITY_METHOD_MAP must contain valid JSON.");
  }

  if (!isObject(parsed)) {
    throw new Error("PAXITY_METHOD_MAP must be a JSON object.");
  }

  const result: Record<string, PaymentMethodConfig> = {
    ...DEFAULT_PAYMENT_METHODS,
  };

  for (const [key, value] of Object.entries(parsed)) {
    // Le format court { "WAVE_SN": "WAVE" } est accepté.
    if (typeof value === "string" && value.trim()) {
      const country = key.split("_").pop()?.toUpperCase() ?? "";
      if (!Object.prototype.hasOwnProperty.call(dialCodes, country)) {
        throw new Error(`Unsupported country in PAXITY_METHOD_MAP: ${key}`);
      }
      result[key] = {
        country,
        providerMethod: value.trim(),
        provider: "PAXITY",
      };
      continue;
    }

    // Le format détaillé permet aussi d'ajouter un circuit interne explicite.
    if (isObject(value)) {
      const provider = value.provider;
      const country = value.country;
      const providerMethod = value.providerMethod;

      if (
        (provider !== "PAXITY" && provider !== "SEBGO") ||
        typeof country !== "string" ||
        typeof providerMethod !== "string" ||
        !providerMethod.trim() ||
        (country !== "*" &&
          !Object.prototype.hasOwnProperty.call(dialCodes, country))
      ) {
        throw new Error(`Invalid payment method configuration: ${key}`);
      }

      result[key] = {
        provider: provider as "PAXITY" | "SEBGO",
        country,
        providerMethod: providerMethod.trim(),
      };
      continue;
    }

    throw new Error(`Invalid payment method configuration: ${key}`);
  }

  return result;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}

function isObject(value: unknown): value is JsonObject {
  return (
    typeof value === "object" &&
    value !== null &&
    !Array.isArray(value)
  );
}

function isValidPaymentToken(value: string): boolean {
  const uuidPattern =
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
  const hexTokenPattern = /^[0-9a-f]{32}$/i;
  return uuidPattern.test(value) || hexTokenPattern.test(value);
}

function normalizePhone(
  raw: unknown,
  countryCode: unknown,
): string | null {
  if (typeof raw !== "string" || typeof countryCode !== "string") {
    return null;
  }

  const source = raw.trim();
  if (!source) return null;

  const digits = source.replace(/\D/g, "");
  if (!digits) return null;

  let phone: string;

  if (source.startsWith("+")) {
    phone = `+${digits}`;
  } else if (source.startsWith("00")) {
    phone = `+${digits.slice(2)}`;
  } else {
    const dial = dialCodes[countryCode.trim().toUpperCase()];
    if (!dial) return null;

    const dialDigits = dial.slice(1);
    phone = digits.startsWith(dialDigits)
      ? `+${digits}`
      : `${dial}${digits}`;
  }

  return /^\+[1-9]\d{7,14}$/.test(phone) ? phone : null;
}

function errorLog(message: string, code?: string | null) {
  console.error(message, code ? `code=${code}` : "");
}

function getString(value: unknown): string | null {
  return typeof value === "string" && value.trim()
    ? value.trim()
    : null;
}

/**
 * Les noms de champs ci-dessous sont tolérés pour récupérer l'identifiant
 * de transaction, car le schéma exact de réponse Paxity n'a pas encore été
 * confirmé par une réponse réelle du endpoint. La référence SebGo envoyée
 * dans metadata reste le moyen de rapprochement complémentaire.
 */
function extractProviderTransactionId(
  body: JsonObject,
): string | null {
  const directKeys = [
    "transaction_id",
    "transactionId",
    "payment_id",
    "paymentId",
    "id",
  ];

  for (const key of directKeys) {
    const value = getString(body[key]);
    if (value) return value;
  }

  const data = body.data;
  if (isObject(data)) {
    for (const key of directKeys) {
      const value = getString(data[key]);
      if (value) return value;
    }
  }

  return null;
}

 function extractCheckoutUrl(body: JsonObject): string | null                                         {  const data = isObject(body.data) ? body.data : body;

  const value = getString(data.redirect_url);

  if (!value) return null;

  try {
    const url = new URL(value);

    if (url.protocol !== "https:") return null;

    return url.toString();
  } catch {
    return null;
  }
}

  function extractExpiryDate(body: JsonObject): string | null                                          { const data = isObject(body.data) ? body.data : body;

  const value = getString(data.expires_at);

  if (!value) return null;

  const timestamp = Date.parse(value);

  if (!Number.isFinite(timestamp)) return null;

  return new Date(timestamp).toISOString();
}

function extractProviderMessage(body: JsonObject | null): string | null {
  if (!body) return null;
  return (
    getString(body.message) ??
    getString(body.error_description) ??
    getString(body.error)
  );
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return json({ error: "METHOD_NOT_ALLOWED" }, 405);
  }

  const origin = req.headers.get("origin");
  if (origin && origin !== PUBLIC_ORIGIN) {
    return json({ error: "ORIGIN_NOT_ALLOWED" }, 403);
  }

  try {
    let body: JsonObject;

    try {
      const parsed: unknown = await req.json();
      if (!isObject(parsed)) {
        return json({ error: "INVALID_REQUEST_BODY" }, 400);
      }
      body = parsed;
    } catch {
      return json({ error: "INVALID_JSON" }, 400);
    }

    if (
      typeof body.token !== "string" ||
      !isValidPaymentToken(body.token.trim())
    ) {
      return json({ error: "INVALID_PAYMENT_TOKEN" }, 400);
    }

    const token = body.token.trim();
    const countryCode =
      typeof body.country_code === "string"
        ? body.country_code.trim().toUpperCase()
        : "";

    if (!Object.prototype.hasOwnProperty.call(dialCodes, countryCode)) {
      return json({ error: "UNSUPPORTED_COUNTRY" }, 400);
    }

    const buyerPhone = normalizePhone(body.buyer_phone, countryCode);
    if (!buyerPhone) {
      return json({ error: "INVALID_BUYER_PHONE" }, 400);
    }

    const paymentMethod =
      typeof body.payment_method === "string"
        ? body.payment_method.trim().toUpperCase()
        : "";

    if (!paymentMethod) {
      return json({ error: "PAYMENT_METHOD_REQUIRED" }, 400);
    }

    let paymentMethods: Record<string, PaymentMethodConfig>;
    try {
      paymentMethods = loadPaymentMethods();
    } catch (error) {
      errorLog(
        "Payment method configuration is invalid:",
        error instanceof Error ? error.message : "UNKNOWN",
      );
      return json({ error: "PAYMENT_METHOD_CONFIGURATION_ERROR" }, 500);
    }

    const methodConfig = paymentMethods[paymentMethod];
    if (!methodConfig) {
      return json({
        error: "PAYMENT_METHOD_NOT_CONFIGURED",
        payment_method: paymentMethod,
        message:
          "Cette méthode est conservée dans l'interface, mais son code fournisseur doit être configuré avant son activation.",
      }, 422);
    }

    if (
      methodConfig.country !== "*" &&
      methodConfig.country !== countryCode
    ) {
      return json({ error: "PAYMENT_METHOD_COUNTRY_MISMATCH" }, 400);
    }

    if (methodConfig.provider === "SEBGO") {
      // Le solde interne ne doit jamais être envoyé à Paxity.
      // Il nécessite le service de débit/crédit atomique du portefeuille SebGo.
      return json({
        error: "INTERNAL_WALLET_ROUTE_REQUIRED",
        payment_method: paymentMethod,
        message:
          "Le paiement par solde SebGo doit être traité par le circuit interne du portefeuille.",
      }, 409);
    }

    const apiKey = Deno.env.get("PAXITY_API_KEY");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (
      !apiKey ||
      !supabaseUrl ||
      !serviceRoleKey ||
      !PAXITY_ORGANIZATION_ID
    ) {
      errorLog("Required server configuration is missing.");
      return json({ error: "SERVER_CONFIGURATION_ERROR" }, 500);
    }

    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    // 1. Vérifier l'existence de la facture.
    const { data: escrow, error: escrowError } = await admin
      .from("escrow")
      .select("id, payment_token, amount, currency, status, merchant_id")
      .eq("payment_token", token)
      .maybeSingle();

    if (escrowError) {
      errorLog("Escrow lookup failed:", escrowError.code);
      return json({ error: "PAYMENT_LOOKUP_FAILED" }, 500);
    }

    if (!escrow) {
      return json({ error: "PAYMENT_NOT_FOUND" }, 404);
    }

    // 2. Réserver atomiquement une tentative.
    // La fonction SQL verrouille la facture et fournit le montant/devise
    // faisant foi. La même clé est réutilisée pour l'appel fournisseur.
    const { data: reservationData, error: reservationError } =
      await admin.rpc("reserve_paxity_payment_attempt", {
        p_payment_token: token,
        p_idempotency_key: crypto.randomUUID(),
      });

    if (reservationError) {
      errorLog("Payment attempt reservation failed:", reservationError.code);
      return json({ error: "PAYMENT_ATTEMPT_RESERVATION_FAILED" }, 500);
    }

    if (!isObject(reservationData)) {
      errorLog("Reservation RPC returned an invalid response.");
      return json({ error: "INVALID_RESERVATION_RESPONSE" }, 500);
    }

    const reservationResult = reservationData.result;

    switch (reservationResult) {
      case "INVALID_PARAMETERS":
        return json({ error: "INVALID_PAYMENT_PARAMETERS" }, 400);
      case "PAYMENT_NOT_FOUND":
        return json({ error: "PAYMENT_NOT_FOUND" }, 404);
      case "ALREADY_PAID":
        return json({ error: "ALREADY_PAID" }, 409);
      case "PAYMENT_NOT_AVAILABLE":
        return json({ error: "PAYMENT_NOT_AVAILABLE" }, 409);

      // PostgreSQL valide ces données avant de créer une tentative CREATING.
      case "INVALID_INVOICE_AMOUNT":
        return json({ error: "INVALID_INVOICE_AMOUNT" }, 409);

      case "UNSUPPORTED_INVOICE_CURRENCY":
        return json({ error: "UNSUPPORTED_INVOICE_CURRENCY" }, 409);

      case "CREATION_IN_PROGRESS":
        return json({
          error: "PAYMENT_CREATION_IN_PROGRESS",
          message:
            "Une création de transaction est déjà en cours. Réessayez après vérification de son état.",
        }, 409);
      case "ATTEMPT_INCONSISTENT":
      case "EXPIRY_UNKNOWN":
        return json({
          error: "PAYMENT_ATTEMPT_REQUIRES_RECONCILIATION",
          message:
            "Une tentative précédente doit être rapprochée avant toute nouvelle demande, afin d'éviter un double débit.",
        }, 409);
      case "PAYMENT_ATTEMPT_CONFLICT":
        return json({ error: "PAYMENT_ATTEMPT_CONFLICT" }, 409);

      case "EXISTING_PENDING": {
        const existingValue = reservationData.attempt;
        if (!isObject(existingValue)) {
          errorLog("Existing reservation has no valid attempt object.");
          return json({ error: "INVALID_RESERVATION_RESPONSE" }, 500);
        }

        const existingAttempt = existingValue as unknown as PaymentAttempt;
        return json({
          status: "PENDING",
          reference: `SEBGO-${existingAttempt.id}`,
          provider_transaction_id:
            getString(existingAttempt.provider_transaction_id),
          message:
            "Une transaction est déjà en attente. Aucune nouvelle demande n'a été envoyée à Paxity.",
        }, 200);
      }

      case "CREATED":
        break;

      default:
        errorLog(
          "Reservation RPC returned an unknown result:",
          typeof reservationResult === "string"
            ? reservationResult
            : "UNKNOWN",
        );
        return json({ error: "UNKNOWN_RESERVATION_RESULT" }, 500);
    }

    const attemptValue = reservationData.attempt;
    if (!isObject(attemptValue)) {
      errorLog("New reservation has no valid attempt object.");
      return json({ error: "INVALID_RESERVATION_RESPONSE" }, 500);
    }

    const attempt = attemptValue as unknown as PaymentAttempt;
    if (
      typeof attempt.id !== "string" ||
      !attempt.id.trim() ||
      typeof attempt.idempotency_key !== "string" ||
      !attempt.idempotency_key.trim() ||
      attempt.status !== "CREATING"
    ) {
      errorLog("New reservation attempt is missing required fields.");
      return json({ error: "INVALID_RESERVATION_RESPONSE" }, 500);
    }

    const amount = Number(reservationData.amount);
    const currency = String(reservationData.currency ?? "").toUpperCase();

    if (!Number.isSafeInteger(amount) || amount <= 0) {
      errorLog("Atomic reservation returned an invalid invoice amount.");
      return json({ error: "INVALID_INVOICE_AMOUNT" }, 409);
    }

    if (!["XOF", "XAF"].includes(currency)) {
      errorLog("Atomic reservation returned an unsupported currency.");
      return json({ error: "UNSUPPORTED_INVOICE_CURRENCY" }, 409);
    }

    const reference = `SEBGO-${attempt.id}`;
    const payload = {
      currency,
      method: methodConfig.providerMethod,
      country: countryCode,
      customer: {
        phone: buyerPhone,
      },
      description: `Paiement facture SebGo Pay ${reference}`,
      metadata: {
        reference,
        sebgo_attempt_id: attempt.id,
        sebgo_escrow_id: escrow.id,
        sebgo_payment_token: token,
        payment_method: paymentMethod,
      },
      amount_minor: amount,
    };

    // 3. Créer la transaction par l'API directe Paxity.
    let providerResponse: Response;

    try {
      providerResponse = await fetch(
        `${PAXITY_BASE_URL}/v2/external/transactions`,
        {
          method: "POST",
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
            "organizationId": PAXITY_ORGANIZATION_ID,
            "X-Paxity-Env": PAXITY_ENV,
            "X-Api-Key": apiKey,
            "Idempotency-Key": attempt.idempotency_key,
          },
          body: JSON.stringify(payload),
          signal: AbortSignal.timeout(20000),
        },
      );
    } catch {
      // Le fournisseur peut avoir reçu la demande malgré un timeout.
      // Garder CREATING empêche une nouvelle soumission aveugle.
      errorLog("Paxity direct transaction request failed.");
      return json({
        error: "PAXITY_UNREACHABLE",
        reference,
        message:
          "Le résultat de la demande est incertain. Ne relancez pas un nouveau paiement avant rapprochement.",
      }, 502);
    }

    const providerText = await providerResponse.text();
    let providerBody: JsonObject | null = null;

    try {
      const parsed: unknown = providerText ? JSON.parse(providerText) : null;
      if (isObject(parsed)) providerBody = parsed;
    } catch {
      // Ne jamais transmettre au navigateur la réponse brute du fournisseur.
    }

    if (
      providerResponse.status < 200 ||
      providerResponse.status >= 300 ||
      !providerBody
    ) {
      // Un refus 4xx explicite est considéré comme définitif.
      // Un 5xx ou une réponse 2xx illisible reste ambigu : CREATING est conservé.
      if (
        providerResponse.status >= 400 &&
        providerResponse.status < 500
      ) {
        const { error: failedUpdateError } = await admin
          .from("paxity_payment_attempts")
          .update({
            status: "FAILED",
            updated_at: new Date().toISOString(),
          })
          .eq("id", attempt.id)
          .eq("status", "CREATING");

        if (failedUpdateError) {
          errorLog(
            "Could not record rejected attempt:",
            failedUpdateError.code,
          );
        }
      }

      errorLog(
        "Paxity direct transaction was not confirmed. HTTP status:",
        String(providerResponse.status),
      );

      return json({
        error: "PAXITY_TRANSACTION_CREATION_FAILED",
        reference,
        provider_message: extractProviderMessage(providerBody),
      }, 502);
    }

     const providerTransactionId =
  extractProviderTransactionId(providerBody);

const checkoutUrl =
  extractCheckoutUrl(providerBody);

const expiresAt =
  extractExpiryDate(providerBody);

const { data: pendingAttempt, error: pendingError } =
  await admin.from("paxity_payment_attempts").update({
    provider_transaction_id: providerTransactionId,
    checkout_url: checkoutUrl,
    expires_at: expiresAt,
    status: "PENDING",
    updated_at: new Date().toISOString()
  })
  .eq("id", attempt.id)
  .eq("status", "CREATING")
  .select("id")
  .maybeSingle();

    if (pendingError) {
      errorLog("Could not save Paxity transaction:", pendingError.code);
      return json({
        error: "PAXITY_TRANSACTION_SAVE_FAILED",
        reference,
      }, 500);
    }

    if (!pendingAttempt) {
      return json({
        error: "PAYMENT_ATTEMPT_STATE_CHANGED",
        reference,
      }, 409);
    }

    // 5. Mettre à jour les informations de la facture.
    // Le statut reste PENDING : seule la notification fournisseur validée
    // par le webhook pourra marquer la facture COMPLETED.
    const { data: updatedEscrow, error: escrowUpdateError } = await admin
      .from("escrow")
      .update({
        buyer_phone: buyerPhone,
        buyer_country: countryCode,
        payment_method: paymentMethod,
        channel: "PAXITY",
        status: "PENDING",
        updated_at: new Date().toISOString(),
      })
      .eq("id", escrow.id)
      .in("status", ["PENDING", "FAILED", "EXPIRED"])
      .select("id")
      .maybeSingle();

    if (escrowUpdateError) {
      errorLog("Escrow metadata update failed:", escrowUpdateError.code);
      return json({
        error: "PAYMENT_METADATA_SAVE_FAILED",
        reference,
        status: "PENDING",
      }, 500);
    }

    if (!updatedEscrow) {
      // La tentative fournisseur est conservée PENDING pour permettre
      // au webhook de la rapprocher, mais aucun succès n'est annoncé.
      return json({
        error: "PAYMENT_STATE_CHANGED",
        reference,
        status: "PENDING",
      }, 409);
    }


return json({
  status: "PENDING",
  reference,
  provider_transaction_id: providerTransactionId,
  redirect_url: checkoutUrl,
  expires_at: expiresAt,
  payment_method: paymentMethod,
  country: countryCode,
  message: "Transaction transmise à Paxity. En attente de confirmation du paiement."
}, 200);

  } catch (error) {
    console.error("Unexpected initiate-escrow-payment error:", error);
    return json({ error: "INTERNAL_SERVER_ERROR" }, 500);
  }
});