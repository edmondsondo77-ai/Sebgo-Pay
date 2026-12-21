import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const PAXITY_BASE_URL = "https://api-v2.paxity.io/v2";
const ORGANIZATION_ID = "efd0b546-678b-4b60-a292-3498c1b79e7c";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
function jsonResponse(data: unknown, status: number) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders,
    });
  }
  if (req.method !== "POST") {
    return jsonResponse({
      error: "Méthode HTTP non autorisée.",
    }, 405);
  }
  try {
    // 1. Vérification de la configuration Supabase
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const paxityApiKey = Deno.env.get("PAXITY_API_KEY");
    if (!supabaseUrl || !supabaseAnonKey || !paxityApiKey) {
      console.error("Configuration serveur incomplète.");
      return jsonResponse({
        error: "Configuration du service indisponible.",
      }, 500);
    }
    // 2. Vérification de la session utilisateur
    const authorization = req.headers.get("Authorization");
    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({
        error: "Authentification requise.",
      }, 401);
    }
    const accessToken = authorization.substring(7).trim();
    if (!accessToken) {
      return jsonResponse({
        error: "Jeton d'authentification manquant.",
      }, 401);
    }
    const supabase = createClient(supabaseUrl, supabaseAnonKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });
    const { data: authData, error: authError } = await supabase.auth.getUser(
      accessToken,
    );
    if (authError || !authData.user) {
      return jsonResponse({
        error: "Session invalide ou expirée.",
      }, 401);
    }
    // 3. Lecture et validation du corps de la requête
    let requestData;
    try {
      const bodyText = await req.text();
      if (!bodyText || bodyText.length > 20_000) {
        return jsonResponse({
          error: "Corps de requête vide ou trop volumineux.",
        }, 400);
      }
      const parsed = JSON.parse(bodyText);
      if (
        typeof parsed !== "object" || parsed === null || Array.isArray(parsed)
      ) {
        return jsonResponse({
          error: "Format de requête invalide.",
        }, 400);
      }
      requestData = parsed;
    } catch {
      return jsonResponse({
        error: "Le corps de la requête doit être un JSON valide.",
      }, 400);
    }
    // 4. Validation du montant
    const amount = requestData.amount;
    if (typeof amount !== "number" || !Number.isFinite(amount) || amount <= 0) {
      return jsonResponse({
        error: "Le montant doit être un nombre positif valide.",
      }, 400);
    }
    // 5. Validation des paramètres de paiement
    const currency = typeof requestData.currency === "string"
      ? requestData.currency.trim().toUpperCase()
      : "XOF";
    const method = typeof requestData.method === "string"
      ? requestData.method.trim().toUpperCase()
      : "ORANGE_MONEY";
    const country = typeof requestData.country === "string"
      ? requestData.country.trim().toUpperCase()
      : "BF";
    const description = typeof requestData.description === "string"
      ? requestData.description.trim()
      : "Paiement SebGo Pay";
    if (!/^[A-Z]{3}$/.test(currency)) {
      return jsonResponse({
        error: "Code devise invalide.",
      }, 400);
    }
    if (!/^[A-Z0-9_]{2,40}$/.test(method)) {
      return jsonResponse({
        error: "Méthode de paiement invalide.",
      }, 400);
    }
    if (!/^[A-Z]{2}$/.test(country)) {
      return jsonResponse({
        error: "Code pays invalide.",
      }, 400);
    }
    if (!description || description.length > 200) {
      return jsonResponse({
        error: "Description invalide.",
      }, 400);
    }
    // 6. Validation facultative des informations client
    let customer: Record<string, unknown> | undefined;
    if (requestData.customer !== undefined) {
      const suppliedCustomer = requestData.customer;
      if (
        typeof suppliedCustomer !== "object" || suppliedCustomer === null ||
        Array.isArray(suppliedCustomer)
      ) {
        return jsonResponse({
          error: "Informations client invalides.",
        }, 400);
      }
      customer = suppliedCustomer as Record<string, unknown>;
      if (typeof customer.phone !== "string" || !customer.phone.trim()) {
        return jsonResponse({
          error: "Le numéro de téléphone du client est requis.",
        }, 400);
      }
    }
    // 7. Préparation de la demande Paxity
    const payload: Record<string, unknown> = {
      amount,
      currency,
      description,
      method,
      country,
    };
    if (customer) {
      payload.customer = customer;
    }
    // IMPORTANT : idempotence provisoire.
    // Cette clé doit ensuite être liée à une transaction SebGo Pay
    // persistée afin de rester identique lors des nouvelles tentatives.
    const idempotencyKey = crypto.randomUUID();
    // 8. Appel de l'API Paxity
    const paxityResponse = await fetch(
      `${PAXITY_BASE_URL}/external/transactions`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "organizationId": ORGANIZATION_ID,
          "X-Paxity-Env": "test",
          "X-Api-Key": paxityApiKey,
          "Idempotency-Key": idempotencyKey,
        },
        body: JSON.stringify(payload),
      },
    );
    const responseText = await paxityResponse.text();
    let paxityData;
    try {
      paxityData = responseText ? JSON.parse(responseText) : {};
    } catch {
      paxityData = {
        message: "Réponse non JSON reçue du fournisseur de paiement.",
      };
    }
    // Ne jamais interpréter une réponse HTTP positive
    // comme une confirmation de paiement encaissé.
    return new Response(JSON.stringify(paxityData), {
      status: paxityResponse.status,
      headers: {
        ...corsHeaders,
        "Content-Type": "application/json",
      },
    });
  } catch (error) {
    console.error(
      "Erreur paxity-proxy:",
      error instanceof Error ? error.message : "Erreur inconnue",
    );
    return jsonResponse({
      error: "Une erreur interne est survenue lors de la demande de paiement.",
    }, 500);
  }
});
