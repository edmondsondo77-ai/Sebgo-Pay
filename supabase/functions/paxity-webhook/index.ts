import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-paxity-signature",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json"
};
const MAX_SIGNATURE_AGE_SECONDS = 300;
function json(body, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders
  });
}
function isObject(value) {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
async function readBodyLimited(req, maxBytes) {
  const contentLength = req.headers.get("content-length");
  if (contentLength && Number(contentLength) > maxBytes) {
    return null;
  }
  if (!req.body) return "";
  const reader = req.body.getReader();
  const chunks = [];
  let totalBytes = 0;
  try {
    while(true){
      const { done, value } = await reader.read();
      if (done) break;
      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        await reader.cancel();
        return null;
      }
      chunks.push(value);
    }
    const result = new Uint8Array(totalBytes);
    let offset = 0;
    for (const chunk of chunks){
      result.set(chunk, offset);
      offset += chunk.byteLength;
    }
    return new TextDecoder("utf-8", {
      fatal: true
    }).decode(result);
  } finally{
    reader.releaseLock();
  }
}
function safeEqual(a, b) {
  const encoder = new TextEncoder();
  const left = encoder.encode(a);
  const right = encoder.encode(b);
  if (left.length !== right.length) return false;
  let difference = 0;
  for(let i = 0; i < left.length; i++){
    difference |= left[i] ^ right[i];
  }
  return difference === 0;
}
function bytesToHex(bytes) {
  return Array.from(bytes).map((byte)=>byte.toString(16).padStart(2, "0")).join("");
}
async function hmacSha256Hex(secret, message) {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey("raw", encoder.encode(secret), {
    name: "HMAC",
    hash: "SHA-256"
  }, false, [
    "sign"
  ]);
  const signature = await crypto.subtle.sign("HMAC", key, encoder.encode(message));
  return bytesToHex(new Uint8Array(signature));
}
async function verifySignature(rawBody, header, secret) {
  if (!header) return false;
  const parts = {};
  for (const item of header.split(",")){
    const separator = item.indexOf("=");
    if (separator <= 0) continue;
    const key = item.slice(0, separator).trim();
    const value = item.slice(separator + 1).trim();
    if (key && value) parts[key] = value;
  }
  const timestamp = parts.t;
  const receivedSignature = parts.v1;
  if (!timestamp || !receivedSignature) return false;
  if (!/^\d{10,13}$/.test(timestamp)) return false;
  if (!/^[a-f0-9]{64}$/i.test(receivedSignature)) return false;
  let timestampSeconds = Number(timestamp);
  // Accepter les timestamps en millisecondes uniquement si le
  // format transmis par Paxity les utilise effectivement.
  if (timestamp.length === 13) {
    timestampSeconds = Math.floor(timestampSeconds / 1000);
  }
  const now = Math.floor(Date.now() / 1000);
  if (!Number.isFinite(timestampSeconds) || Math.abs(now - timestampSeconds) > MAX_SIGNATURE_AGE_SECONDS) {
    return false;
  }
  const expectedSignature = await hmacSha256Hex(secret, `${timestamp}.${rawBody}`);
  return safeEqual(expectedSignature.toLowerCase(), receivedSignature.toLowerCase());
}
function getProviderAmount(data) {
  // IMPORTANT : amount_minor / amount doit correspondre exactement
  // à l'unité attendue par process_paxity_webhook_atomic.
  // Confirmer ce contrat avec la documentation Paxity avant la production.
  const value = data.amount_minor ?? data.amount;
  if (typeof value !== "number" && typeof value !== "string") {
    return null;
  }
  if (typeof value === "string" && value.trim() === "") {
    return null;
  }
  const amount = Number(value);
  if (!Number.isSafeInteger(amount) || amount <= 0) {
    return null;
  }
  return amount;
}
function getProviderCurrency(data) {
  if (typeof data.currency !== "string") return null;
  const currency = data.currency.trim().toUpperCase();
  return currency || null;
}
function getProviderTransactionId(data) {
  const value = typeof data.payments_tx_id === "string" ? data.payments_tx_id : typeof data.transaction_id === "string" ? data.transaction_id : null;
  if (value === null) return null;
  const id = value.trim();
  if (!id) return null;
  if (id.length > 200 || /[\u0000-\u001F\u007F]/.test(id)) {
    return null;
  }
  return id;
}
function getMetadata(data) {
  return isObject(data.metadata) ? data.metadata : {};
}
function getNonEmptyString(value) {
  if (typeof value !== "string") return null;
  const normalized = value.trim();
  if (!normalized || normalized.length > 200 || /[\u0000-\u001F\u007F]/.test(normalized)) {
    return null;
  }
  return normalized;
}
function getAttemptIdFromDirectPayload(data) {
  const metadata = getMetadata(data);
  const directId = getNonEmptyString(metadata.sebgo_attempt_id) ?? getNonEmptyString(data.sebgo_attempt_id);
  if (directId && /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(directId)) {
    return directId;
  }
  const reference = getNonEmptyString(metadata.reference) ?? getNonEmptyString(data.reference);
  if (reference) {
    const match = reference.match(/^SEBGO-([0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$/i);
    if (match) return match[1];
  }
  return null;
}
function getPaymentTokenFromDirectPayload(data) {
  const metadata = getMetadata(data);
  return getNonEmptyString(metadata.sebgo_payment_token) ?? getNonEmptyString(data.sebgo_payment_token);
}
function getConfiguredEventTypes(environmentVariable, defaults) {
  const configured = Deno.env.get(environmentVariable);
  if (!configured) return defaults;
  const values = configured.split(",").map((value)=>value.trim()).filter((value)=>value.length > 0);
  return values.length > 0 ? values : defaults;
}
Deno.serve(async (req)=>{
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 204,
      headers: corsHeaders
    });
  }
  if (req.method !== "POST") {
    return json({
      error: "METHOD_NOT_ALLOWED"
    }, 405);
  }
  try {
    const webhookSecret = Deno.env.get("PAXITY_WEBHOOK_SECRET");
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!webhookSecret || !supabaseUrl || !serviceRoleKey) {
      console.error("Webhook server configuration is incomplete.");
      return json({
        error: "SERVER_CONFIGURATION_ERROR"
      }, 500);
    }
    // Lire le corps brut : la signature dépend des octets reçus.
    let rawBody;
    try {
      rawBody = await readBodyLimited(req, 64 * 1024);
    } catch  {
      return json({
        error: "INVALID_WEBHOOK_ENCODING"
      }, 400);
    }
    if (rawBody === null) {
      return json({
        error: "WEBHOOK_BODY_TOO_LARGE"
      }, 413);
    }
    const validSignature = await verifySignature(rawBody, req.headers.get("X-Paxity-Signature"), webhookSecret);
    if (!validSignature) {
      return json({
        error: "INVALID_WEBHOOK_SIGNATURE"
      }, 401);
    }
    let event;
    try {
      const parsed = JSON.parse(rawBody);
      if (!isObject(parsed)) {
        return json({
          error: "INVALID_EVENT_BODY"
        }, 400);
      }
      event = parsed;
    } catch  {
      return json({
        error: "INVALID_EVENT_JSON"
      }, 400);
    }
    if (typeof event.type !== "string" || !isObject(event.data)) {
      return json({
        error: "INVALID_WEBHOOK_EVENT"
      }, 400);
    }
    const eventType = event.type.trim();
    const data = event.data;
    // Les événements Checkout historiques utilisent session_id.
    // Les événements de l'API directe peuvent être corrélés par metadata.
    const sessionId = getNonEmptyString(data.session_id);
    const directAttemptId = getAttemptIdFromDirectPayload(data);
    const directPaymentToken = getPaymentTokenFromDirectPayload(data);
    const successEventTypes = getConfiguredEventTypes("PAXITY_SUCCESS_EVENT_TYPES", [
      "checkout.session.succeeded"
    ]);
    const failureEventTypes = getConfiguredEventTypes("PAXITY_FAILURE_EVENT_TYPES", [
      "checkout.session.failed"
    ]);
    const expiredEventTypes = getConfiguredEventTypes("PAXITY_EXPIRED_EVENT_TYPES", [
      "checkout.session.expired"
    ]);
    const isSucceeded = successEventTypes.includes(eventType);
    const isFailed = failureEventTypes.includes(eventType);
    const isExpired = expiredEventTypes.includes(eventType);
    // Les événements inconnus ne modifient jamais les données financières.
    if (!isSucceeded && !isFailed && !isExpired) {
      console.log("Ignoring unsupported Paxity event:", eventType);
      return json({
        received: true,
        ignored: true
      });
    }
    if (!sessionId && !directAttemptId) {
      console.error("Supported Paxity event has neither session_id nor SebGo attempt metadata.");
      return json({
        error: "PAYMENT_CORRELATION_DATA_MISSING"
      }, 400);
    }
    const admin = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false
      }
    });
    // 1. Retrouver la tentative.
    // Priorité à l'identifiant SebGo transmis dans les métadonnées signées.
    let attempt = null;
    let attemptLookupError = null;
    if (directAttemptId) {
      const lookup = await admin.from("paxity_payment_attempts").select("id, escrow_id, payment_token, session_id, status, provider_transaction_id").eq("id", directAttemptId).maybeSingle();
      attempt = lookup.data;
      attemptLookupError = lookup.error;
    }
    // Compatibilité avec l'ancien flux Checkout.
    if (!attempt && !attemptLookupError && sessionId) {
      const lookup = await admin.from("paxity_payment_attempts").select("id, escrow_id, payment_token, session_id, status, provider_transaction_id").eq("session_id", sessionId).maybeSingle();
      attempt = lookup.data;
      attemptLookupError = lookup.error;
    }
    if (attemptLookupError) {
      console.error("Webhook attempt lookup failed:", attemptLookupError.code);
      return json({
        error: "ATTEMPT_LOOKUP_FAILED"
      }, 500);
    }
    if (!attempt) {
      // Le fournisseur peut réessayer lorsque la tentative est inconnue.
      return json({
        error: "PAYMENT_ATTEMPT_NOT_FOUND"
      }, 500);
    }
    // Si les métadonnées contiennent un jeton, il doit correspondre exactement
    // au jeton enregistré. Le jeton en base reste la valeur transmise au RPC.
    if (directPaymentToken && directPaymentToken !== attempt.payment_token) {
      console.error("Webhook payment token does not match the attempt.");
      return json({
        error: "PAYMENT_TOKEN_MISMATCH"
      }, 409);
    }
    // Un session_id reçu doit également correspondre à la session enregistrée.
    if (sessionId && attempt.session_id && sessionId !== attempt.session_id) {
      console.error("Webhook session_id does not match the attempt.");
      return json({
        error: "PAYMENT_SESSION_MISMATCH"
      }, 409);
    }
    // 2. Préparer les données fournies par Paxity.
    // La fonction SQL relit et verrouille la facture et la transaction.
    // Le webhook ne fait aucune écriture financière directe.
    let providerAmount = null;
    let providerCurrency = null;
    let providerTransactionId = null;
    if (isSucceeded) {
      providerAmount = getProviderAmount(data);
      providerCurrency = getProviderCurrency(data);
      if (providerAmount === null || providerCurrency === null) {
        console.error("Success event does not contain verifiable amount/currency.");
        return json({
          error: "PAYMENT_AMOUNT_OR_CURRENCY_MISSING"
        }, 500);
      }
      if (![
        "XOF",
        "XAF"
      ].includes(providerCurrency)) {
        console.error("Unsupported provider currency.");
        return json({
          error: "UNSUPPORTED_PROVIDER_CURRENCY"
        }, 409);
      }
      // L'identifiant fournisseur est facultatif ; s'il est présent,
      // il est normalisé et contrôlé avant son envoi à PostgreSQL.
      providerTransactionId = getProviderTransactionId(data);
    }
    const eventStatus = isSucceeded ? "SUCCEEDED" : isExpired ? "EXPIRED" : "FAILED";
    // 3. Confirmer l'événement dans une seule transaction PostgreSQL.
    const { data: atomicResult, error: atomicError } = await admin.rpc("process_paxity_webhook_atomic", {
      p_attempt_id: attempt.id,
      p_session_id: sessionId ?? attempt.session_id ?? null,
      p_payment_token: attempt.payment_token,
      p_event_status: eventStatus,
      p_provider_amount: providerAmount,
      p_provider_currency: providerCurrency,
      p_provider_transaction_id: providerTransactionId
    });
    if (atomicError) {
      console.error("Atomic Paxity webhook processing failed:", atomicError.code);
      return json({
        error: "PAYMENT_CONFIRMATION_PROCESSING_FAILED"
      }, 500);
    }
    if (!isObject(atomicResult)) {
      console.error("Atomic RPC returned an invalid result.");
      return json({
        error: "INVALID_PAYMENT_PROCESSING_RESULT"
      }, 500);
    }
    return json(atomicResult);
  } catch (error) {
    console.error("Unexpected Paxity webhook error:", error);
    return json({
      error: "INTERNAL_SERVER_ERROR"
    }, 500);
  }
});
