import { execFile } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { promisify } from "node:util";

const execFileAsync = promisify(execFile);

export type ModelProviderId = "openrouter" | "openai" | "anthropic";

export const MODEL_PROVIDER_IDS: readonly ModelProviderId[] = [
  "openrouter",
  "openai",
  "anthropic",
] as const;

export function isModelProviderId(value: unknown): value is ModelProviderId {
  return value === "openrouter" || value === "openai" || value === "anthropic";
}

export interface ProviderModelDefaults {
  plannerModel: string;
  agentModel: string;
}

export interface ProviderInfoDTO {
  id: ModelProviderId;
  name: string;
  available: boolean;
  status: "connected" | "restricted" | "unconfigured";
  plannerModel: string;
  agentModel: string;
  reason?: string;
  manageUrl?: string;
}

export interface PfadConfig {
  port: number;
  host: string;
  dataDir: string;
  sqlitePath: string;
  artifactsDir: string;
  screenshotsDir: string;
  spriteName: string;
  defaultProvider: ModelProviderId;
  providerModels: Record<ModelProviderId, ProviderModelDefaults>;
  openrouterBaseUrl: string;
  openrouterApiKey: string;
  hasExplicitOpenrouterApiKey: boolean;
  openaiBaseUrl: string;
  openaiApiKey: string;
  hasExplicitOpenaiApiKey: boolean;
  anthropicBaseUrl: string;
  anthropicApiKey: string;
  hasExplicitAnthropicApiKey: boolean;
  modelId: string;
  deepgramBaseUrl: string;
  deepgramApiKey: string;
  boxAccessToken: string;
  hasExplicitBoxToken: boolean;
  boxUploadBaseUrl: string;
  boxFolderId: string;
  openrouterConnectorId: string;
  openaiConnectorId: string;
  anthropicConnectorId: string;
  deepgramConnectorId: string;
  boxConnectorId: string;
}

export interface ConnectorStatus {
  provider: string;
  id: string;
  status: "connected" | "restricted" | "unknown";
  baseUrl: string;
  reason?: string;
  manageUrl?: string;
}

export interface ProbedConnectors {
  openrouter: ConnectorStatus;
  openai: ConnectorStatus;
  anthropic: ConnectorStatus;
  deepgram: ConnectorStatus;
  box: ConnectorStatus;
}

const PROVIDER_META: Record<
  ModelProviderId,
  { name: string; envVar: string; defaultBaseUrl: string }
> = {
  openrouter: {
    name: "OpenRouter",
    envVar: "OPENROUTER_API_KEY",
    defaultBaseUrl: "https://openrouter.ai/api/v1",
  },
  openai: {
    name: "OpenAI (GPT)",
    envVar: "OPENAI_API_KEY",
    defaultBaseUrl: "https://api.openai.com/v1",
  },
  anthropic: {
    name: "Anthropic (Claude)",
    envVar: "ANTHROPIC_API_KEY",
    defaultBaseUrl: "https://api.anthropic.com",
  },
};

export function isUsableSecret(value: string | undefined): boolean {
  const trimmed = (value ?? "").trim();
  if (!trimmed) return false;
  const lower = trimmed.toLowerCase();
  if (
    lower === "sprites" ||
    lower === "placeholder" ||
    lower === "changeme" ||
    lower === "none" ||
    lower === "null" ||
    lower === "undefined" ||
    lower === "test" ||
    lower === "example" ||
    lower.startsWith("your_") ||
    lower.startsWith("your-") ||
    lower.startsWith("<")
  ) {
    return false;
  }
  return true;
}

export function ensureV1BaseUrl(url: string): string {
  const trimmed = url.replace(/\/+$/, "");
  if (!trimmed) return trimmed;
  return trimmed.endsWith("/v1") ? trimmed : `${trimmed}/v1`;
}

export function stripTrailingSlash(url: string): string {
  return url.replace(/\/+$/, "");
}

export function loadConfig(): PfadConfig {
  const dataDir =
    process.env.PFAD_DATA_DIR ||
    (fs.existsSync("/home/sprite")
      ? "/home/sprite/pfad-data"
      : path.resolve(process.cwd(), ".pfad-data"));
  const artifactsDir = process.env.PFAD_ARTIFACTS_DIR || path.join(dataDir, "artifacts");
  const screenshotsDir = process.env.PFAD_SCREENSHOTS_DIR || path.join(dataDir, "screenshots");
  const sqlitePath = process.env.PFAD_SQLITE_PATH || path.join(dataDir, "pfad.sqlite");

  const openrouterConnectorId = process.env.PFAD_OPENROUTER_CONNECTOR_ID || "";
  const openaiConnectorId = process.env.PFAD_OPENAI_CONNECTOR_ID || "";
  const anthropicConnectorId = process.env.PFAD_ANTHROPIC_CONNECTOR_ID || "";
  const deepgramConnectorId = process.env.PFAD_DEEPGRAM_CONNECTOR_ID || "";
  const boxConnectorId = process.env.PFAD_BOX_CONNECTOR_ID || "";

  const openrouterBaseUrl = stripTrailingSlash(
    process.env.OPENROUTER_BASE_URL ||
      (openrouterConnectorId
        ? `http://sprite.internal/v1/gateway/openrouter/${openrouterConnectorId}/v1`
        : ""),
  );

  const openaiBaseUrl = stripTrailingSlash(
    process.env.OPENAI_BASE_URL ||
      (openaiConnectorId
        ? `http://sprite.internal/v1/gateway/openai/${openaiConnectorId}/v1`
        : "https://api.openai.com/v1"),
  );

  const anthropicBaseUrl = stripTrailingSlash(
    process.env.ANTHROPIC_BASE_URL ||
      (anthropicConnectorId
        ? `http://sprite.internal/v1/gateway/anthropic/${anthropicConnectorId}`
        : "https://api.anthropic.com"),
  );

  const deepgramBaseUrl = stripTrailingSlash(
    process.env.DEEPGRAM_BASE_URL ||
      (deepgramConnectorId
        ? `http://sprite.internal/v1/gateway/deepgram/${deepgramConnectorId}`
        : ""),
  );

  const providerModels: Record<ModelProviderId, ProviderModelDefaults> = {
    openrouter: {
      plannerModel: process.env.PFAD_OPENROUTER_PLANNER_MODEL || "openai/gpt-6.2-sol",
      agentModel:
        process.env.PFAD_OPENROUTER_AGENT_MODEL || process.env.PFAD_MODEL || "openai/gpt-6-luna",
    },
    openai: {
      plannerModel: process.env.PFAD_OPENAI_PLANNER_MODEL || "gpt-6.2-sol",
      agentModel: process.env.PFAD_OPENAI_AGENT_MODEL || "gpt-6-luna",
    },
    anthropic: {
      plannerModel: process.env.PFAD_ANTHROPIC_PLANNER_MODEL || "claude-opus-5-6",
      agentModel: process.env.PFAD_ANTHROPIC_AGENT_MODEL || "claude-haiku-5-5",
    },
  };

  const defaultProvider: ModelProviderId = isModelProviderId(process.env.PFAD_PROVIDER)
    ? process.env.PFAD_PROVIDER
    : "openrouter";

  const hasExplicitOpenrouterApiKey = isUsableSecret(process.env.OPENROUTER_API_KEY);
  const hasExplicitOpenaiApiKey = isUsableSecret(process.env.OPENAI_API_KEY);
  const hasExplicitAnthropicApiKey = isUsableSecret(process.env.ANTHROPIC_API_KEY);
  const hasExplicitBoxToken = isUsableSecret(process.env.BOX_ACCESS_TOKEN);

  fs.mkdirSync(dataDir, { recursive: true });
  fs.mkdirSync(artifactsDir, { recursive: true });
  fs.mkdirSync(screenshotsDir, { recursive: true });

  return {
    port: Number(process.env.PORT || 8080),
    host: process.env.HOST || "0.0.0.0",
    dataDir,
    sqlitePath,
    artifactsDir,
    screenshotsDir,
    spriteName: process.env.SPRITE_NAME || "local",
    defaultProvider,
    providerModels,
    openrouterBaseUrl,
    openrouterApiKey: process.env.OPENROUTER_API_KEY || "sprites",
    hasExplicitOpenrouterApiKey,
    openaiBaseUrl,
    openaiApiKey: process.env.OPENAI_API_KEY || "",
    hasExplicitOpenaiApiKey,
    anthropicBaseUrl,
    anthropicApiKey: process.env.ANTHROPIC_API_KEY || "",
    hasExplicitAnthropicApiKey,
    modelId: providerModels[defaultProvider].agentModel,
    deepgramBaseUrl,
    deepgramApiKey: process.env.DEEPGRAM_API_KEY || "sprites",
    boxAccessToken: process.env.BOX_ACCESS_TOKEN || "",
    hasExplicitBoxToken,
    boxUploadBaseUrl: stripTrailingSlash(process.env.BOX_UPLOAD_BASE_URL || ""),
    boxFolderId: process.env.PFAD_BOX_FOLDER_ID || "0",
    openrouterConnectorId,
    openaiConnectorId,
    anthropicConnectorId,
    deepgramConnectorId,
    boxConnectorId,
  };
}

interface SpriteConnectorRecord {
  id?: string;
  provider?: string;
  name?: string;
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

function matchesConnector(
  record: SpriteConnectorRecord,
  provider: string,
  configuredId: string,
): boolean {
  if (configuredId && record.id === configuredId) return true;
  const recProvider = (record.provider || "").toLowerCase();
  const recName = (record.name || "").toLowerCase();
  return recProvider === provider || recName === provider;
}

export async function probeConnectors(config: PfadConfig): Promise<ProbedConnectors> {
  const fallback: ProbedConnectors = {
    openrouter: {
      provider: "openrouter",
      id: config.openrouterConnectorId,
      status: "unknown",
      baseUrl: config.openrouterBaseUrl,
    },
    openai: {
      provider: "openai",
      id: config.openaiConnectorId,
      status: "unknown",
      baseUrl: config.openaiBaseUrl,
    },
    anthropic: {
      provider: "anthropic",
      id: config.anthropicConnectorId,
      status: "unknown",
      baseUrl: config.anthropicBaseUrl,
    },
    deepgram: {
      provider: "deepgram",
      id: config.deepgramConnectorId,
      status: "unknown",
      baseUrl: config.deepgramBaseUrl,
    },
    box: {
      provider: "box",
      id: config.boxConnectorId,
      status: "unknown",
      baseUrl: config.boxUploadBaseUrl,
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
      provider: keyof ProbedConnectors,
      id: string,
      defaultBaseUrl: string,
      appendV1: boolean,
    ): ConnectorStatus => {
      const active = connections.find((c) => matchesConnector(c, provider, id));
      if (active) {
        const synthesizedGateway = active.id
          ? `http://sprite.internal/v1/gateway/${provider}/${active.id}`
          : "";
        const rawUrl =
          active.gateway_base_url ||
          active.gateway_url ||
          active.base_url ||
          active.url ||
          synthesizedGateway ||
          defaultBaseUrl;
        const normalizedUrl = rawUrl
          ? appendV1
            ? ensureV1BaseUrl(rawUrl)
            : stripTrailingSlash(rawUrl)
          : defaultBaseUrl;
        return {
          provider,
          id: active.id || id,
          status: "connected",
          baseUrl: normalizedUrl,
          manageUrl: active.manage_url,
        };
      }
      const denied = restricted.find((c) => matchesConnector(c, provider, id));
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
      openrouter: resolveOne(
        "openrouter",
        config.openrouterConnectorId,
        config.openrouterBaseUrl,
        true,
      ),
      openai: resolveOne("openai", config.openaiConnectorId, config.openaiBaseUrl, true),
      anthropic: resolveOne(
        "anthropic",
        config.anthropicConnectorId,
        config.anthropicBaseUrl,
        false,
      ),
      deepgram: resolveOne(
        "deepgram",
        config.deepgramConnectorId,
        config.deepgramBaseUrl,
        false,
      ),
      box: resolveOne("box", config.boxConnectorId, config.boxUploadBaseUrl, false),
    };
  } catch {
    return fallback;
  }
}

export function buildProvidersInfo(
  config: PfadConfig,
  connectors: ProbedConnectors,
): ProviderInfoDTO[] {
  const hasExplicitKey: Record<ModelProviderId, boolean> = {
    openrouter: config.hasExplicitOpenrouterApiKey,
    openai: config.hasExplicitOpenaiApiKey,
    anthropic: config.hasExplicitAnthropicApiKey,
  };

  return MODEL_PROVIDER_IDS.map((id) => {
    const meta = PROVIDER_META[id];
    const conn = connectors[id];
    const defaults = config.providerModels[id];

    if (conn.status === "connected") {
      return {
        id,
        name: meta.name,
        available: true,
        status: "connected",
        plannerModel: defaults.plannerModel,
        agentModel: defaults.agentModel,
        ...(conn.manageUrl ? { manageUrl: conn.manageUrl } : {}),
      };
    }

    if (hasExplicitKey[id]) {
      return {
        id,
        name: meta.name,
        available: true,
        status: "connected",
        plannerModel: defaults.plannerModel,
        agentModel: defaults.agentModel,
      };
    }

    if (conn.status === "restricted") {
      return {
        id,
        name: meta.name,
        available: false,
        status: "restricted",
        plannerModel: defaults.plannerModel,
        agentModel: defaults.agentModel,
        reason: conn.reason
          ? `Grant Sprite access to ${meta.name} in Fly.io (${conn.reason}).`
          : `Grant Sprite access to ${meta.name} in Fly.io.`,
        ...(conn.manageUrl ? { manageUrl: conn.manageUrl } : {}),
      };
    }

    return {
      id,
      name: meta.name,
      available: false,
      status: "unconfigured",
      plannerModel: defaults.plannerModel,
      agentModel: defaults.agentModel,
      reason: `${meta.name} is not configured on this Sprite. Add the ${meta.name} connector or ${meta.envVar} secret in Fly.io.`,
      ...(conn.manageUrl ? { manageUrl: conn.manageUrl } : {}),
    };
  });
}

export async function probeProviders(
  config: PfadConfig,
  preProbed?: ProbedConnectors,
): Promise<{ connectors: ProbedConnectors; providers: ProviderInfoDTO[] }> {
  const connectors = preProbed ?? (await probeConnectors(config));
  const providers = buildProvidersInfo(config, connectors);
  return { connectors, providers };
}

export function resolveProviderRuntimeAuth(
  providerId: ModelProviderId,
  config: PfadConfig,
  connectors: ProbedConnectors,
): { apiKey: string; baseUrl: string; source: string } | undefined {
  const conn = connectors[providerId];

  if (providerId === "openrouter") {
    if (conn.status === "connected") {
      return {
        apiKey: config.hasExplicitOpenrouterApiKey ? config.openrouterApiKey : "sprites",
        baseUrl: ensureV1BaseUrl(conn.baseUrl || config.openrouterBaseUrl),
        source: "sprites-connector",
      };
    }
    if (config.hasExplicitOpenrouterApiKey) {
      const baseUrl = process.env.OPENROUTER_BASE_URL
        ? ensureV1BaseUrl(process.env.OPENROUTER_BASE_URL)
        : PROVIDER_META.openrouter.defaultBaseUrl;
      return {
        apiKey: config.openrouterApiKey,
        baseUrl,
        source: "OPENROUTER_API_KEY",
      };
    }
    // Preserve fallback when running against an explicitly configured gateway URL
    if (config.openrouterBaseUrl) {
      return {
        apiKey: config.openrouterApiKey || "sprites",
        baseUrl: ensureV1BaseUrl(config.openrouterBaseUrl),
        source: "sprites-connector-default",
      };
    }
    return undefined;
  }

  if (providerId === "openai") {
    if (conn.status === "connected") {
      return {
        apiKey: config.hasExplicitOpenaiApiKey ? config.openaiApiKey : "sprites",
        baseUrl: ensureV1BaseUrl(conn.baseUrl || config.openaiBaseUrl),
        source: "sprites-connector",
      };
    }
    if (config.hasExplicitOpenaiApiKey) {
      return {
        apiKey: config.openaiApiKey,
        baseUrl: ensureV1BaseUrl(
          process.env.OPENAI_BASE_URL || PROVIDER_META.openai.defaultBaseUrl,
        ),
        source: "OPENAI_API_KEY",
      };
    }
    return undefined;
  }

  if (providerId === "anthropic") {
    if (conn.status === "connected") {
      return {
        apiKey: config.hasExplicitAnthropicApiKey ? config.anthropicApiKey : "sprites",
        baseUrl: stripTrailingSlash(conn.baseUrl || config.anthropicBaseUrl),
        source: "sprites-connector",
      };
    }
    if (config.hasExplicitAnthropicApiKey) {
      return {
        apiKey: config.anthropicApiKey,
        baseUrl: stripTrailingSlash(
          process.env.ANTHROPIC_BASE_URL || PROVIDER_META.anthropic.defaultBaseUrl,
        ),
        source: "ANTHROPIC_API_KEY",
      };
    }
    return undefined;
  }

  return undefined;
}
