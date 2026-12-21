import { assertEquals } from "https://deno.land/std@0.224.0/assert/mod.ts";
import { createPushInstallationHandler } from "./handler.ts";

function makeHandler(options: {
  userId?: string | null;
  registerResult?: boolean;
  unregisterResult?: boolean;
  unregisterAllResult?: number;
} = {}) {
  const calls = {
    register: 0,
    unregister: 0,
    unregisterAll: 0,
    userId: "",
    unlinkedCount: -1,
    fid: "",
    platform: "",
  };

  const handler = createPushInstallationHandler({
    getEnv: (name) =>
      name === "SUPABASE_URL"
        ? "https://hekiswqvcfkbnhbqrzzd.supabase.co"
        : name === "APP_ENV"
        ? "staging"
        : undefined,

    authenticate: async () =>
      options.userId === undefined
        ? "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa"
        : options.userId,

    register: async (fid, userId, platform) => {
      calls.register++;
      calls.fid = fid;
      calls.userId = userId;
      calls.platform = platform;
      return options.registerResult ?? true;
    },

    unregister: async (fid, userId) => {
      calls.unregister++;
      calls.fid = fid;
      calls.userId = userId;
      return options.unregisterResult ?? true;
    },

    unregisterAll: async (userId) => {
      calls.unregisterAll++;
      calls.userId = userId;
      calls.unlinkedCount = options.unregisterAllResult ?? 2;
      return calls.unlinkedCount;
    },
  });

  return { handler, calls };
}

function request(body: unknown, authorization = "Bearer valid-token") {
  return new Request("https://example.test/push-installation", {
    method: "POST",
    headers: {
      authorization,
      "content-type": "application/json",
    },
    body: JSON.stringify(body),
  });
}


Deno.test("Dissocie toutes les installations du compte authentifie", async () => {
  const { handler, calls } = makeHandler({ unregisterAllResult: 3 });

  const response = await handler(
    request({ operation: "unregister_all", user_id: "other-user" }),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.unregisterAll, 1);
  assertEquals(calls.userId, "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa");
  assertEquals(calls.unlinkedCount, 3);

  const body = await response.json();
  assertEquals(body.operation, "unregister_all");
  assertEquals(body.unlinked_count, 3);
});

Deno.test("Dissocie zero installation sans echouer", async () => {
  const { handler, calls } = makeHandler({ unregisterAllResult: 0 });

  const response = await handler(
    request({ operation: "unregister_all" }),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.unregisterAll, 1);
  assertEquals(calls.unlinkedCount, 0);
});

Deno.test("Refuse une requÃªte sans JWT", async () => {
  const { handler } = makeHandler();
  const response = await handler(
    request({ operation: "register", fid: "FID" }, ""),
  );
  assertEquals(response.status, 401);
});

Deno.test("Refuse une session invalide", async () => {
  const { handler } = makeHandler({ userId: null });
  const response = await handler(
    request({ operation: "register", fid: "FID" }),
  );
  assertEquals(response.status, 401);
});

Deno.test("Refuse un JSON invalide", async () => {
  const { handler } = makeHandler();
  const req = new Request("https://example.test", {
    method: "POST",
    headers: { authorization: "Bearer valid-token" },
    body: "{invalid",
  });
  const response = await handler(req);
  assertEquals(response.status, 400);
});

Deno.test("Refuse un FID vide", async () => {
  const { handler } = makeHandler();
  const response = await handler(request({ operation: "register", fid: " " }));
  assertEquals(response.status, 400);
});

Deno.test("Refuse une plateforme inconnue", async () => {
  const { handler } = makeHandler();
  const response = await handler(
    request({ operation: "register", fid: "fid-123", platform: "windows" }),
  );
  assertEquals(response.status, 400);
});

Deno.test("Enregistre le FID avec l'identitÃ© issue du JWT", async () => {
  const { handler, calls } = makeHandler();
  const response = await handler(
    request({ operation: "register", fid: "fid-123", platform: "android" }),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.register, 1);
  assertEquals(calls.userId, "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa");
  assertEquals(calls.platform, "android");
});

Deno.test("Refuse un FID dÃ©jÃ  associÃ© Ã  un autre compte", async () => {
  const { handler } = makeHandler({ registerResult: false });
  const response = await handler(
    request({ operation: "register", fid: "fid-123", platform: "ios" }),
  );
  assertEquals(response.status, 409);
});

Deno.test("Dissocie le FID du compte authentifiÃ©", async () => {
  const { handler, calls } = makeHandler();
  const response = await handler(
    request({ operation: "unregister", fid: "fid-123" }),
  );

  assertEquals(response.status, 200);
  assertEquals(calls.unregister, 1);
  assertEquals(calls.userId, "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa");
});

Deno.test("Ne dissocie pas une installation appartenant Ã  un autre compte", async () => {
  const { handler } = makeHandler({ unregisterResult: false });
  const response = await handler(
    request({ operation: "unregister", fid: "fid-123" }),
  );
  assertEquals(response.status, 404);
});

Deno.test("Refuse une mÃ©thode HTTP autre que POST", async () => {
  const { handler } = makeHandler();
  const response = await handler(
    new Request("https://example.test", { method: "GET" }),
  );
  assertEquals(response.status, 405);
});
