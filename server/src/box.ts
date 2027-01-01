import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import { probeConnectors, stripTrailingSlash, type PfadConfig } from "./config.js";
import { sanitizeArtifactName, type TaskScreenshotDTO } from "./state.js";

export interface SaveScreenshotInput {
  questId: string;
  bytes: Uint8Array;
  mimeType: string;
  filename?: string;
  caption?: string;
}

export interface SaveScreenshotResult {
  screenshot: TaskScreenshotDTO;
  boxUploaded: boolean;
  boxWarning?: string;
}

interface BoxUploadResponse {
  entries?: Array<{
    id?: string;
    name?: string;
    shared_link?: {
      url?: string;
    };
  }>;
  message?: string;
  code?: string;
}

function extensionForImage(mimeType: string, filename?: string): string {
  const normalizedMime = mimeType.toLowerCase().split(";")[0].trim();
  switch (normalizedMime) {
    case "image/png":
      return ".png";
    case "image/jpeg":
    case "image/jpg":
      return ".jpg";
    case "image/webp":
      return ".webp";
    case "image/heic":
    case "image/heif":
      return ".heic";
    case "image/gif":
      return ".gif";
    default: {
      if (filename) {
        const ext = path.extname(filename).toLowerCase();
        if ([".png", ".jpg", ".jpeg", ".webp", ".heic", ".gif"].includes(ext)) {
          return ext === ".jpeg" ? ".jpg" : ext;
        }
      }
      return ".png";
    }
  }
}

function buildSafeScreenshotFilename(
  questId: string,
  mimeType: string,
  originalFilename?: string,
): string {
  const ext = extensionForImage(mimeType, originalFilename);
  const safeQuest = questId.replace(/[^a-zA-Z0-9_-]/g, "").slice(0, 24) || "quest";
  const shortId = crypto.randomUUID().slice(0, 8);
  const timestamp = Date.now();

  if (originalFilename) {
    const baseWithoutExt = path
      .basename(originalFilename, path.extname(originalFilename))
      .replace(/[^a-zA-Z0-9._-]/g, "-")
      .replace(/-+/g, "-")
      .replace(/^-|-$/g, "")
      .slice(0, 32);
    if (baseWithoutExt) {
      return sanitizeArtifactName(`${safeQuest}-${baseWithoutExt}-${timestamp}-${shortId}${ext}`);
    }
  }

  return sanitizeArtifactName(`${safeQuest}-${timestamp}-${shortId}${ext}`);
}

function buildBoxUploadUrl(baseUrl: string): string {
  const trimmed = stripTrailingSlash(baseUrl);
  if (trimmed.endsWith("/files/content")) {
    return trimmed;
  }
  if (trimmed.endsWith("/api/2.0")) {
    return `${trimmed}/files/content`;
  }
  return `${trimmed}/api/2.0/files/content`;
}

export async function saveQuestScreenshot(
  config: PfadConfig,
  input: SaveScreenshotInput,
): Promise<SaveScreenshotResult> {
  const uploadedAt = new Date().toISOString();
  const id = `shot-${crypto.randomUUID().slice(0, 8)}`;
  const safeFilename = buildSafeScreenshotFilename(
    input.questId,
    input.mimeType,
    input.filename,
  );

  // Always save locally first so the screenshot is immediately displayable.
  fs.mkdirSync(config.screenshotsDir, { recursive: true });
  const localPath = path.join(config.screenshotsDir, safeFilename);
  fs.writeFileSync(localPath, Buffer.from(input.bytes));

  const trimmedCaption = input.caption?.trim() || undefined;
  const baseScreenshot: TaskScreenshotDTO = {
    id,
    filename: safeFilename,
    storage: "local",
    uploadedAt,
    ...(trimmedCaption ? { caption: trimmedCaption } : {}),
  };

  // Resolve Box connector or direct Box access token.
  const connectors = await probeConnectors(config);
  const boxConnector = connectors.box;

  let uploadEndpoint: string | null = null;
  let authToken: string | null = null;

  if (boxConnector.status === "connected") {
    const gatewayBase = config.boxUploadBaseUrl || boxConnector.baseUrl;
    if (gatewayBase) {
      uploadEndpoint = buildBoxUploadUrl(gatewayBase);
      authToken = config.hasExplicitBoxToken ? config.boxAccessToken : "sprites";
    }
  } else if (config.hasExplicitBoxToken) {
    uploadEndpoint = config.boxUploadBaseUrl
      ? buildBoxUploadUrl(config.boxUploadBaseUrl)
      : "https://upload.box.com/api/2.0/files/content";
    authToken = config.boxAccessToken;
  }

  if (!uploadEndpoint || !authToken) {
    const boxWarning =
      boxConnector.status === "restricted"
        ? `Screenshot saved locally. Box connector is restricted for sprite '${config.spriteName}' — grant access in Fly.io to sync screenshots to Box.`
        : "Screenshot saved locally. Configure the Box connector or BOX_ACCESS_TOKEN in Fly.io to automatically upload screenshots to Box.";

    return {
      screenshot: baseScreenshot,
      boxUploaded: false,
      boxWarning,
    };
  }

  try {
    const formData = new FormData();
    formData.append(
      "attributes",
      JSON.stringify({
        name: safeFilename,
        parent: { id: config.boxFolderId || "0" },
      }),
    );

    const contentType = input.mimeType.split(";")[0].trim() || "image/png";
    const blob = new Blob([Buffer.from(input.bytes)], { type: contentType });
    formData.append("file", blob, safeFilename);

    const response = await fetch(uploadEndpoint, {
      method: "POST",
      headers: {
        Authorization: `Bearer ${authToken}`,
        Accept: "application/json",
      },
      body: formData,
    });

    const rawText = await response.text();
    if (!response.ok) {
      return {
        screenshot: baseScreenshot,
        boxUploaded: false,
        boxWarning: `Screenshot saved locally, but Box upload returned HTTP ${response.status}: ${rawText.slice(0, 240)}`,
      };
    }

    let parsed: BoxUploadResponse = {};
    try {
      parsed = JSON.parse(rawText) as BoxUploadResponse;
    } catch {
      // keep empty parsed object if response had no JSON body
    }

    const entry = parsed.entries?.[0];
    const boxFileId = entry?.id;
    const boxWebUrl =
      entry?.shared_link?.url ||
      (boxFileId ? `https://app.box.com/file/${boxFileId}` : undefined);

    return {
      screenshot: {
        ...baseScreenshot,
        ...(boxFileId ? { boxFileId } : {}),
        ...(boxWebUrl ? { boxWebUrl } : {}),
        storage: "box+local",
      },
      boxUploaded: true,
    };
  } catch (err) {
    const detail = err instanceof Error ? err.message : String(err);
    return {
      screenshot: baseScreenshot,
      boxUploaded: false,
      boxWarning: `Screenshot saved locally, but Box upload failed: ${detail}`,
    };
  }
}
