import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { parseQrPaymentRequest } from "./qr_payment_validation.ts";

const merchantId = "123e4567-e89b-42d3-a456-426614174000";
const requestId = "223e4567-e89b-42d3-a456-426614174000";

Deno.test("accepts a valid XOF QR payment request", () => {
  assertEquals(
    parseQrPaymentRequest({
      merchant_id: merchantId,
      amount: 2500,
      request_id: requestId,
      currency: "XOF",
    }),
    { merchantId, amount: 2500, currency: "XOF", requestId },
  );
});

Deno.test("defaults currency to XOF", () => {
  assertEquals(
    parseQrPaymentRequest({
      merchant_id: merchantId,
      amount: 1000,
      request_id: requestId,
    })?.currency,
    "XOF",
  );
});

Deno.test("rejects invalid UUID", () => {
  assertEquals(
    parseQrPaymentRequest({
      merchant_id: "invalid",
      amount: 1000,
      request_id: requestId,
    }),
    null,
  );
});

Deno.test("rejects invalid amounts", () => {
  for (const amount of [0, -1, 1.5, 1_000_000_001, Number.NaN]) {
    assertEquals(
      parseQrPaymentRequest({
        merchant_id: merchantId,
        amount,
        request_id: requestId,
      }),
      null,
    );
  }
});

Deno.test("rejects unsupported currency", () => {
  assertEquals(
    parseQrPaymentRequest({
      merchant_id: merchantId,
      amount: 1000,
      request_id: requestId,
      currency: "EUR",
    }),
    null,
  );
});

Deno.test("rejects null and array bodies", () => {
  assertEquals(parseQrPaymentRequest(null), null);
  assertEquals(parseQrPaymentRequest([]), null);
});
