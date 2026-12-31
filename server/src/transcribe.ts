import type { PfadConfig } from "./config.js";

export interface TranscriptionResult {
  text: string;
  confidence?: number;
  durationSeconds?: number;
  provider: "deepgram";
}

interface DeepgramResponse {
  metadata?: {
    duration?: number;
  };
  results?: {
    channels?: Array<{
      alternatives?: Array<{
        transcript?: string;
        confidence?: number;
      }>;
    }>;
  };
  err_code?: string;
  err_msg?: string;
  error?: string;
}

export async function transcribeWithDeepgram(
  audioBytes: Uint8Array,
  contentType: string,
  config: PfadConfig,
): Promise<TranscriptionResult> {
  const endpoint = `${config.deepgramBaseUrl}/v1/listen?model=nova-3&smart_format=true&punctuate=true`;

  const response = await fetch(endpoint, {
    method: "POST",
    headers: {
      Authorization: `Token ${config.deepgramApiKey}`,
      "Content-Type": contentType || "audio/wav",
      Accept: "application/json",
    },
    body: Buffer.from(audioBytes),
  });

  const rawText = await response.text();

  if (!response.ok) {
    let hint = "";
    if (response.status === 401 || response.status === 403) {
      hint =
        ` — Check that the Deepgram connector is allowed for sprite '${config.spriteName}' at ` +
        `https://fly.io/dashboard/christian-670/sprites/connectors/${config.deepgramConnectorId}`;
    }
    throw new Error(`Deepgram gateway returned HTTP ${response.status}: ${rawText.slice(0, 300)}${hint}`);
  }

  const parsed = JSON.parse(rawText) as DeepgramResponse;
  const alt = parsed.results?.channels?.[0]?.alternatives?.[0];
  const transcript = (alt?.transcript || "").trim();

  return {
    text: transcript,
    confidence: alt?.confidence,
    durationSeconds: parsed.metadata?.duration,
    provider: "deepgram",
  };
}
