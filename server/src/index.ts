import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { loadConfig, probeConnectors } from "./config.js";
import { PfadRuntime, type PfadStreamEvent } from "./runtime.js";
import {
  listArtifacts,
  mimeTypeForFile,
  sanitizeArtifactName,
  type StepStatus,
} from "./state.js";
import { transcribeWithDeepgram } from "./transcribe.js";

const config = loadConfig();
const runtime = new PfadRuntime(config);

function sendJson(res: http.ServerResponse, status: number, body: unknown): void {
  const payload = JSON.stringify(body);
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "Access-Control-Allow-Origin": "*",
    "Access-Control-Allow-Headers": "Content-Type, Authorization",
    "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  });
  res.end(payload);
}

async function readBodyBuffer(req: http.IncomingMessage, maxBytes = 25 * 1024 * 1024): Promise<Buffer> {
  const chunks: Buffer[] = [];
  let total = 0;
  for await (const chunk of req) {
    const buf = Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk);
    total += buf.length;
    if (total > maxBytes) {
      throw new Error(`Request body exceeded ${maxBytes} bytes`);
    }
    chunks.push(buf);
  }
  return Buffer.concat(chunks);
}

async function readJsonBody<T>(req: http.IncomingMessage): Promise<T> {
  const buf = await readBodyBuffer(req, 2 * 1024 * 1024);
  if (buf.length === 0) return {} as T;
  return JSON.parse(buf.toString("utf8")) as T;
}

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url || "/", `http://${req.headers.host || "localhost"}`);
  const method = req.method || "GET";

  if (method === "OPTIONS") {
    res.writeHead(204, {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Headers": "Content-Type, Authorization",
      "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
    });
    res.end();
    return;
  }

  try {
    // GET /health
    if (method === "GET" && (url.pathname === "/health" || url.pathname === "/")) {
      const connectors = await probeConnectors(config);
      sendJson(res, 200, {
        ok: true,
        service: "pfad-bridge",
        sprite: config.spriteName,
        model: config.modelId,
        sqlitePath: config.sqlitePath,
        connectors,
        timestamp: new Date().toISOString(),
      });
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
        "Access-Control-Allow-Origin": "*",
      });
      res.end(content);
      return;
    }

    sendJson(res, 404, { error: `Not found: ${method} ${url.pathname}` });
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    console.error("[pfad-server error]", method, url.pathname, err);
    sendJson(res, 500, { error: message });
  }
});

async function main(): Promise<void> {
  await runtime.start();
  server.listen(config.port, config.host, () => {
    console.log(
      `[pfad-server] listening on http://${config.host}:${config.port} (sprite=${config.spriteName}, model=${config.modelId}, sqlite=${config.sqlitePath})`,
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
