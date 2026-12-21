export type FakeEnvironmentReader = (
  name: string,
) => string | undefined;

const STAGING_PROJECT_REF = "hekiswqvcfkbnhbqrzzd";
const STAGING_PROJECT_HOST = `${STAGING_PROJECT_REF}.supabase.co`;

function readValue(
  getEnv: FakeEnvironmentReader,
  name: string,
): string {
  return (getEnv(name) ?? "").trim();
}

function parseSupabaseUrl(rawUrl: string): URL {
  if (!rawUrl) {
    throw new Error("SUPABASE_URL is required for FAKE provider.");
  }

  try {
    return new URL(rawUrl);
  } catch {
    throw new Error("SUPABASE_URL is invalid for FAKE provider.");
  }
}

function hasCleanUrl(url: URL): boolean {
  return (
    url.username === "" &&
    url.password === "" &&
    url.search === "" &&
    url.hash === "" &&
    (url.pathname === "" || url.pathname === "/")
  );
}

function isLocalUrl(url: URL): boolean {
  if (url.protocol !== "http:" || !hasCleanUrl(url)) {
    return false;
  }

  if (url.hostname === "kong") {
    return url.port === "8000";
  }

  const localHosts = new Set([
    "localhost",
    "127.0.0.1",
    "[::1]",
  ]);

  return localHosts.has(url.hostname) && url.port === "54321";
}

function isStagingUrl(url: URL): boolean {
  return (
    url.protocol === "https:" &&
    url.hostname === STAGING_PROJECT_HOST &&
    url.port === "" &&
    hasCleanUrl(url)
  );
}

export function assertFakeEnvironment(
  getEnv: FakeEnvironmentReader,
): "local" | "staging" {
  const appEnvironment = readValue(getEnv, "APP_ENV").toLowerCase();
  const selectedProvider = readValue(
    getEnv,
    "PAYMENT_PROVIDER",
  ).toUpperCase();
  const deploymentId = readValue(getEnv, "DENO_DEPLOYMENT_ID");
  const supabaseUrl = parseSupabaseUrl(
    readValue(getEnv, "SUPABASE_URL"),
  );

  if (selectedProvider !== "FAKE") {
    throw new Error("FAKE provider is not the selected payment provider.");
  }

  if (
    appEnvironment === "local" ||
    appEnvironment === "development"
  ) {
    if (deploymentId !== "" || !isLocalUrl(supabaseUrl)) {
      throw new Error(
        "FAKE provider requires an undeployed local Supabase environment.",
      );
    }

    return "local";
  }

  if (appEnvironment === "staging") {
    const expectedDeploymentPrefix = `${STAGING_PROJECT_REF}_`;

    if (
      !deploymentId.startsWith(expectedDeploymentPrefix) ||
      deploymentId.length === expectedDeploymentPrefix.length ||
      !isStagingUrl(supabaseUrl)
    ) {
      throw new Error(
        "FAKE provider requires the explicitly approved staging project.",
      );
    }

    return "staging";
  }

  throw new Error(
    "FAKE provider is disabled outside approved local/staging environments.",
  );
}
