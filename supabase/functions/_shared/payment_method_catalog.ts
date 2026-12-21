// Catalogue regional des methodes de paiement SebGo Pay.
// Les identifiants internes ne sont pas des codes officiels
// de fournisseurs externes.

export type PaymentProviderName = "PAXITY" | "FAKE";

export type PaymentMethodRoute = "EXTERNAL" | "INTERNAL";

export type PaymentMethodConfig = {
  readonly country: string;
  readonly route: PaymentMethodRoute;
};

const SUPPORTED_COUNTRIES = [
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
] as const;

export const SUPPORTED_PAYMENT_COUNTRIES: readonly string[] =
  SUPPORTED_COUNTRIES;

const PAYMENT_METHODS: Readonly<Record<string, PaymentMethodConfig>> = {
  ORANGE_BF: { country: "BF", route: "EXTERNAL" },
  MOOV_BF: { country: "BF", route: "EXTERNAL" },
  TELECEL_BF: { country: "BF", route: "EXTERNAL" },

  WAVE_SN: { country: "SN", route: "EXTERNAL" },

  SOLDE_SEBGO: { country: "*", route: "INTERNAL" },
};

type PaxityMethodConfig = {
  country: string;
  providerMethod: string;
};

function isObject(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

export function getPaymentMethodConfig(
  paymentMethod: string,
): PaymentMethodConfig | null {
  return PAYMENT_METHODS[paymentMethod] ?? null;
}

export function isPaymentMethodAvailableInCountry(
  paymentMethod: string,
  countryCode: string,
): boolean {
  const config = getPaymentMethodConfig(paymentMethod);

  return config !== null &&
    (config.country === "*" || config.country === countryCode);
}

function loadPaxityMethodMap(
  getEnv: (name: string) => string | undefined,
): Record<string, PaxityMethodConfig> {
  const result: Record<string, PaxityMethodConfig> = {
    WAVE_SN: {
      country: "SN",
      providerMethod: "WAVE",
    },
  };

  const raw = getEnv("PAXITY_METHOD_MAP");

  if (!raw || !raw.trim()) return result;

  let parsed: unknown;

  try {
    parsed = JSON.parse(raw);
  } catch {
    throw new Error("PAXITY_METHOD_MAP must contain valid JSON.");
  }

  if (!isObject(parsed)) {
    throw new Error("PAXITY_METHOD_MAP must be a JSON object.");
  }

  for (const [key, value] of Object.entries(parsed)) {
    if (typeof value === "string" && value.trim()) {
      const country = key.split("_").pop()?.toUpperCase() ?? "";

      if (
        !SUPPORTED_COUNTRIES.includes(
          country as (typeof SUPPORTED_COUNTRIES)[number],
        )
      ) {
        throw new Error(`Unsupported country in PAXITY_METHOD_MAP: ${key}`);
      }

      result[key] = {
        country,
        providerMethod: value.trim(),
      };
      continue;
    }

    if (isObject(value)) {
      const provider = value.provider;
      const country = value.country;
      const providerMethod = value.providerMethod;

      if (
        (provider !== "PAXITY" && provider !== "SEBGO") ||
        typeof country !== "string" ||
        typeof providerMethod !== "string" ||
        !providerMethod.trim() ||
        (country !== "*" &&
          !SUPPORTED_COUNTRIES.includes(
            country as (typeof SUPPORTED_COUNTRIES)[number],
          ))
      ) {
        throw new Error(`Invalid payment method configuration: ${key}`);
      }

      // Compatibilite avec l'ancienne declaration du portefeuille interne.
      if (provider === "SEBGO") {
        if (
          key !== "SOLDE_SEBGO" ||
          country !== "*" ||
          providerMethod.trim() !== "INTERNAL_WALLET"
        ) {
          throw new Error(
            `Invalid internal payment method configuration: ${key}`,
          );
        }
        continue;
      }

      result[key] = {
        country,
        providerMethod: providerMethod.trim(),
      };
      continue;
    }

    throw new Error(`Invalid payment method configuration: ${key}`);
  }

  return result;
}

export function resolveProviderMethod(
  paymentMethod: string,
  provider: PaymentProviderName,
  getEnv: (name: string) => string | undefined = (name) => Deno.env.get(name),
): string | null {
  const config = getPaymentMethodConfig(paymentMethod);

  if (!config || config.route !== "EXTERNAL") return null;

  // Fake simule une methode SebGo Pay.
  // Il n'a pas besoin d'un code officiel de fournisseur externe.
  if (provider === "FAKE") return paymentMethod;

  const paxityMethods = loadPaxityMethodMap(getEnv);
  const mapping = paxityMethods[paymentMethod];

  if (!mapping) return null;

  if (mapping.country !== config.country) {
    throw new Error(`Invalid Paxity country mapping: ${paymentMethod}`);
  }

  return mapping.providerMethod;
}
