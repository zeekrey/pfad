import fs from "node:fs";
import path from "node:path";
import {
  AssistantEntry,
  ResetEntry,
  UserEntry,
  defineDoc,
  type EntryRecord,
} from "@earendil-works/pi-durable";
import {
  isModelProviderId,
  type ModelProviderId,
  type PfadConfig,
} from "./config.js";

export type StepDifficulty = "gentle" | "steady" | "stretch";
export type StepStatus = "pending" | "completed" | "partial";
export type MilestoneStatus = "upcoming" | "active" | "completed";
export type EnergyLevel = "low" | "medium" | "high";

export type GoalState = {
  title: string;
  description: string;
  level: number;
  levelTitle: string;
  xp: number;
  nextLevelXp: number;
  createdAt: string;
};

export type MilestoneItem = {
  id: string;
  title: string;
  description: string;
  progress: number;
  status: MilestoneStatus;
};

export type TaskScreenshotDTO = {
  id: string;
  filename: string;
  boxFileId?: string;
  boxWebUrl?: string;
  storage: "box" | "local" | "box+local";
  uploadedAt: string;
  caption?: string;
};

export type QuestTodoItem = {
  id: string;
  title: string;
  description: string;
  order: number;
  difficulty: StepDifficulty;
  status: StepStatus;
  milestoneId?: string;
  artifactName?: string;
  completedAt?: string;
  partialNote?: string;
  screenshot?: TaskScreenshotDTO;
};

export type TodayStepItem = {
  id: string;
  title: string;
  description: string;
  durationMinutes: number;
  difficulty: StepDifficulty;
  status: StepStatus;
  artifactName?: string;
  completedAt?: string;
  partialNote?: string;
};

export type MomentumState = {
  activeDays: number;
  completedSteps: number;
  partialSteps: number;
  lastCheckinAt?: string;
  lastActiveDate?: string;
  energyLevel?: EnergyLevel;
  coachNote?: string;
};

export type ScheduledCheckinItem = {
  id: string;
  taskId?: string;
  label: string;
  scheduledFor: string;
  status: "scheduled" | "delivered" | "cancelled";
};

export type PfadSettingsState = {
  selectedProvider: ModelProviderId;
  plannerModel: string;
  agentModel: string;
};

export type PfadState = {
  goal: GoalState | null;
  milestones: MilestoneItem[];
  quests: QuestTodoItem[];
  todaySteps: TodayStepItem[];
  momentum: MomentumState;
  scheduledCheckins: ScheduledCheckinItem[];
  customInstructions: string;
  settings: PfadSettingsState;
  updatedAt: string;
};

export interface ArtifactInfo {
  name: string;
  title: string;
  mimeType: string;
  sizeBytes: number;
  updatedAt: string;
}

export interface ChatMessageDTO {
  id: string;
  role: "user" | "assistant" | "system";
  text: string;
  timestamp: string;
  toolNames?: string[];
}

export const LEVEL_TITLES = [
  "First Footstep",
  "Finding Rhythm",
  "Steady Stride",
  "Building Craft",
  "Deepening Flow",
  "Quiet Mastery",
  "Trailblazer",
] as const;

export function defaultSettingsState(config?: PfadConfig): PfadSettingsState {
  const provider: ModelProviderId = config?.defaultProvider ?? "openrouter";
  const defaults = config?.providerModels[provider];
  return {
    selectedProvider: provider,
    plannerModel: defaults?.plannerModel ?? "openai/gpt-6.2-sol",
    agentModel: defaults?.agentModel ?? config?.modelId ?? "openai/gpt-6-luna",
  };
}

export function xpForLevel(level: number): number {
  return 100 + Math.max(0, level - 1) * 75;
}

export function levelTitleFor(level: number): string {
  const index = Math.min(Math.max(level - 1, 0), LEVEL_TITLES.length - 1);
  return LEVEL_TITLES[index];
}

export function awardXp(goal: GoalState, delta: number): void {
  if (delta <= 0) return;
  goal.xp += delta;
  while (goal.xp >= goal.nextLevelXp) {
    goal.xp -= goal.nextLevelXp;
    goal.level += 1;
    goal.nextLevelXp = xpForLevel(goal.level);
    goal.levelTitle = levelTitleFor(goal.level);
  }
}

export function touchActiveDay(momentum: MomentumState, nowIso: string): void {
  const day = nowIso.slice(0, 10);
  if (momentum.lastActiveDate !== day) {
    momentum.activeDays += 1;
    momentum.lastActiveDate = day;
  }
  momentum.lastCheckinAt = nowIso;
}

export function defaultDurationForDifficulty(difficulty: StepDifficulty): number {
  switch (difficulty) {
    case "gentle":
      return 10;
    case "stretch":
      return 30;
    case "steady":
    default:
      return 20;
  }
}

export function isStepDifficulty(value: unknown): value is StepDifficulty {
  return value === "gentle" || value === "steady" || value === "stretch";
}

export function isStepStatus(value: unknown): value is StepStatus {
  return value === "pending" || value === "completed" || value === "partial";
}

export function normalizeQuestOrder(quests: QuestTodoItem[]): void {
  quests.sort((a, b) => a.order - b.order);
  for (let i = 0; i < quests.length; i++) {
    quests[i].order = i;
  }
}

export function syncTodayStepsFromQuests(state: PfadState): void {
  if (!Array.isArray(state.quests)) {
    state.quests = [];
  }
  normalizeQuestOrder(state.quests);

  const existingDurations = new Map<string, number>();
  for (const step of state.todaySteps ?? []) {
    if (step?.id && typeof step.durationMinutes === "number") {
      existingDurations.set(step.id, step.durationMinutes);
    }
  }

  const pending = state.quests.filter((q) => q.status === "pending");
  const mirrorSource =
    pending.length > 0 ? pending.slice(0, 3) : state.quests.slice(Math.max(0, state.quests.length - 3));

  state.todaySteps = mirrorSource.map((q) => ({
    id: q.id,
    title: q.title,
    description: q.description,
    durationMinutes: existingDurations.get(q.id) ?? defaultDurationForDifficulty(q.difficulty),
    difficulty: q.difficulty,
    status: q.status,
    ...(q.artifactName ? { artifactName: q.artifactName } : {}),
    ...(q.completedAt ? { completedAt: q.completedAt } : {}),
    ...(q.partialNote ? { partialNote: q.partialNote } : {}),
  }));
}

export function recalculateMilestoneProgress(state: PfadState): void {
  if (!Array.isArray(state.milestones) || state.milestones.length === 0) return;
  if (!Array.isArray(state.quests)) return;

  const hasAnyLinkedQuest = state.quests.some((q) => Boolean(q.milestoneId));
  if (!hasAnyLinkedQuest) return;

  let firstIncompleteIdx = -1;

  for (let i = 0; i < state.milestones.length; i++) {
    const ms = state.milestones[i];
    const linked = state.quests.filter((q) => q.milestoneId === ms.id);
    if (linked.length > 0) {
      let score = 0;
      for (const q of linked) {
        if (q.status === "completed") score += 1;
        else if (q.status === "partial") score += 0.5;
      }
      ms.progress = Math.min(100, Math.round((score / linked.length) * 100));
      if (ms.progress >= 100) {
        ms.status = "completed";
      } else {
        if (firstIncompleteIdx === -1) firstIncompleteIdx = i;
        ms.status = ms.progress > 0 ? "active" : "upcoming";
      }
    } else if (ms.status !== "completed" && firstIncompleteIdx === -1) {
      firstIncompleteIdx = i;
    }
  }

  if (
    firstIncompleteIdx !== -1 &&
    !state.milestones.some((m) => m.status === "active")
  ) {
    state.milestones[firstIncompleteIdx].status = "active";
  }
}

/**
 * In-place backwards-compatible normalizer for a mutable Pi Durable PfadStateDoc.
 * Safely backfills `quests`, `customInstructions`, and `settings` for existing SQLite DBs.
 */
export function ensurePfadStateFields(
  state: PfadState,
  defaults?: PfadSettingsState,
): PfadState {
  const fallbackSettings = defaults ?? defaultSettingsState();

  if (state.goal === undefined) {
    state.goal = null;
  }
  if (!Array.isArray(state.milestones)) {
    state.milestones = [];
  }
  if (!Array.isArray(state.todaySteps)) {
    state.todaySteps = [];
  }
  if (!Array.isArray(state.quests)) {
    state.quests = state.todaySteps.map((step, idx) => ({
      id: step.id,
      title: step.title,
      description: step.description,
      order: idx,
      difficulty: isStepDifficulty(step.difficulty) ? step.difficulty : "steady",
      status: isStepStatus(step.status) ? step.status : "pending",
      ...(step.artifactName ? { artifactName: step.artifactName } : {}),
      ...(step.completedAt ? { completedAt: step.completedAt } : {}),
      ...(step.partialNote ? { partialNote: step.partialNote } : {}),
    }));
  }
  if (!state.momentum || typeof state.momentum !== "object") {
    state.momentum = {
      activeDays: 0,
      completedSteps: 0,
      partialSteps: 0,
    };
  }
  if (!Array.isArray(state.scheduledCheckins)) {
    state.scheduledCheckins = [];
  }
  if (typeof state.customInstructions !== "string") {
    state.customInstructions = "";
  }
  if (!state.settings || typeof state.settings !== "object") {
    state.settings = { ...fallbackSettings };
  } else {
    if (!isModelProviderId(state.settings.selectedProvider)) {
      state.settings.selectedProvider = fallbackSettings.selectedProvider;
    }
    if (typeof state.settings.plannerModel !== "string" || !state.settings.plannerModel.trim()) {
      state.settings.plannerModel = fallbackSettings.plannerModel;
    }
    if (typeof state.settings.agentModel !== "string" || !state.settings.agentModel.trim()) {
      state.settings.agentModel = fallbackSettings.agentModel;
    }
  }
  if (typeof state.updatedAt !== "string") {
    state.updatedAt = new Date().toISOString();
  }
  return state;
}

/**
 * Pure read-side normalizer returning a fresh complete `PfadState` even when reading
 * a legacy persisted document that predates `quests`, `customInstructions`, or `settings`.
 */
export function normalizePfadState(
  raw: Partial<PfadState> | null | undefined,
  defaults?: PfadSettingsState,
): PfadState {
  const fallbackSettings = defaults ?? defaultSettingsState();
  const base: PfadState = {
    goal: raw?.goal ?? null,
    milestones: Array.isArray(raw?.milestones) ? raw.milestones.map((m) => ({ ...m })) : [],
    quests: Array.isArray(raw?.quests)
      ? raw.quests.map((q, idx) => ({
          ...q,
          order: typeof q.order === "number" ? q.order : idx,
          difficulty: isStepDifficulty(q.difficulty) ? q.difficulty : "steady",
          status: isStepStatus(q.status) ? q.status : "pending",
          ...(q.screenshot ? { screenshot: { ...q.screenshot } } : {}),
        }))
      : Array.isArray(raw?.todaySteps)
        ? raw.todaySteps.map((step, idx) => ({
            id: step.id,
            title: step.title,
            description: step.description,
            order: idx,
            difficulty: isStepDifficulty(step.difficulty) ? step.difficulty : "steady",
            status: isStepStatus(step.status) ? step.status : "pending",
            ...(step.artifactName ? { artifactName: step.artifactName } : {}),
            ...(step.completedAt ? { completedAt: step.completedAt } : {}),
            ...(step.partialNote ? { partialNote: step.partialNote } : {}),
          }))
        : [],
    todaySteps: Array.isArray(raw?.todaySteps) ? raw.todaySteps.map((s) => ({ ...s })) : [],
    momentum: raw?.momentum
      ? {
          activeDays: raw.momentum.activeDays ?? 0,
          completedSteps: raw.momentum.completedSteps ?? 0,
          partialSteps: raw.momentum.partialSteps ?? 0,
          ...(raw.momentum.lastCheckinAt ? { lastCheckinAt: raw.momentum.lastCheckinAt } : {}),
          ...(raw.momentum.lastActiveDate ? { lastActiveDate: raw.momentum.lastActiveDate } : {}),
          ...(raw.momentum.energyLevel ? { energyLevel: raw.momentum.energyLevel } : {}),
          ...(raw.momentum.coachNote ? { coachNote: raw.momentum.coachNote } : {}),
        }
      : { activeDays: 0, completedSteps: 0, partialSteps: 0 },
    scheduledCheckins: Array.isArray(raw?.scheduledCheckins)
      ? raw.scheduledCheckins.map((c) => ({ ...c }))
      : [],
    customInstructions: typeof raw?.customInstructions === "string" ? raw.customInstructions : "",
    settings: {
      selectedProvider: isModelProviderId(raw?.settings?.selectedProvider)
        ? raw.settings.selectedProvider
        : fallbackSettings.selectedProvider,
      plannerModel:
        typeof raw?.settings?.plannerModel === "string" && raw.settings.plannerModel.trim()
          ? raw.settings.plannerModel
          : fallbackSettings.plannerModel,
      agentModel:
        typeof raw?.settings?.agentModel === "string" && raw.settings.agentModel.trim()
          ? raw.settings.agentModel
          : fallbackSettings.agentModel,
    },
    updatedAt: typeof raw?.updatedAt === "string" ? raw.updatedAt : new Date().toISOString(),
  };

  normalizeQuestOrder(base.quests);
  if (base.quests.length > 0 && base.todaySteps.length === 0) {
    syncTodayStepsFromQuests(base);
  }
  return base;
}

export const PfadStateDoc = defineDoc<PfadState>({
  kind: "pfad.state",
  version: 1,
  scope: "conversation",
  history: "latest",
  fork: "current",
  initial: () => ({
    goal: null,
    milestones: [],
    quests: [],
    todaySteps: [],
    momentum: {
      activeDays: 0,
      completedSteps: 0,
      partialSteps: 0,
    },
    scheduledCheckins: [],
    customInstructions: "",
    settings: defaultSettingsState(),
    updatedAt: new Date().toISOString(),
  }),
  checkpointWhen: (_value, _ops, info) => info.deltasSinceBase >= 20,
});

export function sanitizeArtifactName(name: string): string {
  const base = path.basename(name).replace(/[^a-zA-Z0-9._-]/g, "-");
  if (!base || base === "." || base === "..") {
    return `artifact-${Date.now()}.md`;
  }
  return base;
}

export function mimeTypeForFile(filename: string): string {
  const ext = path.extname(filename).toLowerCase();
  switch (ext) {
    case ".md":
    case ".markdown":
      return "text/markdown; charset=utf-8";
    case ".html":
    case ".htm":
      return "text/html; charset=utf-8";
    case ".json":
      return "application/json; charset=utf-8";
    case ".svg":
      return "image/svg+xml";
    case ".css":
      return "text/css; charset=utf-8";
    case ".png":
      return "image/png";
    case ".jpg":
    case ".jpeg":
      return "image/jpeg";
    case ".webp":
      return "image/webp";
    case ".heic":
      return "image/heic";
    case ".gif":
      return "image/gif";
    case ".txt":
    default:
      return "text/plain; charset=utf-8";
  }
}

export function listArtifacts(artifactsDir: string): ArtifactInfo[] {
  if (!fs.existsSync(artifactsDir)) return [];
  const entries = fs.readdirSync(artifactsDir, { withFileTypes: true });
  const results: ArtifactInfo[] = [];

  for (const entry of entries) {
    if (!entry.isFile() || entry.name.startsWith(".")) continue;
    const fullPath = path.join(artifactsDir, entry.name);
    const stat = fs.statSync(fullPath);
    let title = entry.name.replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ");
    try {
      const preview = fs.readFileSync(fullPath, "utf8").slice(0, 400);
      const heading = preview.match(/^#\s+(.+)$/m) || preview.match(/<title>(.+?)<\/title>/i);
      if (heading?.[1]) {
        title = heading[1].trim();
      }
    } catch {
      // ignore unreadable preview
    }

    results.push({
      name: entry.name,
      title,
      mimeType: mimeTypeForFile(entry.name),
      sizeBytes: stat.size,
      updatedAt: stat.mtime.toISOString(),
    });
  }

  return results.sort((a, b) => b.updatedAt.localeCompare(a.updatedAt));
}

export function extractTextFromContent(content: unknown): string {
  if (typeof content === "string") return content;
  if (!Array.isArray(content)) return "";
  const parts: string[] = [];
  for (const block of content) {
    if (block && typeof block === "object" && "type" in block) {
      const typed = block as { type: string; text?: string };
      if (typed.type === "text" && typeof typed.text === "string") {
        parts.push(typed.text);
      }
    }
  }
  return parts.join("\n").trim();
}

export function extractToolNamesFromContent(content: unknown): string[] {
  if (!Array.isArray(content)) return [];
  const names: string[] = [];
  for (const block of content) {
    if (block && typeof block === "object" && "type" in block) {
      const typed = block as { type: string; name?: string };
      if (typed.type === "toolCall" && typeof typed.name === "string") {
        names.push(typed.name);
      }
    }
  }
  return names;
}

export function entriesToChatMessages(entries: readonly EntryRecord[]): ChatMessageDTO[] {
  let startIndex = 0;
  for (let i = entries.length - 1; i >= 0; i--) {
    if (ResetEntry.is(entries[i])) {
      startIndex = i + 1;
      break;
    }
  }

  const messages: ChatMessageDTO[] = [];

  for (const entry of entries.slice(startIndex)) {
    const firstMsg = entry.model?.[0];
    const msgTimestamp =
      firstMsg && "timestamp" in firstMsg && typeof firstMsg.timestamp === "number"
        ? firstMsg.timestamp
        : Date.now();
    const ts = new Date(msgTimestamp).toISOString();

    if (UserEntry.is(entry)) {
      const msg = entry.model?.[0];
      const text = extractTextFromContent(msg?.content);
      if (text) {
        messages.push({
          id: String(entry.id),
          role: "user",
          text,
          timestamp: ts,
        });
      }
      continue;
    }

    if (AssistantEntry.is(entry)) {
      const msg = entry.model?.[0];
      const text = extractTextFromContent(msg?.content);
      const toolNames = extractToolNamesFromContent(msg?.content);
      if (text) {
        messages.push({
          id: String(entry.id),
          role: "assistant",
          text,
          timestamp: ts,
          ...(toolNames.length > 0 ? { toolNames } : {}),
        });
      }
      continue;
    }

    if (entry.kind === "pfad.checkin_prompt") {
      const data = entry.data as { text?: string; timestamp?: string } | undefined;
      if (data?.text) {
        messages.push({
          id: String(entry.id),
          role: "assistant",
          text: data.text,
          timestamp: data.timestamp || ts,
        });
      }
    }
  }

  return messages;
}
