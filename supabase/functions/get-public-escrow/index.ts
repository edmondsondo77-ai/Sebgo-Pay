
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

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

function isObject(
  value: unknown,
): value is Record<string, unknown> {
  return (
    typeof value === "object" &&
    value !== null &&
    !Array.isArray(value)
  );
}

function isValidPaymentToken(token: string): boolean {
  const uuidPattern =
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

  const hexTokenPattern = /^[0-9a-f]{32}$/i;

  return uuidPattern.test(token) || hexTokenPattern.test(token);
}

Deno.serve(async (req: Request): Promise<Response> => {
  const origin = req.headers.get("origin");

  if (origin && origin !== PUBLIC_ORIGIN) {
    return jsonResponse(
      { error: "ORIGIN_NOT_ALLOWED" },
      403,
    );
  }

  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders,
    });
  }

  if (req.method !== "POST") {
    return jsonResponse(
      { error: "METHOD_NOT_ALLOWED" },
      405,
    );
  }

  try {
    const contentLength = Number(
      req.headers.get("content-length") ?? "0",
    );

    if (
      !Number.isFinite(contentLength) ||
      contentLength > 4096
    ) {
      return jsonResponse(
        { error: "REQUEST_TOO_LARGE" },
        413,
      );
    }

    const contentType = req.headers.get("content-type") ?? "";

    if (!contentType.toLowerCase().includes("application/json")) {
      return jsonResponse(
        { error: "INVALID_CONTENT_TYPE" },
        415,
      );
    }

    const body: unknown = await req.json().catch(() => null);

    if (!isObject(body)) {
      return jsonResponse(
        { error: "INVALID_REQUEST_BODY" },
        400,
      );
    }

    const token =
      typeof body.token === "string"
        ? body.token.trim()
        : "";

    if (!isValidPaymentToken(token)) {
      return jsonResponse(
        { error: "INVALID_PAYMENT_TOKEN" },
        400,
      );
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get(
      "SUPABASE_SERVICE_ROLE_KEY",
    );

    if (!supabaseUrl || !serviceRoleKey) {
      console.error("Supabase server configuration is missing.");

      return jsonResponse(
        { error: "SERVER_CONFIGURATION_ERROR" },
        500,
      );
    }

    // Client privilégié exclusivement côté serveur.
    const admin = createClient(
      supabaseUrl,
      serviceRoleKey,
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      },
    );

    const { data: row, error } = await admin
      .from("escrow")
      .select(
        "id, amount, currency, status, payment_token, action_type, channel, created_at",
      )
      .eq("payment_token", token)
      .maybeSingle();

    if (error) {
      console.error(
        "Public escrow lookup failed:",
        error.code,
      );

      return jsonResponse(
        { error: "PAYMENT_LOOKUP_FAILED" },
        500,
      );
    }

    if (!row) {
      return jsonResponse(
        { error: "PAYMENT_NOT_FOUND" },
        404,
      );
    }

    // Projection publique minimale.
    // Aucune donnée du marchand ou du payeur n'est exposée.
    return jsonResponse({
      escrow: {
        id: row.id,
        amount: row.amount,
        currency: row.currency,
        status: row.status,
        payment_token: row.payment_token,
        action_type: row.action_type,
        channel: row.channel,
        created_at: row.created_at,
      },
    });
  } catch (error) {
    console.error(
      "Unexpected public escrow error:",
      error instanceof Error ? error.message : "UNKNOWN",
    );

    return jsonResponse(
      { error: "INTERNAL_SERVER_ERROR" },
      500,
    );
  }
});
