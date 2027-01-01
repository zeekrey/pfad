import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { loadConfig, type ModelProviderId } from "./config.js";
import { renderDemoPage } from "./demo.js";
import { PfadHttpError, PfadRuntime, type PfadStreamEvent } from "./runtime.js";
import {
  listArtifacts,
  mimeTypeForFile,
  sanitizeArtifactName,
  type QuestTodoItem,
  type StepDifficulty,
  type StepStatus,
} from "./state.js";
import { transcribeWithDeepgram } from "./transcribe.js";

const config = loadConfig();
const runtime = new PfadRuntime(config);
const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ASSETS_DIR = path.resolve(__dirname, "../assets");

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "Content-Type, Authorization, X-Pfad-Caption",
  "Access-Control-Allow-Methods": "GET, POST, PUT, PATCH, DELETE, OPTIONS",
} as const;

function sendJson(res: http.ServerResponse, status: number, body: unknown): void {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    ...CORS_HEADERS,
  });
  res.end(payload);
}

function sendHtml(res: http.ServerResponse, status: number, html: string): void {
  res.writeHead(status, {
    "Content-Type": "text/html; charset=utf-8",
    "Cache-Control": "no-store",
    ...CORS_HEADERS,
  });
  res.end(html);
}

const DEMO_READONLY =
  (process.env.PFAD_DEMO_READONLY || "").trim().toLowerCase() === "true" ||
  (process.env.PFAD_DEMO_READONLY || "").trim() === "1";

async function readBodyBuffer(
  req: http.IncomingMessage,
  maxBytes = 25 * 1024 * 1024,
): Promise<Buffer> {
  const chunks: Buffer[] = [];
  let total = 0;
  for await (const chunk of req) {
    const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    total += buf.length;
    if (total > maxBytes) {
      throw new PfadHttpError(413, `Request body exceeded ${maxBytes} bytes`);
    }
    chunks.push(buf);
  }
  return Buffer.concat(chunks);
}

async function readJsonBody<T>(req: http.IncomingMessage, maxBytes = 2 * 1024 * 1024): Promise<T> {
  const buf = await readBodyBuffer(req, maxBytes);
  if (buf.length === 0) return {} as T;
  try {
    return JSON.parse(buf.toString("utf8")) as T;
  } catch {
    throw new PfadHttpError(400, "Invalid JSON request body");
  }
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);
  const method = req.method || "GET";

  if (method === "OPTIONS") {
    res.writeHead(204, CORS_HEADERS);
    res.end();
    return;
  }

  try {
    // GET /assets/marble.jpg (Calacatta Gold marble texture shared with Pfad iOS)
    if (method === "GET" && url.pathname === "/assets/marble.jpg") {
      const marblePath = path.join(ASSETS_DIR, "marble.jpg");
      if (!fs.existsSync(marblePath)) {
        sendJson(res, 404, { error: "Marble asset not found" });
        return;
      }
      const content = fs.readFileSync(marblePath);
      res.writeHead(200, {
        "Content-Type": "image/jpeg",
        "Cache-Control": "public, max-age=86400",
        ...CORS_HEADERS,
      });
      res.end(content);
      return;
    }

    // GET /demo or GET / (Public Web Demo UI for browsers; JSON health if Accept: application/json)
    const acceptHeader = (req.headers.accept || "").toLowerCase();
    const wantsJsonOnly =
      acceptHeader.includes("application/json") && !acceptHeader.includes("text/html");
    if (method === "GET" && (url.pathname === "/demo" || (url.pathname === "/" && !wantsJsonOnly))) {
      sendHtml(
        res,
        200,
        renderDemoPage({
          spriteName: config.spriteName,
          readOnly: DEMO_READONLY,
        }),
      );
      return;
    }

    // GET /health (and GET / with Accept: application/json)
    if (method === "GET" && (url.pathname === "/health" || url.pathname === "/")) {
      const info = await runtime.getProvidersInfo(true);
      sendJson(res, 200, {
        ok: true,
        service: "pfad-bridge",
        sprite: config.spriteName,
        provider: info.selectedProvider,
        model: info.agentModel,
        plannerModel: info.plannerModel,
        agentModel: info.agentModel,
        providers: info.providers,
        sqlitePath: config.sqlitePath,
        connectors: info.connectors,
        timestamp: new Date().toISOString(),
      });
      return;
    }

    // GET /providers
    if (method === "GET" && url.pathname === "/providers") {
      const info = await runtime.getProvidersInfo(true);
      sendJson(res, 200, {
        selectedProvider: info.selectedProvider,
        plannerModel: info.plannerModel,
        agentModel: info.agentModel,
        providers: info.providers,
      });
      return;
    }

    // POST /settings/provider
    if (method === "POST" && url.pathname === "/settings/provider") {
      const body = await readJsonBody<{
        provider?: ModelProviderId;
        plannerModel?: string;
        agentModel?: string;
      }>(req);
      if (!body.provider) {
        sendJson(res, 400, { error: "Missing 'provider' field" });
        return;
      }
      const result = await runtime.setProviderSettings({
        provider: body.provider,
        plannerModel: body.plannerModel,
        agentModel: body.agentModel,
      });
      sendJson(res, 200, result);
      return;
    }

    // PUT /settings/instructions
    if (method === "PUT" && url.pathname === "/settings/instructions") {
      const body = await readJsonBody<{ customInstructions?: string }>(req);
      if (typeof body.customInstructions !== "string") {
        sendJson(res, 400, { error: "Expected 'customInstructions' string" });
        return;
      }
      const result = await runtime.setCustomInstructions(body.customInstructions);
      sendJson(res, 200, result);
      return;
    }

    // POST /goal/plan
    if (method === "POST" && url.pathname === "/goal/plan") {
      const body = await readJsonBody<{
        goalTitle?: string;
        goalDescription?: string;
        additionalContext?: string;
      }>(req);
      const goalTitle = (body.goalTitle || "").trim();
      if (!goalTitle) {
        sendJson(res, 400, { error: "Missing 'goalTitle' field" });
        return;
      }
      const result = await runtime.generateAndApplyGoalPlan({
        goalTitle,
        goalDescription: body.goalDescription,
        additionalContext: body.additionalContext,
      });
      sendJson(res, 200, result);
      return;
    }

    // POST /quests
    if (method === "POST" && url.pathname === "/quests") {
      const body = await readJsonBody<{
        title?: string;
        description?: string;
        difficulty?: StepDifficulty;
        milestoneId?: string;
      }>(req);
      const title = (body.title || "").trim();
      if (!title) {
        sendJson(res, 400, { error: "Missing 'title' field" });
        return;
      }
      const result = await runtime.addQuest({
        title,
        description: body.description,
        difficulty: body.difficulty,
        milestoneId: body.milestoneId,
      });
      sendJson(res, 201, result);
      return;
    }

    // PUT /quests
    if (method === "PUT" && url.pathname === "/quests") {
      const body = await readJsonBody<{ quests?: QuestTodoItem[] }>(req);
      if (!Array.isArray(body.quests)) {
        sendJson(res, 400, { error: "Expected 'quests' array" });
        return;
      }
      const result = await runtime.replaceQuests(body.quests);
      sendJson(res, 200, result);
      return;
    }

    // POST /quests/:id/screenshot
    const screenshotUploadMatch = url.pathname.match(/^\/quests\/([^/]+)\/screenshot$/);
    if (method === "POST" && screenshotUploadMatch) {
      const questId = decodeURIComponent(screenshotUploadMatch[1]);
      const contentTypeHeader = (req.headers["content-type"] || "").toLowerCase();

      let bytes: Buffer;
      let mimeType: string;
      let filename: string | undefined;
      let caption: string | undefined;

      if (contentTypeHeader.startsWith("application/json")) {
        const body = await readJsonBody<{
          imageBase64?: string;
          mimeType?: string;
          filename?: string;
          caption?: string;
        }>(req, 25 * 1024 * 1024);

        const rawBase64 = (body.imageBase64 || "").trim();
        if (!rawBase64) {
          sendJson(res, 400, { error: "Missing 'imageBase64' field" });
          return;
        }

        const dataUrlMatch = rawBase64.match(/^data:([^;]+);base64,(.+)$/i);
        const encoded = dataUrlMatch ? dataUrlMatch[2] : rawBase64;
        mimeType = body.mimeType || dataUrlMatch?.[1] || "image/png";
        bytes = Buffer.from(encoded, "base64");
        filename = body.filename;
        caption = body.caption;
      } else {
        bytes = await readBodyBuffer(req, 25 * 1024 * 1024);
        mimeType = contentTypeHeader.split(";")[0].trim() || "image/png";
        filename = url.searchParams.get("filename") || undefined;
        const headerCaption = req.headers["x-pfad-caption"];
        caption =
          (Array.isArray(headerCaption) ? headerCaption[0] : headerCaption) ||
          url.searchParams.get("caption") ||
          undefined;
      }

      if (bytes.length === 0) {
        sendJson(res, 400, { error: "Empty image payload" });
        return;
      }

      const result = await runtime.attachQuestScreenshot(questId, {
        bytes,
        mimeType,
        filename,
        caption,
      });

      if (!result.found) {
        sendJson(res, 404, { error: `Quest '${questId}' not found` });
        return;
      }

      sendJson(res, 200, {
        ok: true,
        screenshot: result.screenshot,
        boxUploaded: result.boxUploaded,
        ...(result.boxWarning ? { boxWarning: result.boxWarning } : {}),
        state: result.state,
      });
      return;
    }

    // PATCH /quests/:id & DELETE /quests/:id
    const questMatch = url.pathname.match(/^\/quests\/([^/]+)$/);
    if (questMatch && method === "PATCH") {
      const questId = decodeURIComponent(questMatch[1]);
      const body = await readJsonBody<{
        title?: string;
        description?: string;
        difficulty?: StepDifficulty;
        status?: StepStatus;
        order?: number;
        partialNote?: string;
        milestoneId?: string | null;
      }>(req);

      if (
        body.status !== undefined &&
        !["completed", "partial", "pending"].includes(body.status)
      ) {
        sendJson(res, 400, { error: "Invalid status; expected completed, partial, or pending" });
        return;
      }
      if (
        body.difficulty !== undefined &&
        !["gentle", "steady", "stretch"].includes(body.difficulty)
      ) {
        sendJson(res, 400, { error: "Invalid difficulty; expected gentle, steady, or stretch" });
        return;
      }

      const result = await runtime.patchQuest(questId, body);
      if (!result.found) {
        sendJson(res, 404, { error: `Quest '${questId}' not found` });
        return;
      }
      sendJson(res, 200, { ok: true, quest: result.quest, state: result.state });
      return;
    }

    if (questMatch && method === "DELETE") {
      const questId = decodeURIComponent(questMatch[1]);
      const result = await runtime.deleteQuest(questId);
      if (!result.found) {
        sendJson(res, 404, { error: `Quest '${questId}' not found` });
        return;
      }
      sendJson(res, 200, { ok: true, state: result.state });
      return;
    }

    // GET /screenshots/:filename
    const screenshotGetMatch = url.pathname.match(/^\/screenshots\/([^/]+)$/);
    if (method === "GET" && screenshotGetMatch) {
      const safeName = sanitizeArtifactName(decodeURIComponent(screenshotGetMatch[1]));
      const fullPath = path.join(config.screenshotsDir, safeName);
      if (!fs.existsSync(fullPath)) {
        sendJson(res, 404, { error: `Screenshot '${safeName}' not found` });
        return;
      }
      const content = fs.readFileSync(fullPath);
      res.writeHead(200, {
        "Content-Type": mimeTypeForFile(safeName),
        "Cache-Control": "public, max-age=3600",
        ...CORS_HEADERS,
      });
      res.end(content);
      return;
    }

    // GET /state
    if (method === "GET" && url.pathname === "/state") {
      const snapshot = await runtime.getFullSnapshot();
      sendJson(res, 200, snapshot);
      return;
    }

    // GET /events (Server-Sent Events)
    if (method === "GET" && url.pathname === "/events") {
      res.writeHead(200, {
        "Content-Type": "text/event-stream; charset=utf-8",
        "Cache-Control": "no-cache, no-transform",
        Connection: "keep-alive",
        "X-Accel-Buffering": "no",
        "Access-Control-Allow-Origin": "*",
      });

      const writeEvent = (event: PfadStreamEvent) => {
        res.write(`event: ${event.type}\n`);
        res.write(`data: ${JSON.stringify(event.payload)}\n\n`);
      };

      const initial = await runtime.getFullSnapshot();
      writeEvent({ type: "snapshot", payload: initial });

      const onEvent = (event: PfadStreamEvent) => writeEvent(event);
      runtime.events.on("event", onEvent);

      const heartbeat = setInterval(() => {
        res.write(`: ping ${Date.now()}\n\n`);
      }, 20_000);

      req.on("close", () => {
        clearInterval(heartbeat);
        runtime.events.off("event", onEvent);
      });
      return;
    }

    // POST /checkin
    if (method === "POST" && url.pathname === "/checkin") {
      const body = await readJsonBody<{ message?: string; requestId?: string; wait?: boolean }>(req);
      const message = (body.message || "").trim();
      if (!message) {
        sendJson(res, 400, { error: "Missing 'message' field" });
        return;
      }
      const wait = body.wait === true || url.searchParams.get("wait") === "true";
      const result = await runtime.submitCheckin(message, {
        requestId: body.requestId,
        wait,
      });
      sendJson(res, wait ? 200 : 202, result);
      return;
    }

    // POST /steps/:id/complete
    const stepMatch = url.pathname.match(/^\/steps\/([^/]+)\/complete$/);
    if (method === "POST" && stepMatch) {
      const stepId = decodeURIComponent(stepMatch[1]);
      const body = await readJsonBody<{ status?: StepStatus; note?: string }>(req);
      const status: StepStatus = body.status ?? "completed";
      if (!["completed", "partial", "pending"].includes(status)) {
        sendJson(res, 400, { error: "Invalid status; expected completed, partial, or pending" });
        return;
      }
      const result = await runtime.updateStep(stepId, status, body.note);
      if (!result.found) {
        sendJson(res, 404, { error: `Step '${stepId}' not found` });
        return;
      }
      sendJson(res, 200, { ok: true, state: result.state });
      return;
    }

    // POST /abort
    if (method === "POST" && url.pathname === "/abort") {
      await runtime.abortRun();
      sendJson(res, 200, { ok: true });
      return;
    }

    // POST /reset
    if (method === "POST" && url.pathname === "/reset") {
      await runtime.resetConversation();
      sendJson(res, 200, { ok: true });
      return;
    }

    // POST /transcribe (Deepgram Sprites Connector)
    if (method === "POST" && url.pathname === "/transcribe") {
      const audioBytes = await readBodyBuffer(req, 20 * 1024 * 1024);
      if (audioBytes.length === 0) {
        sendJson(res, 400, { error: "Empty audio payload" });
        return;
      }
      const contentType = req.headers["content-type"] || "audio/wav";
      const result = await transcribeWithDeepgram(audioBytes, contentType, config);
      sendJson(res, 200, result);
      return;
    }

    // GET /artifacts
    if (method === "GET" && url.pathname === "/artifacts") {
      sendJson(res, 200, { artifacts: listArtifacts(config.artifactsDir) });
      return;
    }

    // GET /artifacts/:filename
    const artifactMatch = url.pathname.match(/^\/artifacts\/([^/]+)$/);
    if (method === "GET" && artifactMatch) {
      const safeName = sanitizeArtifactName(decodeURIComponent(artifactMatch[1]));
      const fullPath = path.join(config.artifactsDir, safeName);
      if (!fs.existsSync(fullPath)) {
        sendJson(res, 404, { error: `Artifact '${safeName}' not found` });
        return;
      }
      const content = fs.readFileSync(fullPath);
      res.writeHead(200, {
        "Content-Type": mimeTypeForFile(safeName),
        "Cache-Control": "no-cache",
        ...CORS_HEADERS,
      });
      res.end(content);
      return;
    }

    sendJson(res, 404, { error: `Not found: ${method} ${url.pathname}` });
  } catch (err) {
    if (err instanceof PfadHttpError) {
      sendJson(res, err.statusCode, err.body);
      return;
    }
    const message = err instanceof Error ? err.message : String(err);
    console.error("[pfad-server error]", method, url.pathname, err);
    sendJson(res, 500, { error: message });
  }
});

async function main(): Promise<void> {
  await runtime.start();
  const state = await runtime.getPfadState();
  server.listen(config.port, config.host, () => {
    console.log(
      `[pfad-server] listening on http://${config.host}:${config.port} (sprite=${config.spriteName}, provider=${state.settings.selectedProvider}, agentModel=${state.settings.agentModel}, plannerModel=${state.settings.plannerModel}, sqlite=${config.sqlitePath})`,
    );
  });

  const shutdown = async (signal: string) => {
    console.log(`[pfad-server] received ${signal}, closing cleanly...`);
    server.close();
    await runtime.close();
    process.exit(0);
  };

  process.on("SIGTERM", () => void shutdown("SIGTERM"));
  process.on("SIGINT", () => void shutdown("SIGINT"));
}

void main().catch((err) => {
  console.error("[pfad-server] fatal startup error:", err);
  process.exit(1);
});
