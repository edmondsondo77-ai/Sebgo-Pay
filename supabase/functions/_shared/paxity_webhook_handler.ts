const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-paxity-signature",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};
const MAX_SIGNATURE_AGE_SECONDS = 300;
function json(body: unknown, status: number = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
import {
  getAttemptIdFromDirectPayload,
  getNonEmptyString,
  getPaymentTokenFromDirectPayload,
  getProviderAmount,
  getProviderCurrency,
  getProviderTransactionId,
  isObject,
  readBodyLimited,
  verifySignature,
} from "../_shared/paxity_webhook_utils.ts";

type PaymentAttempt = {
  id: string;
  escrow_id: string;
  payment_token: string;
  session_id: string | null;
  status: string;
  provider_transaction_id: string | null;
  provider_name: string;
};

type PaymentAttemptQuery = {
  eq(column: string, value: string): PaymentAttemptQuery;
  maybeSingle(): PromiseLike<{
    data: PaymentAttempt | null;
    error: { code?: string } | null;
  }>;
};

export type SupabaseAdminClient = {
  from(table: string): {
    select(columns: string): PaymentAttemptQuery;
  };
  rpc(
    name: string,
    args: Record<string, unknown>,
  ): PromiseLike<{
    data: unknown;
    error: { code?: string } | null;
  }>;
};

export type WebhookDependencies = {
  getEnv(name: string): string | undefined;
  createAdminClient(
    url: string,
    key: string,
    options: {
      auth: {
        autoRefreshToken: boolean;
        persistSession: boolean;
      };
    },
  ): SupabaseAdminClient;
};

export function createWebhookHandler(dependencies: WebhookDependencies) {
  const { getEnv, createAdminClient } = dependencies;

  function getConfiguredEventTypes(
    environmentVariable: string,
    defaults: string[],
  ): string[] {
    const configured = getEnv(environmentVariable);
    if (!configured) return defaults;
    const values = configured.split(",").map((value) => value.trim()).filter((
      value,
    ) => value.length > 0);
    return values.length > 0 ? values : defaults;
  }

  return async (req: Request): Promise<Response> => {
    if (req.method === "OPTIONS") {
      return new Response(null, {
        status: 204,
        headers: corsHeaders,
      });
    }
    if (req.method !== "POST") {
      return json({
        error: "METHOD_NOT_ALLOWED",
      }, 405);
    }
    try {
      const webhookSecret = getEnv("PAXITY_WEBHOOK_SECRET");
      const supabaseUrl = getEnv("SUPABASE_URL");
      const serviceRoleKey = getEnv("SUPABASE_SERVICE_ROLE_KEY");
      if (!webhookSecret || !supabaseUrl || !serviceRoleKey) {
        console.error("Webhook server configuration is incomplete.");
        return json({
          error: "SERVER_CONFIGURATION_ERROR",
        }, 500);
      }
      // Lire le corps brut : la signature dépend des octets reçus.
      let rawBody: string | null;
      try {
        rawBody = await readBodyLimited(req, 64 * 1024);
      } catch {
        return json({
          error: "INVALID_WEBHOOK_ENCODING",
        }, 400);
      }
      if (rawBody === null) {
        return json({
          error: "WEBHOOK_BODY_TOO_LARGE",
        }, 413);
      }
      const validSignature = await verifySignature(
        rawBody,
        req.headers.get("X-Paxity-Signature"),
        webhookSecret,
      );
      if (!validSignature) {
        return json({
          error: "INVALID_WEBHOOK_SIGNATURE",
        }, 401);
      }
      let event: Record<string, unknown>;
      try {
        const parsed = JSON.parse(rawBody);
        if (!isObject(parsed)) {
          return json({
            error: "INVALID_EVENT_BODY",
          }, 400);
        }
        event = parsed;
      } catch {
        return json({
          error: "INVALID_EVENT_JSON",
        }, 400);
      }
      if (typeof event.type !== "string" || !isObject(event.data)) {
        return json({
          error: "INVALID_WEBHOOK_EVENT",
        }, 400);
      }
      const eventType = event.type.trim();
      const data = event.data;
      // Les événements Checkout historiques utilisent session_id.
      // Les événements de l'API directe peuvent être corrélés par metadata.
      const sessionId = getNonEmptyString(data.session_id);
      const directAttemptId = getAttemptIdFromDirectPayload(data);
      const directPaymentToken = getPaymentTokenFromDirectPayload(data);
      const providerTransactionId = getProviderTransactionId(data);
      const successEventTypes = getConfiguredEventTypes(
        "PAXITY_SUCCESS_EVENT_TYPES",
        [
          "checkout.session.succeeded",
        ],
      );
      const failureEventTypes = getConfiguredEventTypes(
        "PAXITY_FAILURE_EVENT_TYPES",
        [
          "checkout.session.failed",
        ],
      );
      const expiredEventTypes = getConfiguredEventTypes(
        "PAXITY_EXPIRED_EVENT_TYPES",
        [
          "checkout.session.expired",
        ],
      );
      const isSucceeded = successEventTypes.includes(eventType);
      const isFailed = failureEventTypes.includes(eventType);
      const isExpired = expiredEventTypes.includes(eventType);
      // Les événements inconnus ne modifient jamais les données financières.
      if (!isSucceeded && !isFailed && !isExpired) {
        console.log("Ignoring unsupported Paxity event:", eventType);
        return json({
          received: true,
          ignored: true,
        });
      }
      if (!sessionId && !directAttemptId && !providerTransactionId) {
        console.error(
          "Supported Paxity event has no usable payment correlation identifier.",
        );
        return json({
          error: "PAYMENT_CORRELATION_DATA_MISSING",
        }, 400);
      }
      const admin = createAdminClient(supabaseUrl, serviceRoleKey, {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      });
      // 1. Retrouver la tentative.
      // Priorité à l'identifiant SebGo transmis dans les métadonnées signées.
      let attempt = null;
      let attemptLookupError = null;
      if (directAttemptId) {
        // Un identifiant SebGo explicite est autoritaire :
        // aucune recherche de secours par session_id n'est autorisée.
        const lookup = await admin.from("paxity_payment_attempts").select(
          "id, escrow_id, payment_token, session_id, status, provider_transaction_id, provider_name",
        ).eq("id", directAttemptId).eq("provider_name", "PAXITY").maybeSingle();
        attempt = lookup.data;
        attemptLookupError = lookup.error;
      } else if (sessionId) {
        // Compatibilité Checkout : session_id reste prioritaire.
        const lookup = await admin.from("paxity_payment_attempts").select(
          "id, escrow_id, payment_token, session_id, status, provider_transaction_id, provider_name",
        ).eq("session_id", sessionId).eq("provider_name", "PAXITY")
          .maybeSingle();
        attempt = lookup.data;
        attemptLookupError = lookup.error;
      } else if (providerTransactionId) {
        // Dernier recours : identifiant Direct Transactions déjà enregistré.
        // Aucun fallback si un attempt_id ou session_id explicite a échoué.
        const lookup = await admin.from("paxity_payment_attempts").select(
          "id, escrow_id, payment_token, session_id, status, provider_transaction_id, provider_name",
        ).eq("provider_transaction_id", providerTransactionId).eq(
          "provider_name",
          "PAXITY",
        ).maybeSingle();
        attempt = lookup.data;
        attemptLookupError = lookup.error;
      }
      if (attemptLookupError) {
        console.error(
          "Webhook attempt lookup failed:",
          attemptLookupError.code,
        );
        return json({
          error: "ATTEMPT_LOOKUP_FAILED",
        }, 500);
      }
      if (!attempt) {
        // Le fournisseur peut réessayer lorsque la tentative est inconnue.
        return json({
          error: "PAYMENT_ATTEMPT_NOT_FOUND",
        }, 500);
      }

      // Défense en profondeur : le webhook Paxity ne traite jamais FAKE.
      if (attempt.provider_name !== "PAXITY") {
        console.error("Paxity webhook rejected a non-Paxity attempt.");
        return json({
          error: "PAYMENT_PROVIDER_MISMATCH",
        }, 409);
      }
      // Si les métadonnées contiennent un jeton, il doit correspondre exactement
      // au jeton enregistré. Le jeton en base reste la valeur transmise au RPC.
      if (directPaymentToken && directPaymentToken !== attempt.payment_token) {
        console.error("Webhook payment token does not match the attempt.");
        return json({
          error: "PAYMENT_TOKEN_MISMATCH",
        }, 409);
      }
      // Un session_id reçu doit également correspondre à la session enregistrée.
      if (sessionId && sessionId !== attempt.session_id) {
        console.error("Webhook session_id does not match the attempt.");
        return json({
          error: "PAYMENT_SESSION_MISMATCH",
        }, 409);
      }
      // 2. Préparer les données fournies par Paxity.
      // La fonction SQL relit et verrouille la facture et la transaction.
      // Le webhook ne fait aucune écriture financière directe.
      let providerAmount: number | null = null;
      let providerCurrency: string | null = null;
      if (isSucceeded) {
        providerAmount = getProviderAmount(data);
        providerCurrency = getProviderCurrency(data);
        if (providerAmount === null || providerCurrency === null) {
          console.error(
            "Success event does not contain verifiable amount/currency.",
          );
          return json({
            error: "PAYMENT_AMOUNT_OR_CURRENCY_MISSING",
          }, 500);
        }
        if (
          ![
            "XOF",
            "XAF",
          ].includes(providerCurrency)
        ) {
          console.error("Unsupported provider currency.");
          return json({
            error: "UNSUPPORTED_PROVIDER_CURRENCY",
          }, 409);
        }
        // L'identifiant fournisseur est obligatoire pour confirmer un succès.
        // La fonction SQL refuse également tout succès sans cet identifiant.
        if (!providerTransactionId) {
          console.error(
            "Success event does not contain a valid provider transaction ID.",
          );
          return json({
            error: "PAYMENT_PROVIDER_TRANSACTION_ID_MISSING",
          }, 500);
        }
      }
      const eventStatus = isSucceeded
        ? "SUCCEEDED"
        : isExpired
        ? "EXPIRED"
        : "FAILED";
      // 3. Confirmer l'événement dans une seule transaction PostgreSQL.
      const { data: atomicResult, error: atomicError } = await admin.rpc(
        "process_paxity_webhook_atomic",
        {
          p_attempt_id: attempt.id,
          p_session_id: sessionId ?? attempt.session_id ?? null,
          p_payment_token: attempt.payment_token,
          p_event_status: eventStatus,
          p_provider_amount: providerAmount,
          p_provider_currency: providerCurrency,
          p_provider_transaction_id: providerTransactionId,
        },
      );
      if (atomicError) {
        console.error(
          "Atomic Paxity webhook processing failed:",
          atomicError.code,
        );
        return json({
          error: "PAYMENT_CONFIRMATION_PROCESSING_FAILED",
        }, 500);
      }
      if (!isObject(atomicResult)) {
        console.error("Atomic RPC returned an invalid result.");
        return json({
          error: "INVALID_PAYMENT_PROCESSING_RESULT",
        }, 500);
      }
      if (atomicResult.status === "REQUIRES_RECONCILIATION") {
        console.warn(
          "Paxity event received; manual reconciliation is required.",
        );

        return json({
          ...atomicResult,
          received: true,
          automatic_confirmation: false,
        }, 200);
      }

      return json(atomicResult);
    } catch (error) {
      console.error("Unexpected Paxity webhook error:", error);
      return json({
        error: "INTERNAL_SERVER_ERROR",
      }, 500);
    }
  };
}
