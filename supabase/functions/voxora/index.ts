import { createClient } from "npm:@supabase/supabase-js@2";
import { GeminiProvider } from "./gemini.ts";
import { handle, readRepository } from "./handlers.ts";
import { SupabaseStore } from "./store.ts";
import { ApiError } from "./types.ts";

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const MAX_BODY_BYTES = 64_000;

const reply = (status: number, body: unknown) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "Content-Type": "application/json" },
  });

const db = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);
const ai = new GeminiProvider(
  Deno.env.get("GEMINI_API_KEY"),
  Deno.env.get("GEMINI_MODEL") || "gemini-3.1-flash-lite",
);
const dailyLimit = Number(Deno.env.get("DAILY_AI_LIMIT")) || 120;

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: CORS });
  try {
    if (request.method !== "POST") throw new ApiError(405, "method_not_allowed", "Use POST.");
    const token = request.headers.get("Authorization")?.replace(/^Bearer\s+/i, "") ?? "";
    const { data, error } = await db.auth.getUser(token);
    if (error || !data.user) throw new ApiError(401, "signed_out", "Sign in again to continue.");

    const raw = await request.text();
    if (raw.length > MAX_BODY_BYTES) throw new ApiError(413, "too_large", "That request is too large.");
    let payload: unknown;
    try {
      payload = JSON.parse(raw);
    } catch {
      throw new ApiError(400, "invalid_request", "The request was not valid JSON.");
    }
    return reply(200, await handle({
      userId: data.user.id,
      store: new SupabaseStore(db),
      ai,
      dailyLimit,
      now: () => new Date(),
      readRepository: (owner, name) => readRepository(owner, name, Deno.env.get("GITHUB_TOKEN")),
    }, payload));
  } catch (error) {
    if (error instanceof ApiError) {
      return reply(error.status, {
        error: { code: error.code, message: error.message, retryable: error.retryable },
      });
    }
    // Details stay in the function log; the caller gets a generic message.
    console.error("unhandled", error);
    return reply(500, {
      error: { code: "server_error", message: "Something went wrong. Try again.", retryable: true },
    });
  }
});
