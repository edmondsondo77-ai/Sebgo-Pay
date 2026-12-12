export function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export async function readBodyLimited(
  req: Request,
  maxBytes: number,
): Promise<string | null> {
  const contentLength = req.headers.get("content-length");
  if (contentLength && Number(contentLength) > maxBytes) return null;
  if (!req.body) return "";

  const reader = req.body.getReader();
  const chunks: Uint8Array[] = [];
  let totalBytes = 0;

  try {
    while (true) {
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

    for (const chunk of chunks) {
      result.set(chunk, offset);
      offset += chunk.byteLength;
    }

    return new TextDecoder("utf-8", { fatal: true }).decode(result);
  } finally {
    reader.releaseLock();
  }
}

function safeEqual(a: string, b: string): boolean {
  const encoder = new TextEncoder();
  const left = encoder.encode(a);
  const right = encoder.encode(b);

  if (left.length !== right.length) return false;

  let difference = 0;
  for (let i = 0; i < left.length; i++) {
    difference |= left[i] ^ right[i];
  }
  return difference === 0;
}

function bytesToHex(bytes: Uint8Array): string {
  return Array.from(bytes)
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

export async function hmacSha256Hex(
  secret: string,
  message: string,
): Promise<string> {
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );

  const signature = await crypto.subtle.sign(
    "HMAC",
    key,
    encoder.encode(message),
  );

  return bytesToHex(new Uint8Array(signature));
}

export async function verifySignature(
  rawBody: string,
  header: string | null,
  secret: string,
): Promise<boolean> {
  if (!header) return false;

  const parts: Record<string, string> = {};

  for (const item of header.split(",")) {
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

  if (timestamp.length === 13) {
    timestampSeconds = Math.floor(timestampSeconds / 1000);
  }

  const now = Math.floor(Date.now() / 1000);

  if (
    !Number.isFinite(timestampSeconds) ||
    Math.abs(now - timestampSeconds) > 300
  ) {
    return false;
  }

  const expectedSignature = await hmacSha256Hex(
    secret,
    `${timestamp}.${rawBody}`,
  );

  return safeEqual(
    expectedSignature.toLowerCase(),
    receivedSignature.toLowerCase(),
  );
}

export function getProviderAmount(
  data: Record<string, unknown>,
): number | null {
  const value = data.amount_minor ?? data.amount;

  if (typeof value !== "number" && typeof value !== "string") return null;
  if (typeof value === "string" && value.trim() === "") return null;

  const amount = Number(value);

  if (!Number.isSafeInteger(amount) || amount <= 0) return null;
  return amount;
}

export function getProviderCurrency(
  data: Record<string, unknown>,
): string | null {
  if (typeof data.currency !== "string") return null;

  const currency = data.currency.trim().toUpperCase();
  return currency || null;
}

export function getProviderTransactionId(
  data: Record<string, unknown>,
): string | null {
  const value = typeof data.payments_tx_id === "string"
    ? data.payments_tx_id
    : typeof data.transaction_id === "string"
    ? data.transaction_id
    : null;

  if (value === null) return null;

  const id = value.trim();

  if (!id || id.length > 200 || /[\u0000-\u001F\u007F]/.test(id)) {
    return null;
  }

  return id;
}

export function getMetadata(
  data: Record<string, unknown>,
): Record<string, unknown> {
  return isObject(data.metadata) ? data.metadata : {};
}

export function getNonEmptyString(value: unknown): string | null {
  if (typeof value !== "string") return null;

  const normalized = value.trim();

  if (
    !normalized ||
    normalized.length > 200 ||
    /[\u0000-\u001F\u007F]/.test(normalized)
  ) {
    return null;
  }

  return normalized;
}

export function getAttemptIdFromDirectPayload(
  data: Record<string, unknown>,
): string | null {
  const metadata = getMetadata(data);

  const directId = getNonEmptyString(metadata.sebgo_attempt_id) ??
    getNonEmptyString(data.sebgo_attempt_id);

  if (
    directId &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i
      .test(directId)
  ) {
    return directId;
  }

  const reference = getNonEmptyString(metadata.reference) ??
    getNonEmptyString(data.reference);

  if (reference) {
    const match = reference.match(
      /^SEBGO-([0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12})$/i,
    );

    if (match) return match[1];
  }

  return null;
}

export function getPaymentTokenFromDirectPayload(
  data: Record<string, unknown>,
): string | null {
  const metadata = getMetadata(data);

  return getNonEmptyString(metadata.sebgo_payment_token) ??
    getNonEmptyString(data.sebgo_payment_token);
}
