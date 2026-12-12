import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { parseQrPaymentRequest } from "../_shared/qr_payment_validation.ts";

const PUBLIC_ORIGIN = "https://sebgo-pay-web.pages.dev";

const corsHeaders = {
  "Access-Control-Allow-Origin": PUBLIC_ORIGIN,
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Content-Type": "application/json",
  "Vary": "Origin",
};

function jsonResponse(
  body: Record<string, unknown>,
  status = 200,
): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}

Deno.serve(async (req: Request): Promise<Response> => {
  const origin = req.headers.get("origin");

  if (origin && origin !== PUBLIC_ORIGIN) {
    return jsonResponse({ error: "ORIGIN_NOT_ALLOWED" }, 403);
  }

  if (req.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "METHOD_NOT_ALLOWED" }, 405);
  }

  try {
    const contentType = req.headers.get("content-type") ?? "";
    if (!contentType.toLowerCase().includes("application/json")) {
      return jsonResponse({ error: "INVALID_CONTENT_TYPE" }, 415);
    }

    const contentLength = Number(req.headers.get("content-length") ?? "0");
    if (Number.isFinite(contentLength) && contentLength > 4096) {
      return jsonResponse({ error: "REQUEST_TOO_LARGE" }, 413);
    }

    const authorization = req.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({ error: "AUTH_REQUIRED" }, 401);
    }

    const accessToken = authorization.substring(7).trim();
    if (!accessToken) {
      return jsonResponse({ error: "AUTH_TOKEN_MISSING" }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");

    if (!supabaseUrl || !anonKey) {
      console.error("Supabase server configuration is missing.");
      return jsonResponse({ error: "SERVER_CONFIGURATION_ERROR" }, 500);
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      global: {
        headers: { Authorization: "Bearer " + accessToken },
      },
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    const {
      data: { user },
      error: authError,
    } = await userClient.auth.getUser(accessToken);

    if (authError || !user) {
      return jsonResponse({ error: "INVALID_SESSION" }, 401);
    }

    const rawBody = await req.text();
    if (!rawBody || rawBody.length > 4096) {
      return jsonResponse({ error: "INVALID_REQUEST_BODY" }, 400);
    }

    let parsedBody: unknown;

    try {
      parsedBody = JSON.parse(rawBody);
    } catch {
      return jsonResponse({ error: "INVALID_JSON" }, 400);
    }

    const payload = parseQrPaymentRequest(parsedBody);
    if (!payload) {
      return jsonResponse({ error: "INVALID_QR_PAYMENT_REQUEST" }, 400);
    }

    // Le JWT du client est transmis au RPC.
    // auth.uid() identifie ainsi le véritable payeur dans PostgreSQL.
    const { data, error } = await userClient.rpc(
      "create_qr_payment_invoice",
      {
        p_merchant_id: payload.merchantId,
        p_amount: payload.amount,
        p_currency: payload.currency,
        p_request_id: payload.requestId,
      },
    );

    if (error) {
      console.error("QR invoice RPC failed:", error.code);
      return jsonResponse({ error: "QR_INVOICE_CREATION_FAILED" }, 500);
    }

    if (typeof data !== "object" || data === null || Array.isArray(data)) {
      return jsonResponse({ error: "INVALID_SERVER_RESPONSE" }, 500);
    }

    const result = (data as Record<string, unknown>).result;

    const errors: Record<string, { status: number; code: string }> = {
      AUTH_REQUIRED: { status: 401, code: "AUTH_REQUIRED" },
      INVALID_PARAMETERS: { status: 400, code: "INVALID_PARAMETERS" },
      UNSUPPORTED_CURRENCY: { status: 400, code: "UNSUPPORTED_CURRENCY" },
      CUSTOMER_NOT_ACTIVE: { status: 403, code: "CUSTOMER_NOT_ACTIVE" },
      SELF_PAYMENT_FORBIDDEN: { status: 409, code: "SELF_PAYMENT_FORBIDDEN" },
      REQUEST_ID_CONFLICT: { status: 409, code: "REQUEST_ID_CONFLICT" },
      INVOICE_INCONSISTENT: { status: 409, code: "INVOICE_INCONSISTENT" },
      MERCHANT_NOT_AVAILABLE: { status: 409, code: "MERCHANT_NOT_AVAILABLE" },
      ALREADY_PAID: { status: 409, code: "ALREADY_PAID" },
      RECONCILIATION_REQUIRED: {
        status: 409,
        code: "RECONCILIATION_REQUIRED",
      },
      INVOICE_NOT_PAYABLE: { status: 409, code: "INVOICE_NOT_PAYABLE" },
    };

    if (typeof result === "string" && errors[result]) {
      const mapped = errors[result];
      return jsonResponse({ error: mapped.code }, mapped.status);
    }

    if (result !== "CREATED" && result !== "EXISTING") {
      return jsonResponse({ error: "QR_INVOICE_CREATION_FAILED" }, 500);
    }

    return jsonResponse({
      success: true,
      outcome: result,
      created: result === "CREATED",
      already_exists: result === "EXISTING",
      invoice: data,
    });
  } catch (error) {
    console.error(
      "Unexpected create-qr-payment error:",
      error instanceof Error ? error.message : "UNKNOWN",
    );

    return jsonResponse({ error: "INTERNAL_SERVER_ERROR" }, 500);
  }
});
