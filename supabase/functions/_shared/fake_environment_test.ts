import {
  assertEquals,
  assertThrows,
} from "https://deno.land/std@0.224.0/assert/mod.ts";
import { assertFakeEnvironment } from "./fake_environment.ts";

function reader(values: Record<string, string>) {
  return (name: string) => values[name];
}

Deno.test("Garde-fou : accepte Supabase local via kong:8000", () => {
  const result = assertFakeEnvironment(reader({
    APP_ENV: "local",
    PAYMENT_PROVIDER: "FAKE",
    SUPABASE_URL: "http://kong:8000",
  }));

  assertEquals(result, "local");
});

Deno.test("Garde-fou : accepte le staging explicitement identifié", () => {
  const result = assertFakeEnvironment(reader({
    APP_ENV: "staging",
    PAYMENT_PROVIDER: "FAKE",
    SUPABASE_URL: "https://hekiswqvcfkbnhbqrzzd.supabase.co",
    DENO_DEPLOYMENT_ID: "hekiswqvcfkbnhbqrzzd_fake-payment-confirmation_1",
  }));

  assertEquals(result, "staging");
});

Deno.test("Garde-fou : refuse un identifiant de déploiement de production sur l'URL staging", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "staging",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "https://hekiswqvcfkbnhbqrzzd.supabase.co",
      DENO_DEPLOYMENT_ID: "ectruwhkrwnnzmpnyiue_fake-payment-confirmation_1",
    }))
  );
});

Deno.test("Garde-fou : refuse le projet de production", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "staging",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "https://ectruwhkrwnnzmpnyiue.supabase.co",
      DENO_DEPLOYMENT_ID: "production-deployment",
    }))
  );
});

Deno.test("Garde-fou : refuse un autre projet hébergé", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "staging",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "https://autre-projet.supabase.co",
      DENO_DEPLOYMENT_ID: "hekiswqvcfkbnhbqrzzd_fake-payment-confirmation_1",
    }))
  );
});

Deno.test("Garde-fou : refuse le déploiement en environnement local", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "local",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "http://kong:8000",
      DENO_DEPLOYMENT_ID: "unexpected-deployment",
    }))
  );
});

Deno.test("Garde-fou : refuse une URL locale déclarée comme staging", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "staging",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "http://kong:8000",
      DENO_DEPLOYMENT_ID: "hekiswqvcfkbnhbqrzzd_fake-payment-confirmation_1",
    }))
  );
});

Deno.test("Garde-fou : refuse la production même avec son URL exacte", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "production",
      PAYMENT_PROVIDER: "FAKE",
      SUPABASE_URL: "https://ectruwhkrwnnzmpnyiue.supabase.co",
      DENO_DEPLOYMENT_ID: "production-deployment",
    }))
  );
});

Deno.test("Garde-fou : refuse un fournisseur autre que Fake", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "local",
      PAYMENT_PROVIDER: "PAXITY",
      SUPABASE_URL: "http://kong:8000",
    }))
  );
});

Deno.test("Garde-fou : refuse une URL absente", () => {
  assertThrows(() =>
    assertFakeEnvironment(reader({
      APP_ENV: "local",
      PAYMENT_PROVIDER: "FAKE",
    }))
  );
});
