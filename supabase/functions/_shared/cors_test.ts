import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import {
  LOCAL_STAGING_ORIGIN,
  PUBLIC_ORIGIN,
  resolveCors,
  STAGING_SUPABASE_URL,
} from "./cors.ts";

Deno.test("CORS autorise le site public", () => {
  const result = resolveCors(PUBLIC_ORIGIN, undefined, undefined);

  assertEquals(result.allowed, true);
  assertEquals(
    result.headers.get("Access-Control-Allow-Origin"),
    PUBLIC_ORIGIN,
  );
});

Deno.test("CORS autorise localhost sur le staging exact", () => {
  const result = resolveCors(
    LOCAL_STAGING_ORIGIN,
    "staging",
    STAGING_SUPABASE_URL,
  );

  assertEquals(result.allowed, true);
  assertEquals(
    result.headers.get("Access-Control-Allow-Origin"),
    LOCAL_STAGING_ORIGIN,
  );
});

Deno.test("CORS refuse localhost en production", () => {
  const result = resolveCors(
    LOCAL_STAGING_ORIGIN,
    "production",
    STAGING_SUPABASE_URL,
  );

  assertEquals(result.allowed, false);
  assertEquals(result.headers.has("Access-Control-Allow-Origin"), false);
});

Deno.test("CORS refuse localhost avec une URL Supabase différente", () => {
  const result = resolveCors(
    LOCAL_STAGING_ORIGIN,
    "staging",
    "https://autre-projet.supabase.co",
  );

  assertEquals(result.allowed, false);
});

Deno.test("CORS refuse une origine inconnue", () => {
  const result = resolveCors(
    "https://site-inconnu.example",
    "staging",
    STAGING_SUPABASE_URL,
  );

  assertEquals(result.allowed, false);
});

Deno.test("CORS conserve la compatibilité sans Origin", () => {
  const result = resolveCors(null, undefined, undefined);

  assertEquals(result.allowed, true);
  assertEquals(result.headers.has("Access-Control-Allow-Origin"), false);
});
