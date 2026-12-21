import { createPushInstallationHandler } from "./handler.ts";

Deno.serve(createPushInstallationHandler());
