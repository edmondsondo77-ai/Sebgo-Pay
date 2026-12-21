export const PUBLIC_ORIGIN = "https://sebgo-pay-web.pages.dev";
export const LOCAL_STAGING_ORIGIN = "http://localhost:7357";
export const STAGING_SUPABASE_URL = "https://hekiswqvcfkbnhbqrzzd.supabase.co";

const BASE_HEADERS = {
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type, x-supabase-api-version",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Max-Age": "86400",
  "Content-Type": "application/json",
  "Vary": "Origin",
};

export type CorsDecision = {
  allowed: boolean;
  headers: Headers;
};

export function resolveCors(
  origin: string | null,
  appEnv: string | undefined,
  supabaseUrl: string | undefined,
): CorsDecision {
  const headers = new Headers(BASE_HEADERS);

  if (!origin) {
    return { allowed: true, headers };
  }

  const isPublicOrigin = origin === PUBLIC_ORIGIN;

  const isLocalStagingOrigin = origin === LOCAL_STAGING_ORIGIN &&
    appEnv?.trim().toLowerCase() === "staging" &&
    supabaseUrl?.replace(/\/+$/, "") === STAGING_SUPABASE_URL;

  if (isPublicOrigin || isLocalStagingOrigin) {
    headers.set("Access-Control-Allow-Origin", origin);
    return { allowed: true, headers };
  }

  return { allowed: false, headers };
}
