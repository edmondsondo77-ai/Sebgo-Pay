import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  createWebhookHandler,
  type SupabaseAdminClient,
} from "../_shared/paxity_webhook_handler.ts";

Deno.serve(
  createWebhookHandler({
    getEnv: (name) => Deno.env.get(name),
    createAdminClient: (url, key, options) =>
      createClient(url, key, options) as unknown as SupabaseAdminClient,
  }),
);
