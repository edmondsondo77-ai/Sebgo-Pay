import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { createPaymentProvider } from "../_shared/payment_provider_factory.ts";
import {
  type PaymentProviderCreateResult,
  PaymentProviderError,
  type PaymentProviderName,
} from "../_shared/payment_provider.ts";

const PUBLIC_ORIGIN = "https://sebgo-pay-web.pages.dev";

const corsHeaders = {
  "Access-Control-Allow-Origin": PUBLIC_ORIGIN,
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Content-Type": "application/json",
};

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
  provider_name?: PaymentProviderName;
  provider_transaction_id?: string | null;
  checkout_url?: string | null;
  expires_at?: string | null;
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
    phone = digits.startsWith(dialDigits) ? `+${digits}` : `${dial}${digits}`;
  }

  return /^\+[1-9]\d{7,14}$/.test(phone) ? phone : null;
}

function errorLog(message: string, code?: string | null) {
  console.error(message, code ? `code=${code}` : "");
}

function getString(value: unknown): string | null {
  return typeof value === "string" && value.trim() ? value.trim() : null;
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

function extractCheckoutUrl(body: JsonObject): string | null {
  const data = isObject(body.data) ? body.data : body;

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

function extractExpiryDate(body: JsonObject): string | null {
  const data = isObject(body.data) ? body.data : body;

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
    const countryCode = typeof body.country_code === "string"
      ? body.country_code.trim().toUpperCase()
      : "";

    if (!Object.prototype.hasOwnProperty.call(dialCodes, countryCode)) {
      return json({ error: "UNSUPPORTED_COUNTRY" }, 400);
    }

    const buyerPhone = normalizePhone(body.buyer_phone, countryCode);
    if (!buyerPhone) {
      return json({ error: "INVALID_BUYER_PHONE" }, 400);
    }

    const paymentMethod = typeof body.payment_method === "string"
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

    // Valider le fournisseur sélectionné AVANT la réservation SQL.
    const provider = createPaymentProvider();

    try {
      provider.validateConfiguration();
    } catch (error) {
      errorLog(
        "Payment provider configuration is invalid:",
        error instanceof Error ? error.message : "UNKNOWN",
      );
      return json({ error: "SERVER_CONFIGURATION_ERROR" }, 500);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !serviceRoleKey) {
      errorLog("Supabase server configuration is missing.");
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
      .select(
        "id, payment_token, amount, currency, status, merchant_id, customer_id",
      )
      .eq("payment_token", token)
      .maybeSingle();

    if (escrowError) {
      errorLog("Escrow lookup failed:", escrowError.code);
      return json({ error: "PAYMENT_LOOKUP_FAILED" }, 500);
    }

    if (!escrow) {
      return json({ error: "PAYMENT_NOT_FOUND" }, 404);
    }

    // QR_INVOICE_OWNER_CHECK
    // Les anciennes factures publiques restent accessibles sans session.
    // Les factures QR sont exclusivement payables par leur client propriétaire.
    if (escrow.customer_id !== null) {
      if (
        typeof escrow.customer_id !== "string" ||
        !escrow.customer_id.trim()
      ) {
        errorLog("QR invoice has an invalid customer identity.");
        return json({ error: "INVALID_INVOICE_OWNER" }, 500);
      }

      const authorization = req.headers.get("authorization");
      const bearerMatch = authorization?.match(/^Bearer\s+(.+)$/i);

      if (!bearerMatch || !bearerMatch[1].trim()) {
        return json({ error: "AUTH_REQUIRED" }, 401);
      }

      const accessToken = bearerMatch[1].trim();
      const anonKey = Deno.env.get("SUPABASE_ANON_KEY");

      if (!anonKey) {
        errorLog("Supabase anonymous key is missing.");
        return json({ error: "SERVER_CONFIGURATION_ERROR" }, 500);
      }

      const authClient = createClient(supabaseUrl, anonKey, {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      });

      const {
        data: { user },
        error: authError,
      } = await authClient.auth.getUser(accessToken);

      if (authError || !user) {
        return json({ error: "INVALID_SESSION" }, 401);
      }

      if (user.id.toLowerCase() !== escrow.customer_id.toLowerCase()) {
        return json({ error: "QR_INVOICE_OWNER_MISMATCH" }, 403);
      }
    }

    // 2. Réserver atomiquement une tentative.
    // La fonction SQL verrouille la facture et fournit le montant/devise
    // faisant foi. La même clé est réutilisée pour l'appel fournisseur.
    const { data: reservationData, error: reservationError } = await admin.rpc(
      "reserve_paxity_payment_attempt",
      {
        p_payment_token: token,
        p_idempotency_key: crypto.randomUUID(),
        p_provider_name: provider.name,
      },
    );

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
      case "PAYMENT_REQUIRES_RECONCILIATION":
        return json({
          error: "PAYMENT_REQUIRES_RECONCILIATION",
          status: "REQUIRES_RECONCILIATION",
          message:
            "Cette facture nécessite un rapprochement manuel. Aucune nouvelle demande ne sera envoyée à Paxity.",
        }, 409);

      case "MERCHANT_NOT_AVAILABLE":
        return json({
          error: "MERCHANT_NOT_AVAILABLE",
          message: "Ce marchand n'est plus autorisé à recevoir des paiements.",
        }, 409);

      case "PROVIDER_CONFLICT":
        return json({
          error: "PAYMENT_PROVIDER_CONFLICT",
          message:
            "Une tentative existe déjà avec un autre fournisseur. Aucun nouveau paiement ne sera lancé.",
        }, 409);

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

        if (existingAttempt.provider_name !== provider.name) {
          errorLog("Existing payment attempt provider mismatch.");
          return json({
            error: "PAYMENT_PROVIDER_MISMATCH",
            status: "REQUIRES_RECONCILIATION",
          }, 409);
        }

        return json({
          status: "PENDING",
          reference: `SEBGO-${existingAttempt.id}`,
          provider_transaction_id: getString(
            existingAttempt.provider_transaction_id,
          ),
          redirect_url: getString(existingAttempt.checkout_url),
          expires_at: getString(existingAttempt.expires_at),
          message:
            "Une transaction est déjà en attente. Aucune nouvelle demande n'a été envoyée à Paxity.",
        }, 200);
      }

      case "CREATED":
        break;

      default:
        errorLog(
          "Reservation RPC returned an unknown result:",
          typeof reservationResult === "string" ? reservationResult : "UNKNOWN",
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

    // 3. Créer la transaction à travers le contrat fournisseur.
    // La clé d'idempotence provient de la réservation SQL.
    let providerResult: PaymentProviderCreateResult;

    try {
      providerResult = await provider.createPayment({
        attemptId: attempt.id,
        escrowId: escrow.id,
        amount,
        currency: currency as "XOF" | "XAF",
        paymentMethod,
        providerMethod: methodConfig.providerMethod,
        countryCode,
        customerPhone: buyerPhone,
        idempotencyKey: attempt.idempotency_key,
        description: `Paiement facture SebGo Pay ${reference}`,
        metadata: {
          reference,
          sebgo_attempt_id: attempt.id,
          sebgo_escrow_id: escrow.id,
          sebgo_payment_token: token,
          payment_method: paymentMethod,
        },
      });
    } catch (error) {
      const providerError = error instanceof PaymentProviderError
        ? error
        : null;

      // Un refus explicite est définitif.
      // Un résultat incertain conserve CREATING pour éviter un double débit.
      if (providerError?.outcome === "REJECTED") {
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
        "Payment provider creation failed:",
        providerError?.message ?? "UNKNOWN",
      );

      return json({
        error: providerError?.outcome === "REJECTED"
          ? "PAYMENT_PROVIDER_TRANSACTION_REJECTED"
          : "PAYMENT_PROVIDER_TRANSACTION_OUTCOME_UNKNOWN",
        reference,
        provider_message: providerError?.providerMessage ?? null,
        message: providerError?.outcome === "REJECTED"
          ? "Le fournisseur a refusé la demande de paiement."
          : "Le résultat est incertain. Une vérification est nécessaire avant toute nouvelle tentative.",
      }, providerError?.outcome === "REJECTED" ? 502 : 502);
    }

    // Une création de transaction ne signifie jamais que le paiement est réussi.
    if (providerResult.status !== "PENDING") {
      errorLog("Provider returned an unsupported creation status.");
      return json({
        error: "UNSUPPORTED_PROVIDER_STATUS",
        reference,
      }, 502);
    }

    // 4. Vérifier la réponse fournisseur avant toute finalisation.
    const providerTransactionId = getString(
      providerResult.providerTransactionId,
    );

    if (!providerTransactionId) {
      errorLog("Paxity response has no transaction identifier.");

      // Le résultat fournisseur peut être réel malgré une réponse incomplète.
      // Conserver CREATING pour rapprochement : aucune nouvelle tentative.
      return json({
        error: "PAYMENT_PROVIDER_RESPONSE_MISSING_TRANSACTION_ID",
        reference,
        status: "REQUIRES_RECONCILIATION",
      }, 502);
    }

    const checkoutUrl = getString(providerResult.redirectUrl);

    let expiresAt: string | null = null;
    const rawExpiresAt = getString(providerResult.expiresAt);

    if (rawExpiresAt) {
      const parsedExpiry = new Date(rawExpiresAt);

      if (Number.isNaN(parsedExpiry.getTime())) {
        errorLog("Paxity returned an invalid expiration date.");

        return json({
          error: "PAYMENT_PROVIDER_INVALID_EXPIRATION_DATE",
          reference,
          status: "REQUIRES_RECONCILIATION",
        }, 502);
      }

      expiresAt = parsedExpiry.toISOString();
    }

    // 5. Finalisation atomique : tentative ET facture dans une seule RPC.
    // Le webhook reste le seul mécanisme autorisé à confirmer le paiement.
    const {
      data: finalizationData,
      error: finalizationError,
    } = await admin.rpc("finalize_payment_attempt", {
      p_attempt_id: attempt.id,
      p_provider_transaction_id: providerTransactionId,
      p_checkout_url: checkoutUrl,
      p_expires_at: expiresAt,
      p_buyer_phone: buyerPhone,
      p_buyer_country: countryCode,
      p_payment_method: paymentMethod,
    });

    if (finalizationError) {
      errorLog(
        "Atomic payment finalization failed:",
        finalizationError.code,
      );

      return json({
        error: "PAYMENT_FINALIZATION_REQUIRES_RECONCILIATION",
        reference,
        status: "REQUIRES_RECONCILIATION",
      }, 500);
    }

    if (!isObject(finalizationData)) {
      errorLog("Finalization RPC returned an invalid response.");

      return json({
        error: "INVALID_FINALIZATION_RESPONSE",
        reference,
        status: "REQUIRES_RECONCILIATION",
      }, 500);
    }

    const finalizationResult = finalizationData.result;

    if (finalizationResult === "ALREADY_SUCCEEDED") {
      // Le webhook a déjà confirmé le paiement.
      return json({
        status: "SUCCEEDED",
        reference,
        provider_transaction_id: providerTransactionId,
        message: "Le paiement a déjà été confirmé.",
      }, 200);
    }

    if (finalizationResult === "PROVIDER_TRANSACTION_ID_CONFLICT") {
      errorLog(
        "Paxity provider transaction identifier conflict.",
        reference,
      );

      return json({
        error: "PROVIDER_TRANSACTION_ID_CONFLICT",
        reference,
        status: "REQUIRES_RECONCILIATION",
        message:
          "Un conflit d'identifiant fournisseur nécessite une vérification.",
      }, 409);
    }

    if (finalizationResult !== "FINALIZED") {
      errorLog(
        "Payment finalization returned:",
        typeof finalizationResult === "string" ? finalizationResult : "UNKNOWN",
      );

      return json({
        error: "PAYMENT_FINALIZATION_REQUIRES_RECONCILIATION",
        reason: finalizationResult ?? "UNKNOWN",
        reference,
        status: "REQUIRES_RECONCILIATION",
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
      message:
        "Demande de paiement créée. En attente de confirmation du paiement.",
    }, 200);
  } catch (error) {
    console.error("Unexpected initiate-escrow-payment error:", error);
    return json({ error: "INTERNAL_SERVER_ERROR" }, 500);
  }
});
