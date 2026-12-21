import {
  getPaymentMethodConfig,
  isPaymentMethodAvailableInCountry,
  resolveProviderMethod,
  SUPPORTED_PAYMENT_COUNTRIES,
} from "./payment_method_catalog.ts";

import {
  assertEquals,
  assertThrows,
} from "https://deno.land/std@0.224.0/assert/mod.ts";

Deno.test("Le catalogue reconnait les 16 pays d'Afrique de l'Ouest", () => {
  assertEquals(SUPPORTED_PAYMENT_COUNTRIES.length, 16);

  for (
    const country of [
      "BJ",
      "BF",
      "CV",
      "CI",
      "GM",
      "GH",
      "GN",
      "GW",
      "LR",
      "ML",
      "MR",
      "NE",
      "NG",
      "SN",
      "SL",
      "TG",
    ]
  ) {
    if (!SUPPORTED_PAYMENT_COUNTRIES.includes(country)) {
      throw new Error(`Pays absent du catalogue : ${country}`);
    }
  }
});

Deno.test("Le catalogue declare les trois methodes BF", () => {
  assertEquals(getPaymentMethodConfig("ORANGE_BF")?.country, "BF");
  assertEquals(getPaymentMethodConfig("MOOV_BF")?.country, "BF");
  assertEquals(getPaymentMethodConfig("TELECEL_BF")?.country, "BF");
});

Deno.test("Wave reste declare pour le Senegal", () => {
  assertEquals(getPaymentMethodConfig("WAVE_SN")?.country, "SN");
});

Deno.test("Le solde SebGo reste un circuit interne", () => {
  assertEquals(getPaymentMethodConfig("SOLDE_SEBGO")?.route, "INTERNAL");
});

Deno.test("Une methode inconnue est refusee", () => {
  assertEquals(getPaymentMethodConfig("UNKNOWN_METHOD"), null);
});

Deno.test("Une methode BF est disponible au Burkina Faso", () => {
  assertEquals(
    isPaymentMethodAvailableInCountry("ORANGE_BF", "BF"),
    true,
  );
});

Deno.test("Une methode BF est refusee dans un autre pays", () => {
  assertEquals(
    isPaymentMethodAvailableInCountry("ORANGE_BF", "CI"),
    false,
  );
});

Deno.test("Le portefeuille interne reste disponible sans restriction de pays", () => {
  assertEquals(
    isPaymentMethodAvailableInCountry("SOLDE_SEBGO", "NG"),
    true,
  );
});

Deno.test("Fake resout les trois methodes BF sans code Paxity", () => {
  for (const method of ["ORANGE_BF", "MOOV_BF", "TELECEL_BF"]) {
    assertEquals(
      resolveProviderMethod(method, "FAKE", () => undefined),
      method,
    );
  }
});

Deno.test("Fake ne transforme pas le portefeuille interne en paiement externe", () => {
  assertEquals(
    resolveProviderMethod("SOLDE_SEBGO", "FAKE", () => undefined),
    null,
  );
});

Deno.test("Paxity conserve le code Wave historique", () => {
  assertEquals(
    resolveProviderMethod("WAVE_SN", "PAXITY", () => undefined),
    "WAVE",
  );
});

Deno.test("Paxity refuse une methode BF sans code fournisseur configure", () => {
  assertEquals(
    resolveProviderMethod("ORANGE_BF", "PAXITY", () => undefined),
    null,
  );
});

Deno.test("Paxity accepte une configuration courte explicite", () => {
  const getEnv = (name: string) =>
    name === "PAXITY_METHOD_MAP"
      ? JSON.stringify({ ORANGE_BF: "CONFIRMED_TEST_CODE" })
      : undefined;

  assertEquals(
    resolveProviderMethod("ORANGE_BF", "PAXITY", getEnv),
    "CONFIRMED_TEST_CODE",
  );
});

Deno.test("Paxity refuse une configuration associee au mauvais pays", () => {
  const getEnv = (name: string) =>
    name === "PAXITY_METHOD_MAP"
      ? JSON.stringify({
        ORANGE_BF: {
          provider: "PAXITY",
          country: "SN",
          providerMethod: "TEST_CODE",
        },
      })
      : undefined;

  assertThrows(
    () => resolveProviderMethod("ORANGE_BF", "PAXITY", getEnv),
    Error,
    "Invalid Paxity country mapping",
  );
});

Deno.test("Paxity refuse un JSON invalide", () => {
  const getEnv = (name: string) =>
    name === "PAXITY_METHOD_MAP" ? "{invalid" : undefined;

  assertThrows(
    () => resolveProviderMethod("WAVE_SN", "PAXITY", getEnv),
    Error,
    "valid JSON",
  );
});

Deno.test("La declaration historique du portefeuille interne reste acceptee", () => {
  const getEnv = (name: string) =>
    name === "PAXITY_METHOD_MAP"
      ? JSON.stringify({
        SOLDE_SEBGO: {
          provider: "SEBGO",
          country: "*",
          providerMethod: "INTERNAL_WALLET",
        },
      })
      : undefined;

  assertEquals(
    resolveProviderMethod("WAVE_SN", "PAXITY", getEnv),
    "WAVE",
  );
});
