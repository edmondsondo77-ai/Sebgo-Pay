import { createInitiateEscrowPaymentHandler } from "./handler.ts";

Deno.serve(createInitiateEscrowPaymentHandler());
