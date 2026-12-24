import { type AiProvider, type AiRequest, ApiError } from "./types.ts";

const ENDPOINT = "https://generativelanguage.googleapis.com/v1beta/models";
const TIMEOUT_MS = 50_000;
const RETRY_DELAY_MS = 1_500;

function toBase64(bytes: Uint8Array): string {
  let binary = "";
  const chunk = 0x8000;
  for (let i = 0; i < bytes.length; i += chunk) {
    binary += String.fromCharCode(...bytes.subarray(i, i + chunk));
  }
  return btoa(binary);
}

export class GeminiProvider implements AiProvider {
  constructor(
    private readonly apiKey: string | undefined,
    readonly model: string,
    private readonly fetcher: typeof fetch = fetch,
    private readonly retryDelayMs = RETRY_DELAY_MS,
  ) {}

  async generateJson(request: AiRequest): Promise<unknown> {
    if (!this.apiKey) {
      throw new ApiError(503, "ai_not_configured", "The AI provider has not been set up yet.");
    }
    // Current request shape first; the older field names are a fallback for
    // models that have not adopted it.
    let response = await this.send(request, {
      responseFormat: { text: { mimeType: "application/json", schema: request.schema } },
    });
    if (response.status === 400) {
      console.warn("gemini_schema_fallback", (await response.text()).slice(0, 300));
      response = await this.send(request, {
        responseMimeType: "application/json",
        responseJsonSchema: request.schema,
      });
    }
    if (!response.ok) {
      console.error("gemini_error", response.status, (await response.text()).slice(0, 500));
      if (response.status === 429) {
        throw new ApiError(429, "ai_busy", "The AI service is at its limit. Try again shortly.", true);
      }
      throw new ApiError(502, "ai_failed", "The AI service could not respond. Try again.", true);
    }
    const body = await response.json();
    const text = (body?.candidates?.[0]?.content?.parts ?? [])
      .filter((part: { thought?: boolean }) => !part.thought)
      .map((part: { text?: string }) => part.text ?? "")
      .join("");
    try {
      return JSON.parse(text);
    } catch {
      console.error("gemini_invalid_json", body?.candidates?.[0]?.finishReason);
      throw new ApiError(502, "ai_invalid", "The AI service returned an unusable reply. Try again.", true);
    }
  }

  private async send(request: AiRequest, format: Record<string, unknown>): Promise<Response> {
    const parts: Record<string, unknown>[] = [];
    if (request.pdf) {
      parts.push({ inlineData: { mimeType: "application/pdf", data: toBase64(request.pdf) } });
    }
    parts.push({ text: request.prompt });
    const init = () => ({
      method: "POST",
      headers: { "Content-Type": "application/json", "x-goog-api-key": this.apiKey! },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: request.system }] },
        contents: [{ role: "user", parts }],
        generationConfig: { ...format },
      }),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    const url = `${ENDPOINT}/${this.model}:generateContent`;
    try {
      const first = await this.fetcher(url, init());
      if (first.status !== 503 && first.status !== 500) return first;
      await first.body?.cancel();
      await new Promise((resolve) => setTimeout(resolve, this.retryDelayMs));
      return await this.fetcher(url, init());
    } catch (error) {
      console.error("gemini_unreachable", String(error));
      throw new ApiError(504, "ai_timeout", "The AI service took too long. Try again.", true);
    }
  }
}
