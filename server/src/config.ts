import { execFile } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

export interface PfadConfig {
  port: number;
  host: string;
  dataDir: string;
  sqlitePath: string;
  artifactsDir: string;
  spriteName: string;
  openrouterBaseUrl: string;
  openrouterApiKey: string;
  modelId: string;
  deepgramBaseUrl: string;
  deepgramApiKey: string;
  openrouterConnectorId: string;
  deepgramConnectorId: string;
}

export interface ConnectorStatus {
  provider: string;
  id: string;
  status: "connected" | "restricted" | "unknown";
  baseUrl: string;
  reason?: string;
  manageUrl?: string;
}

export function loadConfig(): PfadConfig {
  const dataDir =
    process.env.PFAD_DATA_DIR ||
    (fs.existsSync("/home/sprite") ? "/home/sprite/pfad-data" : path.resolve(process.cwd(), ".pfad-data"));
  const artifactsDir = process.env.PFAD_ARTIFACTS_DIR || path.join(dataDir, "artifacts");
  const sqlitePath = process.env.PFAD_SQLITE_PATH || path.join(dataDir, "pfad.sqlite");

  const openrouterConnectorId = process.env.PFAD_OPENROUTER_CONNECTOR_ID || "oOCfmSfT8L6BnRPlLAeVpg";
  const deepgramConnectorId = process.env.PFAD_DEEPGRAM_CONNECTOR_ID || "MXEBmiW1xgK0TJrwOgD5_Q";

  const openrouterBaseUrl = (
    process.env.OPENROUTER_BASE_URL ||
    `http://sprite.internal/v1/gateway/openrouter/${openrouterConnectorId}/v1`
  ).replace(/\/+$/, "");

  const deepgramBaseUrl = (
    process.env.DEEPGRAM_BASE_URL ||
    `http://sprite.internal/v1/gateway/deepgram/${deepgramConnectorId}`
  ).replace(/\/+$/, "");

  fs.mkdirSync(dataDir, { recursive: true });
  fs.mkdirSync(artifactsDir, { recursive: true });

  return {
    port: Number(process.env.PORT || 8080),
    host: process.env.HOST || "0.0.0.0",
    dataDir,
    sqlitePath,
    artifactsDir,
    spriteName: process.env.SPRITE_NAME || "local",
    openrouterBaseUrl,
    openrouterApiKey: process.env.OPENROUTER_API_KEY || "sprites",
    modelId: process.env.PFAD_MODEL || "openai/gpt-6-luna",
    deepgramBaseUrl,
    deepgramApiKey: process.env.DEEPGRAM_API_KEY || "sprites",
    openrouterConnectorId,
    deepgramConnectorId,
  };
}

interface SpriteConnectorRecord {
  id?: string;
  provider?: string;
  access_reason?: string;
  manage_url?: string;
  gateway_base_url?: string;
  gateway_url?: string;
  base_url?: string;
  url?: string;
}

interface SpriteConnectorsList {
  connections?: SpriteConnectorRecord[];
  restricted?: SpriteConnectorRecord[];
}

export async function probeConnectors(config: PfadConfig): Promise<{
  openrouter: ConnectorStatus;
  deepgram: ConnectorStatus;
}> {
  const fallback = {
    openrouter: {
      provider: "openrouter",
      id: config.openrouterConnectorId,
      status: "unknown" as const,
      baseUrl: config.openrouterBaseUrl,
    },
    deepgram: {
      provider: "deepgram",
      id: config.deepgramConnectorId,
      status: "unknown" as const,
      baseUrl: config.deepgramBaseUrl,
    },
  };

  try {
    const { stdout } = await execFileAsync("sprite-env", ["connectors", "list"], {
      timeout: 5000,
      maxBuffer: 4 * 1024 * 1024,
    });
    const parsed = JSON.parse(stdout) as SpriteConnectorsList;
    const connections = parsed.connections ?? [];
    const restricted = parsed.restricted ?? [];

    const resolveOne = (
      provider: "openrouter" | "deepgram",
      id: string,
      defaultBaseUrl: string,
    ): ConnectorStatus => {
      const active = connections.find((c) => c.id === id || c.provider === provider);
      if (active) {
        return {
          provider,
          id: active.id || id,
          status: "connected",
          baseUrl: active.gateway_base_url || active.gateway_url || active.base_url || active.url || defaultBaseUrl,
          manageUrl: active.manage_url,
        };
      }
      const denied = restricted.find((c) => c.id === id || c.provider === provider);
      if (denied) {
        return {
          provider,
          id: denied.id || id,
          status: "restricted",
          baseUrl: defaultBaseUrl,
          reason: denied.access_reason || "Sprite access policy not configured",
          manageUrl: denied.manage_url,
        };
      }
      return {
        provider,
        id,
        status: "unknown",
        baseUrl: defaultBaseUrl,
      };
    };

    return {
      openrouter: resolveOne("openrouter", config.openrouterConnectorId, config.openrouterBaseUrl),
      deepgram: resolveOne("deepgram", config.deepgramConnectorId, config.deepgramBaseUrl),
    };
  } catch {
    return fallback;
  }
}
