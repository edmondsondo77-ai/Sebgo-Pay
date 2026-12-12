import { PaxityPaymentProvider } from "./paxity_payment_provider.ts";

function assert(condition: boolean, message: string): void {
  if (!condition) throw new Error(message);
}

function withEnvironment(
  values: Record<string, string>,
  callback: () => void,
): void {
  const keys = Object.keys(values);
  const previous = new Map<string, string | undefined>();

  for (const key of keys) {
    previous.set(key, Deno.env.get(key));
    Deno.env.set(key, values[key]);
  }

  try {
    callback();
  } finally {
    for (const key of keys) {
      const oldValue = previous.get(key);
      if (oldValue === undefined) {
        Deno.env.delete(key);
      } else {
        Deno.env.set(key, oldValue);
      }
    }
  }
}

Deno.test("PaxityPaymentProvider - hôte officiel strictement autorisé", () => {
  withEnvironment({
    PAXITY_API_KEY: "TEST_ONLY_NOT_A_REAL_KEY",
    PAXITY_ORGANIZATION_ID: "test-organization",
    PAXITY_API_BASE_URL: "https://api-v2.paxity.io",
  }, () => {
    new PaxityPaymentProvider().validateConfiguration();
  });
});

Deno.test("PaxityPaymentProvider - refuse les URL non autorisées", () => {
  const invalidUrls = [
    "https://attacker.example",
    "https://api-v2.paxity.io.evil.example",
    "https://evil-api-v2.paxity.io",
    "http://api-v2.paxity.io",
    "https://user:password@api-v2.paxity.io",
    "https://api-v2.paxity.io:8443",
    "https://api-v2.paxity.io/v2",
    "https://api-v2.paxity.io?redirect=evil.example",
    "https://api-v2.paxity.io#fragment",
  ];

  withEnvironment({
    PAXITY_API_KEY: "TEST_ONLY_NOT_A_REAL_KEY",
    PAXITY_ORGANIZATION_ID: "test-organization",
  }, () => {
    for (const url of invalidUrls) {
      Deno.env.set("PAXITY_API_BASE_URL", url);

      let rejected = false;
      try {
        new PaxityPaymentProvider().validateConfiguration();
      } catch {
        rejected = true;
      }

      assert(rejected, `Cette URL aurait dû être refusée : ${url}`);
    }
  });
});
