import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  createFakePaymentConfirmationHandler,
} from "../_shared/fake_payment_confirmation.ts";

const handler = createFakePaymentConfirmationHandler({
  getEnv: (name) => Deno.env.get(name),

  async confirm(attemptId, providerTransactionId) {
    const url = Deno.env.get("SUPABASE_URL");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!url || !serviceRoleKey) {
      return {
        data: null,
        error: new Error("Supabase service configuration missing"),
      };
    }

    const admin = createClient(url, serviceRoleKey, {
      auth: {
        autoRefreshToken: false,
        persistSession: false,
      },
    });

    return await admin.rpc("confirm_fake_payment_atomic", {
      p_attempt_id: attemptId,
      p_provider_transaction_id: providerTransactionId,
    });
  },
});

Deno.serve(handler);
