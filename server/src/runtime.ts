import { EventEmitter } from "node:events";
import { BACKGROUND_CONTEXT } from "@earendil-works/chord/context";
import { anthropicMessagesStreams } from "@earendil-works/pi-ai/api/anthropic-messages";
import { openAICompletionsApi } from "@earendil-works/pi-ai/api/openai-completions.lazy";
import { createModels, createProvider } from "@earendil-works/pi-ai/models";
import { OPENROUTER_MODELS } from "@earendil-works/pi-ai/providers/openrouter.models";
import {
  Harness,
  LiveDoc,
  createRegistry,
  type Conversation,
  type LiveState,
  type WatchHandle,
} from "@earendil-works/pi-durable";
import { NodeExecutionEnv } from "@earendil-works/pi-durable/env/node";
import { openNodeSqliteStorage } from "@earendil-works/pi-durable/storage/sqlite/node";
import { createPfadCoachExtension } from "./coach.js";
import type { PfadConfig } from "./config.js";
import {
  PfadStateDoc,
  awardXp,
  entriesToChatMessages,
  extractTextFromContent,
  listArtifacts,
  touchActiveDay,
  type ArtifactInfo,
  type ChatMessageDTO,
  type PfadState,
  type StepStatus,
} from "./state.js";

export interface LiveToolDTO {
  callId: string;
  name: string;
  status: string;
}

export interface LiveSnapshotDTO {
  busy: boolean;
  streamingText: string;
  activeTools: LiveToolDTO[];
  runFailure?: {
    reason: string;
    detail?: string;
  };
}

export interface FullSnapshotDTO {
  state: PfadState;
  artifacts: ArtifactInfo[];
  messages: ChatMessageDTO[];
  live: LiveSnapshotDTO;
  model: string;
  spriteName: string;
}

export type PfadStreamEvent =
  | { type: "snapshot"; payload: FullSnapshotDTO }
  | { type: "state"; payload: { state: PfadState; artifacts: ArtifactInfo[] } }
  | { type: "live"; payload: LiveSnapshotDTO }
  | { type: "messages"; payload: { messages: ChatMessageDTO[] } };

function buildLiveDTO(live: LiveState | undefined): LiveSnapshotDTO {
  const streamingText = live?.generation?.message
    ? extractTextFromContent(live.generation.message.content)
    : "";

  const activeTools: LiveToolDTO[] = (live?.tools ?? []).map((t) => ({
    callId: t.callId,
    name: t.name,
    status: t.status,
  }));

  return {
    busy: live?.run !== undefined,
    streamingText,
    activeTools,
    ...(live?.runFailure
      ? {
          runFailure: {
            reason: live.runFailure.reason,
            detail: live.runFailure.detail,
          },
        }
      : {}),
  };
}

export class PfadRuntime {
  readonly config: PfadConfig;
  readonly events = new EventEmitter();
  private harness!: Harness;
  private root!: Conversation;
  private conversationWatch?: WatchHandle<unknown>;
  private stateWatch?: WatchHandle<unknown>;

  constructor(config: PfadConfig) {
    this.config = config;
    this.events.setMaxListeners(100);
  }

  async start(): Promise<void> {
    const context = BACKGROUND_CONTEXT;

    const models = createModels({
      identity: { attribution: { name: "pfad", url: "https://github.com/christiankrey/pfad" } },
    });

    const rewrittenModels = Object.values(OPENROUTER_MODELS).map((model) => ({
      ...model,
      baseUrl: this.config.openrouterBaseUrl,
    }));

    const spritesOpenRouterProvider = createProvider({
      id: "openrouter",
      name: "OpenRouter (Sprites Connector)",
      baseUrl: this.config.openrouterBaseUrl,
      auth: {
        apiKey: {
          name: "Sprites Connector Gateway",
          login: async () => ({ type: "api_key", key: this.config.openrouterApiKey }),
          resolve: async () => ({
            auth: {
              apiKey: this.config.openrouterApiKey,
              baseUrl: this.config.openrouterBaseUrl,
            },
            source: "sprites-connector",
          }),
        },
      },
      models: rewrittenModels,
      api: {
        "openai-completions": openAICompletionsApi(),
        "anthropic-messages": anthropicMessagesStreams({ claudeCodeToolNames: false }),
      },
    });

    models.setProvider(spritesOpenRouterProvider);

    const registry = createRegistry();
    registry.install(createPfadCoachExtension(this.config.artifactsDir));

    const storage = await openNodeSqliteStorage(this.config.sqlitePath);

    this.harness = await Harness.open(
      storage,
      {
        models,
        registry,
        env: ({ cwd }) => new NodeExecutionEnv({ cwd: cwd ?? this.config.artifactsDir }),
        settings: {
          stream: { timeoutMs: 120_000 },
          retry: { maxRetries: 2 },
          progress: { partialIntervalMs: 100, outputIntervalMs: 150, persistWithinMs: 1000 },
        },
        onReport: (report) => {
          console.error("[pi-durable report]", report.kind, report.error);
        },
      },
      context,
    );

    this.root = await this.harness.root(context, {
      agent: {
        model: { provider: "openrouter", modelId: this.config.modelId },
        thinkingLevel: "low",
        cwd: this.config.artifactsDir,
      },
    });

    // Ensure configured model stays aligned with current env settings across restarts.
    await this.root.configure(
      {
        model: { provider: "openrouter", modelId: this.config.modelId },
        thinkingLevel: "low",
        cwd: this.config.artifactsDir,
      },
      context,
    );

    // Ensure durable PfadStateDoc exists in SQLite.
    await this.root.commit(async (tx) => {
      await tx.doc(PfadStateDoc, this.root.id);
    }, context);

    this.harness.resume();
    await this.startWatches();
  }

  private async startWatches(): Promise<void> {
    const context = BACKGROUND_CONTEXT;

    const convWatch = await this.root.watch(context, { min: 60, max: 120 });
    this.conversationWatch = convWatch as WatchHandle<unknown>;

    let lastEntryCount = convWatch.value.entries.length;
    let lastNewestId = convWatch.value.entries.at(-1)?.id;

    convWatch.start(async (call) => {
      if (call.kind !== "value") return;
      const view = call.value;
      const liveDTO = buildLiveDTO(view.docs["pi.live"]);
      this.emitEvent({ type: "live", payload: liveDTO });

      const newestId = view.entries.at(-1)?.id;
      if (view.entries.length !== lastEntryCount || newestId !== lastNewestId) {
        lastEntryCount = view.entries.length;
        lastNewestId = newestId;
        const messages = entriesToChatMessages(view.entries);
        this.emitEvent({ type: "messages", payload: { messages } });
        const state = await this.getPfadState();
        this.emitEvent({
          type: "state",
          payload: { state, artifacts: listArtifacts(this.config.artifactsDir) },
        });
      }
    });

    const stateWatch = await this.harness.watchDoc(PfadStateDoc, this.root.id, context);
    if (stateWatch) {
      this.stateWatch = stateWatch as WatchHandle<unknown>;
      stateWatch.start(async (call) => {
        if (call.kind !== "value") return;
        this.emitEvent({
          type: "state",
          payload: {
            state: call.value,
            artifacts: listArtifacts(this.config.artifactsDir),
          },
        });
      });
    }
  }

  private emitEvent(event: PfadStreamEvent): void {
    this.events.emit("event", event);
  }

  async getPfadState(): Promise<PfadState> {
    const snap = await this.harness.snapshot(PfadStateDoc, this.root.id, BACKGROUND_CONTEXT);
    return (
      snap ?? {
        goal: null,
        milestones: [],
        todaySteps: [],
        momentum: { activeDays: 0, completedSteps: 0, partialSteps: 0 },
        scheduledCheckins: [],
        updatedAt: new Date().toISOString(),
      }
    );
  }

  async getFullSnapshot(): Promise<FullSnapshotDTO> {
    const context = BACKGROUND_CONTEXT;
    const [state, live, entriesPage] = await Promise.all([
      this.getPfadState(),
      this.harness.snapshot(LiveDoc, this.root.id, context),
      this.root.entries({ order: "descending" }, 80, undefined, context),
    ]);

    const orderedEntries = [...entriesPage.items].reverse();

    return {
      state,
      artifacts: listArtifacts(this.config.artifactsDir),
      messages: entriesToChatMessages(orderedEntries),
      live: buildLiveDTO(live),
      model: this.config.modelId,
      spriteName: this.config.spriteName,
    };
  }

  async submitCheckin(
    message: string,
    options?: { requestId?: string; wait?: boolean },
  ): Promise<{ submissionId: string; status: string; reply?: string; error?: string }> {
    const context = BACKGROUND_CONTEXT;
    const submission = await this.root.submit(
      {
        type: "input",
        content: message,
        requestId: options?.requestId,
        whenBusy: "followUp",
      },
      context,
    );

    if (!options?.wait) {
      return { submissionId: String(submission.id), status: "queued" };
    }

    const settled = await submission.wait(context);
    if (settled.status === "done" && settled.type === "input") {
      const answerEntry = await this.root.commit((tx) => tx.entry(settled.answer), context);
      const reply = answerEntry?.model?.[0]
        ? extractTextFromContent(answerEntry.model[0].content)
        : "";
      return { submissionId: String(submission.id), status: "done", reply };
    }

    return {
      submissionId: String(submission.id),
      status: settled.status,
      error: "reason" in settled ? String(settled.reason) : "unanswered",
    };
  }

  async updateStep(
    stepId: string,
    status: StepStatus,
    note?: string,
  ): Promise<{ found: boolean; state: PfadState }> {
    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();
    let found = false;

    await this.root.commit(async (tx) => {
      const state = await tx.doc(PfadStateDoc, this.root.id);
      const step = state.todaySteps.find((s) => s.id === stepId);
      if (!step) return;
      found = true;

      const prev = step.status;
      step.status = status;

      if (status === "completed") {
        step.completedAt = nowIso;
        if (prev !== "completed") {
          state.momentum.completedSteps += 1;
          if (state.goal) awardXp(state.goal, 35);
        }
      } else if (status === "partial") {
        step.completedAt = nowIso;
        if (prev === "pending") {
          state.momentum.partialSteps += 1;
          if (state.goal) awardXp(state.goal, 20);
        }
      } else {
        delete step.completedAt;
      }

      if (note !== undefined) {
        step.partialNote = note;
      }

      if (status === "completed" && prev !== "completed") {
        const activeMilestone = state.milestones.find((m) => m.status === "active");
        if (activeMilestone) {
          activeMilestone.progress = Math.min(100, activeMilestone.progress + 10);
          if (activeMilestone.progress >= 100) {
            activeMilestone.status = "completed";
            const nextUpcoming = state.milestones.find((m) => m.status === "upcoming");
            if (nextUpcoming) nextUpcoming.status = "active";
          }
        }
      }

      touchActiveDay(state.momentum, nowIso);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    return { found, state };
  }

  async abortRun(): Promise<void> {
    await this.root.abort(BACKGROUND_CONTEXT);
  }

  async resetConversation(): Promise<void> {
    await this.root.reset(undefined, BACKGROUND_CONTEXT);
    const snapshot = await this.getFullSnapshot();
    this.emitEvent({ type: "snapshot", payload: snapshot });
  }

  async close(): Promise<void> {
    await this.conversationWatch?.stop();
    await this.stateWatch?.stop();
    await this.harness?.close(BACKGROUND_CONTEXT);
  }
}
