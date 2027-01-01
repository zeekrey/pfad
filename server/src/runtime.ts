import crypto from "node:crypto";
import { EventEmitter } from "node:events";
import { BACKGROUND_CONTEXT } from "@earendil-works/chord/context";
import { anthropicMessagesStreams } from "@earendil-works/pi-ai/api/anthropic-messages";
import { anthropicMessagesApi } from "@earendil-works/pi-ai/api/anthropic-messages.lazy";
import { openAICompletionsApi } from "@earendil-works/pi-ai/api/openai-completions.lazy";
import { openAIResponsesApi } from "@earendil-works/pi-ai/api/openai-responses.lazy";
import { createModels, createProvider, type MutableModels } from "@earendil-works/pi-ai/models";
import { ANTHROPIC_MODELS } from "@earendil-works/pi-ai/providers/anthropic.models";
import { OPENAI_MODELS } from "@earendil-works/pi-ai/providers/openai.models";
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
import { saveQuestScreenshot } from "./box.js";
import { createPfadCoachExtension } from "./coach.js";
import {
  ensureV1BaseUrl,
  isModelProviderId,
  probeConnectors,
  probeProviders,
  resolveProviderRuntimeAuth,
  stripTrailingSlash,
  type ModelProviderId,
  type PfadConfig,
  type ProbedConnectors,
  type ProviderInfoDTO,
} from "./config.js";
import { generateQuestPlan, type GoalPlanInput } from "./planner.js";
import {
  PfadStateDoc,
  awardXp,
  defaultSettingsState,
  ensurePfadStateFields,
  entriesToChatMessages,
  extractTextFromContent,
  isStepDifficulty,
  isStepStatus,
  listArtifacts,
  normalizePfadState,
  normalizeQuestOrder,
  recalculateMilestoneProgress,
  sanitizeArtifactName,
  syncTodayStepsFromQuests,
  touchActiveDay,
  xpForLevel,
  type ArtifactInfo,
  type ChatMessageDTO,
  type PfadState,
  type QuestTodoItem,
  type StepDifficulty,
  type StepStatus,
  type TaskScreenshotDTO,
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
  provider: ModelProviderId;
  model: string;
  plannerModel: string;
  providers: ProviderInfoDTO[];
  spriteName: string;
}

export type PfadStreamEvent =
  | { type: "snapshot"; payload: FullSnapshotDTO }
  | { type: "state"; payload: { state: PfadState; artifacts: ArtifactInfo[] } }
  | { type: "live"; payload: LiveSnapshotDTO }
  | { type: "messages"; payload: { messages: ChatMessageDTO[] } };

export class PfadHttpError extends Error {
  readonly statusCode: number;
  readonly body: Record<string, unknown>;

  constructor(statusCode: number, message: string, extra?: Record<string, unknown>) {
    super(message);
    this.name = "PfadHttpError";
    this.statusCode = statusCode;
    this.body = { error: message, ...(extra ?? {}) };
  }
}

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
  private models!: MutableModels;
  private harness!: Harness;
  private root!: Conversation;
  private conversationWatch?: WatchHandle<unknown>;
  private stateWatch?: WatchHandle<unknown>;
  private cachedConnectors?: { probedAt: number; value: ProbedConnectors };

  constructor(config: PfadConfig) {
    this.config = config;
    this.events.setMaxListeners(100);
  }

  private async getCachedConnectors(force = false): Promise<ProbedConnectors> {
    const now = Date.now();
    if (!force && this.cachedConnectors && now - this.cachedConnectors.probedAt < 5_000) {
      return this.cachedConnectors.value;
    }
    const value = await probeConnectors(this.config);
    this.cachedConnectors = { probedAt: now, value };
    return value;
  }

  private registerProviders(initialConnectors: ProbedConnectors): void {
    const openrouterInitialBase = ensureV1BaseUrl(
      initialConnectors.openrouter.status === "connected"
        ? initialConnectors.openrouter.baseUrl
        : this.config.openrouterBaseUrl,
    );
    const openaiInitialBase = ensureV1BaseUrl(
      initialConnectors.openai.status === "connected"
        ? initialConnectors.openai.baseUrl
        : this.config.openaiBaseUrl,
    );
    const anthropicInitialBase = stripTrailingSlash(
      initialConnectors.anthropic.status === "connected"
        ? initialConnectors.anthropic.baseUrl
        : this.config.anthropicBaseUrl,
    );

    const openrouterProvider = createProvider({
      id: "openrouter",
      name: "OpenRouter",
      baseUrl: openrouterInitialBase,
      auth: {
        apiKey: {
          name: "OpenRouter (Sprites Connector / API Key)",
          login: async () => ({ type: "api_key", key: this.config.openrouterApiKey }),
          resolve: async () => {
            const connectors = await this.getCachedConnectors();
            const resolved = resolveProviderRuntimeAuth("openrouter", this.config, connectors);
            if (!resolved) return undefined;
            return {
              auth: { apiKey: resolved.apiKey, baseUrl: resolved.baseUrl },
              source: resolved.source,
            };
          },
        },
      },
      models: Object.values(OPENROUTER_MODELS).map((model) => ({
        ...model,
        baseUrl: openrouterInitialBase,
      })),
      api: {
        "openai-completions": openAICompletionsApi(),
        "anthropic-messages": anthropicMessagesStreams({ claudeCodeToolNames: false }),
      },
    });

    const openaiProvider = createProvider<"openai-responses" | "openai-completions">({
      id: "openai",
      name: "OpenAI (GPT)",
      baseUrl: openaiInitialBase,
      auth: {
        apiKey: {
          name: "OpenAI (Sprites Connector / API Key)",
          login: async () => ({ type: "api_key", key: this.config.openaiApiKey }),
          resolve: async () => {
            const connectors = await this.getCachedConnectors();
            const resolved = resolveProviderRuntimeAuth("openai", this.config, connectors);
            if (!resolved) return undefined;
            return {
              auth: { apiKey: resolved.apiKey, baseUrl: resolved.baseUrl },
              source: resolved.source,
            };
          },
        },
      },
      models: Object.values(OPENAI_MODELS).map((model) => ({
        ...model,
        baseUrl: openaiInitialBase,
      })),
      api: {
        "openai-responses": openAIResponsesApi(),
        "openai-completions": openAICompletionsApi(),
      },
    });

    const anthropicProvider = createProvider({
      id: "anthropic",
      name: "Anthropic (Claude)",
      baseUrl: anthropicInitialBase,
      auth: {
        apiKey: {
          name: "Anthropic (Sprites Connector / API Key)",
          login: async () => ({ type: "api_key", key: this.config.anthropicApiKey }),
          resolve: async () => {
            const connectors = await this.getCachedConnectors();
            const resolved = resolveProviderRuntimeAuth("anthropic", this.config, connectors);
            if (!resolved) return undefined;
            return {
              auth: { apiKey: resolved.apiKey, baseUrl: resolved.baseUrl },
              source: resolved.source,
            };
          },
        },
      },
      models: Object.values(ANTHROPIC_MODELS).map((model) => ({
        ...model,
        baseUrl: anthropicInitialBase,
      })),
      api: {
        "anthropic-messages": anthropicMessagesApi({ claudeCodeToolNames: false }),
      },
    });

    this.models.setProvider(openrouterProvider);
    this.models.setProvider(openaiProvider);
    this.models.setProvider(anthropicProvider);
  }

  async start(): Promise<void> {
    const context = BACKGROUND_CONTEXT;

    this.models = createModels({
      identity: { attribution: { name: "pfad", url: "https://github.com/christiankrey/pfad" } },
    });

    const initialConnectors = await this.getCachedConnectors(true);
    this.registerProviders(initialConnectors);

    const registry = createRegistry();
    registry.install(
      createPfadCoachExtension(this.config.artifactsDir, {
        generateGoalPlan: async (input) => {
          const result = await this.generateAndApplyGoalPlan(input);
          return { state: result.state, plannerModel: result.plannerModel };
        },
      }),
    );

    const storage = await openNodeSqliteStorage(this.config.sqlitePath);

    this.harness = await Harness.open(
      storage,
      {
        models: this.models,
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

    const defaultSettings = defaultSettingsState(this.config);

    this.root = await this.harness.root(context, {
      agent: {
        model: {
          provider: defaultSettings.selectedProvider,
          modelId: defaultSettings.agentModel,
        },
        thinkingLevel: "low",
        cwd: this.config.artifactsDir,
      },
    });

    // Ensure durable PfadStateDoc exists in SQLite and upgrade legacy state fields in place.
    await this.root.commit(async (tx) => {
      const state = await tx.doc(PfadStateDoc, this.root.id);
      ensurePfadStateFields(state, defaultSettings);
      if (state.quests.length > 0 && state.todaySteps.length === 0) {
        syncTodayStepsFromQuests(state);
      }
    }, context);

    const currentState = await this.getPfadState();
    const activeProvider = currentState.settings.selectedProvider;
    const activeAgentModel = currentState.settings.agentModel;

    // Align configured conversation agent model with persisted provider settings.
    await this.root.configure(
      {
        model: { provider: activeProvider, modelId: activeAgentModel },
        thinkingLevel: "low",
        cwd: this.config.artifactsDir,
      },
      context,
    );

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
        const normalized = normalizePfadState(call.value, defaultSettingsState(this.config));
        this.emitEvent({
          type: "state",
          payload: {
            state: normalized,
            artifacts: listArtifacts(this.config.artifactsDir),
          },
        });
      });
    }
  }

  private emitEvent(event: PfadStreamEvent): void {
    this.events.emit("event", event);
  }

  private emitStateEvent(state: PfadState): void {
    this.emitEvent({
      type: "state",
      payload: {
        state,
        artifacts: listArtifacts(this.config.artifactsDir),
      },
    });
  }

  async getPfadState(): Promise<PfadState> {
    const snap = await this.harness.snapshot(PfadStateDoc, this.root.id, BACKGROUND_CONTEXT);
    return normalizePfadState(snap, defaultSettingsState(this.config));
  }

  async getProvidersInfo(forceProbe = false): Promise<{
    selectedProvider: ModelProviderId;
    plannerModel: string;
    agentModel: string;
    providers: ProviderInfoDTO[];
    connectors: ProbedConnectors;
  }> {
    const [state, connectors] = await Promise.all([
      this.getPfadState(),
      this.getCachedConnectors(forceProbe),
    ]);
    const { providers } = await probeProviders(this.config, connectors);
    return {
      selectedProvider: state.settings.selectedProvider,
      plannerModel: state.settings.plannerModel,
      agentModel: state.settings.agentModel,
      providers,
      connectors,
    };
  }

  async setProviderSettings(input: {
    provider: ModelProviderId;
    plannerModel?: string;
    agentModel?: string;
  }): Promise<{ ok: true; state: PfadState; providers: ProviderInfoDTO[] }> {
    if (!isModelProviderId(input.provider)) {
      throw new PfadHttpError(400, "Invalid provider; expected openrouter, openai, or anthropic.");
    }

    const connectors = await this.getCachedConnectors(true);
    const { providers } = await probeProviders(this.config, connectors);
    const providerInfo = providers.find((p) => p.id === input.provider);

    if (!providerInfo || !providerInfo.available) {
      throw new PfadHttpError(
        400,
        providerInfo?.reason || `${input.provider} is not configured in Fly.io.`,
        {
          code: "PROVIDER_NOT_CONFIGURED",
          provider: input.provider,
          ...(providerInfo?.manageUrl ? { manageUrl: providerInfo.manageUrl } : {}),
        },
      );
    }

    const defaults = this.config.providerModels[input.provider];
    const plannerModel = input.plannerModel?.trim() || defaults.plannerModel;
    const agentModel = input.agentModel?.trim() || defaults.agentModel;

    if (!this.models.getModel(input.provider, agentModel)) {
      throw new PfadHttpError(
        400,
        `Agent model '${agentModel}' is not available for provider '${input.provider}'.`,
      );
    }
    if (!this.models.getModel(input.provider, plannerModel)) {
      throw new PfadHttpError(
        400,
        `Planner model '${plannerModel}' is not available for provider '${input.provider}'.`,
      );
    }

    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      state.settings = {
        selectedProvider: input.provider,
        plannerModel,
        agentModel,
      };
      state.updatedAt = nowIso;
    }, context);

    await this.root.configure(
      {
        model: { provider: input.provider, modelId: agentModel },
        thinkingLevel: "low",
        cwd: this.config.artifactsDir,
      },
      context,
    );

    const state = await this.getPfadState();
    this.emitStateEvent(state);
    const snapshot = await this.getFullSnapshot();
    this.emitEvent({ type: "snapshot", payload: snapshot });

    return { ok: true, state, providers };
  }

  async setCustomInstructions(customInstructions: string): Promise<{ ok: true; state: PfadState }> {
    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();
    const cleaned = customInstructions.trim();

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      state.customInstructions = cleaned;
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    this.emitStateEvent(state);
    return { ok: true, state };
  }

  async generateAndApplyGoalPlan(input: GoalPlanInput): Promise<{
    ok: true;
    state: PfadState;
    plannerModel: string;
  }> {
    const goalTitle = (input.goalTitle || "").trim();
    if (!goalTitle) {
      throw new PfadHttpError(400, "Missing 'goalTitle' field.");
    }

    const currentState = await this.getPfadState();
    const { selectedProvider, plannerModel } = currentState.settings;

    const connectors = await this.getCachedConnectors(true);
    const { providers } = await probeProviders(this.config, connectors);
    const providerInfo = providers.find((p) => p.id === selectedProvider);

    if (!providerInfo || !providerInfo.available) {
      throw new PfadHttpError(
        400,
        providerInfo?.reason || `${selectedProvider} is not configured in Fly.io.`,
        {
          code: "PROVIDER_NOT_CONFIGURED",
          provider: selectedProvider,
          ...(providerInfo?.manageUrl ? { manageUrl: providerInfo.manageUrl } : {}),
        },
      );
    }

    const plan = await generateQuestPlan(this.models, selectedProvider, plannerModel, {
      goalTitle,
      goalDescription: input.goalDescription,
      additionalContext: input.additionalContext,
      customInstructions: input.customInstructions ?? currentState.customInstructions,
    });

    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      const existingGoal = state.goal;
      const level = existingGoal?.level ?? 1;

      state.goal = {
        title: plan.goal.title,
        description: plan.goal.description,
        level,
        levelTitle: plan.goal.levelTitle,
        xp: existingGoal?.xp ?? 0,
        nextLevelXp: existingGoal?.nextLevelXp ?? xpForLevel(level),
        createdAt: existingGoal?.createdAt ?? nowIso,
      };
      state.milestones = plan.milestones;
      state.quests = plan.quests;
      state.momentum.coachNote = plan.coachNote;

      recalculateMilestoneProgress(state);
      syncTodayStepsFromQuests(state);
      touchActiveDay(state.momentum, nowIso);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    this.emitStateEvent(state);
    return { ok: true, state, plannerModel: plan.plannerModel };
  }

  async addQuest(input: {
    title: string;
    description?: string;
    difficulty?: StepDifficulty;
    milestoneId?: string;
  }): Promise<{ ok: true; quest: QuestTodoItem; state: PfadState }> {
    const title = (input.title || "").trim();
    if (!title) {
      throw new PfadHttpError(400, "Missing 'title' field.");
    }

    const difficulty: StepDifficulty = isStepDifficulty(input.difficulty)
      ? input.difficulty
      : "steady";

    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();
    let createdQuest!: QuestTodoItem;

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      normalizeQuestOrder(state.quests);

      createdQuest = {
        id: `q-${crypto.randomUUID().slice(0, 8)}`,
        title,
        description: (input.description ?? "").trim(),
        order: state.quests.length,
        difficulty,
        status: "pending",
        ...(input.milestoneId?.trim() ? { milestoneId: input.milestoneId.trim() } : {}),
      };

      state.quests.push(createdQuest);
      recalculateMilestoneProgress(state);
      syncTodayStepsFromQuests(state);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    this.emitStateEvent(state);
    return { ok: true, quest: createdQuest, state };
  }

  async replaceQuests(quests: QuestTodoItem[]): Promise<{ ok: true; state: PfadState }> {
    if (!Array.isArray(quests)) {
      throw new PfadHttpError(400, "Expected 'quests' array.");
    }

    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      const existingById = new Map(state.quests.map((q) => [q.id, q]));

      state.quests = quests
        .filter((q) => q && typeof q.title === "string" && q.title.trim().length > 0)
        .map((q, idx): QuestTodoItem => {
          const prev = q.id ? existingById.get(q.id) : undefined;
          const id =
            typeof q.id === "string" && q.id.trim()
              ? q.id.trim()
              : `q-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`;
          const difficulty: StepDifficulty = isStepDifficulty(q.difficulty)
            ? q.difficulty
            : prev?.difficulty ?? "steady";
          const status: StepStatus = isStepStatus(q.status)
            ? q.status
            : prev?.status ?? "pending";

          return {
            id,
            title: q.title.trim(),
            description: typeof q.description === "string" ? q.description.trim() : "",
            order: idx,
            difficulty,
            status,
            ...(typeof q.milestoneId === "string" && q.milestoneId.trim()
              ? { milestoneId: q.milestoneId.trim() }
              : {}),
            ...(typeof q.artifactName === "string" && q.artifactName.trim()
              ? { artifactName: sanitizeArtifactName(q.artifactName) }
              : prev?.artifactName
                ? { artifactName: prev.artifactName }
                : {}),
            ...(q.completedAt
              ? { completedAt: q.completedAt }
              : status !== "pending" && prev?.completedAt
                ? { completedAt: prev.completedAt }
                : {}),
            ...(typeof q.partialNote === "string"
              ? { partialNote: q.partialNote }
              : prev?.partialNote
                ? { partialNote: prev.partialNote }
                : {}),
            ...(q.screenshot
              ? { screenshot: q.screenshot }
              : prev?.screenshot
                ? { screenshot: prev.screenshot }
                : {}),
          };
        });

      recalculateMilestoneProgress(state);
      syncTodayStepsFromQuests(state);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    this.emitStateEvent(state);
    return { ok: true, state };
  }

  async patchQuest(
    questId: string,
    patch: {
      title?: string;
      description?: string;
      difficulty?: StepDifficulty;
      status?: StepStatus;
      order?: number;
      partialNote?: string;
      milestoneId?: string | null;
    },
  ): Promise<{ found: boolean; quest?: QuestTodoItem; state: PfadState }> {
    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();
    let found = false;
    let updatedQuest: QuestTodoItem | undefined;

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      normalizeQuestOrder(state.quests);

      const idx = state.quests.findIndex((q) => q.id === questId);
      if (idx === -1) return;
      found = true;

      const quest = state.quests[idx];

      if (typeof patch.title === "string" && patch.title.trim()) {
        quest.title = patch.title.trim();
      }
      if (typeof patch.description === "string") {
        quest.description = patch.description.trim();
      }
      if (patch.difficulty !== undefined && isStepDifficulty(patch.difficulty)) {
        quest.difficulty = patch.difficulty;
      }
      if (patch.milestoneId === null || patch.milestoneId === "") {
        delete quest.milestoneId;
      } else if (typeof patch.milestoneId === "string") {
        quest.milestoneId = patch.milestoneId.trim();
      }
      if (typeof patch.partialNote === "string") {
        quest.partialNote = patch.partialNote;
      }

      if (patch.status !== undefined && isStepStatus(patch.status)) {
        const prev = quest.status;
        quest.status = patch.status;
        if (patch.status === "completed") {
          quest.completedAt = nowIso;
          if (prev !== "completed") {
            state.momentum.completedSteps += 1;
            if (state.goal) awardXp(state.goal, 35);
          }
          touchActiveDay(state.momentum, nowIso);
        } else if (patch.status === "partial") {
          quest.completedAt = nowIso;
          if (prev === "pending") {
            state.momentum.partialSteps += 1;
            if (state.goal) awardXp(state.goal, 20);
          }
          touchActiveDay(state.momentum, nowIso);
        } else {
          delete quest.completedAt;
        }
      }

      if (typeof patch.order === "number" && Number.isFinite(patch.order)) {
        const [moved] = state.quests.splice(idx, 1);
        const clamped = Math.max(0, Math.min(state.quests.length, Math.floor(patch.order)));
        state.quests.splice(clamped, 0, moved);
        for (let i = 0; i < state.quests.length; i++) {
          state.quests[i].order = i;
        }
      }

      recalculateMilestoneProgress(state);
      syncTodayStepsFromQuests(state);
      state.updatedAt = nowIso;
      updatedQuest = { ...quest };
    }, context);

    const state = await this.getPfadState();
    if (found) {
      this.emitStateEvent(state);
    }
    return { found, quest: updatedQuest, state };
  }

  async deleteQuest(questId: string): Promise<{ found: boolean; state: PfadState }> {
    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();
    let found = false;

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      const idx = state.quests.findIndex((q) => q.id === questId);
      if (idx === -1) return;
      found = true;

      state.quests.splice(idx, 1);
      for (let i = 0; i < state.quests.length; i++) {
        state.quests[i].order = i;
      }

      recalculateMilestoneProgress(state);
      syncTodayStepsFromQuests(state);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    if (found) {
      this.emitStateEvent(state);
    }
    return { found, state };
  }

  async attachQuestScreenshot(
    questId: string,
    input: {
      bytes: Uint8Array;
      mimeType: string;
      filename?: string;
      caption?: string;
    },
  ): Promise<{
    found: boolean;
    screenshot?: TaskScreenshotDTO;
    boxUploaded?: boolean;
    boxWarning?: string;
    state: PfadState;
  }> {
    const existingState = await this.getPfadState();
    if (!existingState.quests.some((q) => q.id === questId)) {
      return { found: false, state: existingState };
    }

    const saved = await saveQuestScreenshot(this.config, {
      questId,
      bytes: input.bytes,
      mimeType: input.mimeType,
      filename: input.filename,
      caption: input.caption,
    });

    const context = BACKGROUND_CONTEXT;
    const nowIso = new Date().toISOString();

    await this.root.commit(async (tx) => {
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      const quest = state.quests.find((q) => q.id === questId);
      if (!quest) return;
      quest.screenshot = saved.screenshot;
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    this.emitStateEvent(state);

    return {
      found: true,
      screenshot: saved.screenshot,
      boxUploaded: saved.boxUploaded,
      ...(saved.boxWarning ? { boxWarning: saved.boxWarning } : {}),
      state,
    };
  }

  async getFullSnapshot(): Promise<FullSnapshotDTO> {
    const context = BACKGROUND_CONTEXT;
    const [state, live, entriesPage, connectors] = await Promise.all([
      this.getPfadState(),
      this.harness.snapshot(LiveDoc, this.root.id, context),
      this.root.entries({ order: "descending" }, 80, undefined, context),
      this.getCachedConnectors(),
    ]);
    const { providers } = await probeProviders(this.config, connectors);
    const orderedEntries = [...entriesPage.items].reverse();

    return {
      state,
      artifacts: listArtifacts(this.config.artifactsDir),
      messages: entriesToChatMessages(orderedEntries),
      live: buildLiveDTO(live),
      provider: state.settings.selectedProvider,
      model: state.settings.agentModel,
      plannerModel: state.settings.plannerModel,
      providers,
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
      const state = ensurePfadStateFields(
        await tx.doc(PfadStateDoc, this.root.id),
        defaultSettingsState(this.config),
      );
      const quest = state.quests.find((q) => q.id === stepId);
      const legacyStep = !quest ? state.todaySteps.find((s) => s.id === stepId) : undefined;
      const target = quest ?? legacyStep;
      if (!target) return;
      found = true;

      const prev = target.status;
      target.status = status;

      if (status === "completed") {
        target.completedAt = nowIso;
        if (prev !== "completed") {
          state.momentum.completedSteps += 1;
          if (state.goal) awardXp(state.goal, 35);
        }
      } else if (status === "partial") {
        target.completedAt = nowIso;
        if (prev === "pending") {
          state.momentum.partialSteps += 1;
          if (state.goal) awardXp(state.goal, 20);
        }
      } else {
        delete target.completedAt;
      }

      if (note !== undefined) {
        target.partialNote = note;
      }

      const hasLinkedQuests = state.quests.some((q) => Boolean(q.milestoneId));
      if (hasLinkedQuests) {
        recalculateMilestoneProgress(state);
      } else if (status === "completed" && prev !== "completed") {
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

      if (quest) {
        syncTodayStepsFromQuests(state);
      }
      touchActiveDay(state.momentum, nowIso);
      state.updatedAt = nowIso;
    }, context);

    const state = await this.getPfadState();
    if (found) {
      this.emitStateEvent(state);
    }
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
