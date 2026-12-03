
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(data: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

const SUPPORTED_ACTIONS = new Set([
  "share",
  "p2p",
  "p2p_transfer",
]);

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders,
    });
  }

  if (req.method !== "POST") {
    return jsonResponse({
      success: false,
      error: "Méthode non autorisée.",
      code: "METHOD_NOT_ALLOWED",
    }, 405);
  }

  try {
    // 1. Configuration serveur.
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !anonKey || !serviceRoleKey) {
      console.error("Configuration Supabase incomplète.");

      return jsonResponse({
        success: false,
        error: "Configuration serveur indisponible.",
        code: "SERVER_CONFIGURATION_ERROR",
      }, 500);
    }

    // 2. Authentification.
    const authorization = req.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({
        success: false,
        error: "Authentification obligatoire.",
        code: "AUTH_REQUIRED",
      }, 401);
    }

    const accessToken = authorization.substring(7).trim();

    if (!accessToken) {
      return jsonResponse({
        success: false,
        error: "Jeton d'authentification manquant.",
        code: "AUTH_TOKEN_MISSING",
      }, 401);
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
      return jsonResponse({
        success: false,
        error: "Session invalide ou expirée.",
        code: "INVALID_SESSION",
      }, 401);
    }

    // 3. Lecture sécurisée du corps.
    let body: Record<string, unknown>;

    try {
      const rawBody = await req.text();

      if (!rawBody || rawBody.length > 20_000) {
        return jsonResponse({
          success: false,
          error: "Corps de requête vide ou trop volumineux.",
          code: "INVALID_REQUEST_BODY",
        }, 400);
      }

      const parsed: unknown = JSON.parse(rawBody);

      if (
        typeof parsed !== "object" ||
        parsed === null ||
        Array.isArray(parsed)
      ) {
        return jsonResponse({
          success: false,
          error: "Format de requête invalide.",
          code: "INVALID_REQUEST_BODY",
        }, 400);
      }

      body = parsed as Record<string, unknown>;
    } catch {
      return jsonResponse({
        success: false,
        error: "Le corps de la requête n'est pas un JSON valide.",
        code: "INVALID_JSON",
      }, 400);
    }

    const {
      p_id,
      p_amount,
      p_currency,
      p_action_type,
      p_recipient_phone,
    } = body;

    // 4. Identifiant de transaction.
    if (typeof p_id !== "string" || !UUID_REGEX.test(p_id)) {
      return jsonResponse({
        success: false,
        error: "Identifiant de transaction invalide.",
        code: "INVALID_TRANSACTION_ID",
      }, 400);
    }

    // 5. Montant.
    if (
      typeof p_amount !== "number" ||
      !Number.isFinite(p_amount) ||
      p_amount <= 0 ||
      p_amount > 1_000_000_000
    ) {
      return jsonResponse({
        success: false,
        error: "Montant invalide.",
        code: "INVALID_AMOUNT",
      }, 400);
    }

    // 6. Devise.
    if (
      typeof p_currency !== "string" ||
      !/^[A-Z]{3}$/.test(p_currency)
    ) {
      return jsonResponse({
        success: false,
        error: "Devise invalide.",
        code: "INVALID_CURRENCY",
      }, 400);
    }

    // 7. Action.
    if (
      typeof p_action_type !== "string" ||
      !SUPPORTED_ACTIONS.has(p_action_type)
    ) {
      return jsonResponse({
        success: false,
        error: "Type d'action non autorisé.",
        code: "UNSUPPORTED_ACTION",
      }, 400);
    }

    // 8. Téléphone du bénéficiaire.
    const isP2p =
      p_action_type === "p2p" ||
      p_action_type === "p2p_transfer";

    let recipientPhone: string | null = null;

    if (p_recipient_phone !== undefined && p_recipient_phone !== null) {
      if (typeof p_recipient_phone !== "string") {
        return jsonResponse({
          success: false,
          error: "Numéro du bénéficiaire invalide.",
          code: "INVALID_RECIPIENT_PHONE",
        }, 400);
      }

      recipientPhone = p_recipient_phone.trim();
    }

    if (isP2p) {
      if (
        !recipientPhone ||
        !/^\+?[0-9]{6,19}$/.test(recipientPhone)
      ) {
        return jsonResponse({
          success: false,
          error: "Numéro du bénéficiaire invalide.",
          code: "INVALID_RECIPIENT_PHONE",
        }, 400);
      }
    } else if (recipientPhone !== null && recipientPhone !== "") {
      return jsonResponse({
        success: false,
        error: "Un numéro bénéficiaire est interdit pour cette action.",
        code: "RECIPIENT_NOT_ALLOWED",
      }, 400);
    }

    // 9. Client serveur.
    // La clé service_role reste exclusivement côté serveur.
    const serviceClient = createClient(
      supabaseUrl,
      serviceRoleKey,
      {
        auth: {
          autoRefreshToken: false,
          persistSession: false,
        },
      },
    );

    // 10. Appel de la nouvelle fonction SQL.
    // Le token n'est plus fourni par Flutter.
    // L'identité du marchand vient du JWT vérifié.
    const { data: result, error: rpcError } =
      await serviceClient.rpc("execute_terminal_transaction_v2", {
        p_id,
        p_merchant_id: user.id,
        p_amount,
        p_currency,
        p_action_type,
        p_recipient_phone: isP2p ? recipientPhone : null,
        p_timestamp: new Date().toISOString(),
      });

    if (rpcError) {
      console.error(
        "Erreur RPC execute_terminal_transaction_v2:",
        rpcError,
      );

      return jsonResponse({
        success: false,
        error: "Impossible d'enregistrer la transaction.",
        code: "TERMINAL_TRANSACTION_FAILED",
      }, 500);
    }

    // 11. Vérification du résultat SQL.
    if (
      typeof result !== "object" ||
      result === null ||
      Array.isArray(result)
    ) {
      console.error("Résultat SQL invalide:", result);

      return jsonResponse({
        success: false,
        error: "Réponse de la base de données invalide.",
        code: "INVALID_DATABASE_RESPONSE",
      }, 500);
    }

    const transactionResult = result as Record<string, unknown>;

    const transactionId = transactionResult.transaction_id;
    const paymentToken = transactionResult.payment_token;
    const status = transactionResult.status;

    if (
      typeof transactionId !== "string" ||
      typeof status !== "string"
    ) {
      console.error("Champs SQL manquants:", transactionResult);

      return jsonResponse({
        success: false,
        error: "Résultat de transaction incomplet.",
        code: "INCOMPLETE_TRANSACTION_RESULT",
      }, 500);
    }

    // SHARE doit obligatoirement recevoir son token serveur.
    if (
      p_action_type === "share" &&
      (typeof paymentToken !== "string" || !paymentToken.trim())
    ) {
      console.error("Token SHARE absent:", transactionResult);

      return jsonResponse({
        success: false,
        error: "Le jeton de paiement n'a pas été généré.",
        code: "PAYMENT_TOKEN_MISSING",
      }, 500);
    }

    // 12. Réponse destinée à Flutter.
    return jsonResponse({
      success: true,
      transaction_id: transactionId,
      payment_token: p_action_type === "share" ? paymentToken : null,
      status,
      already_exists: transactionResult.already_exists === true,
      message: "Demande enregistrée. Le paiement reste en attente de confirmation.",
    });
  } catch (error) {
    console.error("Erreur terminal-transaction:", error);

    return jsonResponse({
      success: false,
      error: "Une erreur interne est survenue.",
      code: "INTERNAL_SERVER_ERROR",
    }, 500);
  }
});
