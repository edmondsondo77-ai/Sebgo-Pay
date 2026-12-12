export interface QrPaymentRequest {
  merchantId: string;
  amount: number;
  currency: "XOF" | "XAF";
  requestId: string;
}

const UUID_PATTERN =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

export function parseQrPaymentRequest(
  value: unknown,
): QrPaymentRequest | null {
  if (
    typeof value !== "object" ||
    value === null ||
    Array.isArray(value)
  ) {
    return null;
  }

  const body = value as Record<string, unknown>;

  const merchantId = typeof body.merchant_id === "string"
    ? body.merchant_id.trim()
    : "";

  const requestId = typeof body.request_id === "string"
    ? body.request_id.trim()
    : "";

  const amount = body.amount;

  const currency = typeof body.currency === "string"
    ? body.currency.trim().toUpperCase()
    : "XOF";

  if (!UUID_PATTERN.test(merchantId) || !UUID_PATTERN.test(requestId)) {
    return null;
  }

  if (
    typeof amount !== "number" ||
    !Number.isSafeInteger(amount) ||
    amount <= 0 ||
    amount > 1_000_000_000
  ) {
    return null;
  }

  if (currency !== "XOF" && currency !== "XAF") {
    return null;
  }

  return { merchantId, amount, currency, requestId };
}
