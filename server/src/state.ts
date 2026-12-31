import fs from "node:fs";
import path from "node:path";
import { defineDoc, type EntryRecord, AssistantEntry, ResetEntry, UserEntry } from "@earendil-works/pi-durable";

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

export type PfadState = {
  goal: GoalState | null;
  milestones: MilestoneItem[];
  todaySteps: TodayStepItem[];
  momentum: MomentumState;
  scheduledCheckins: ScheduledCheckinItem[];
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

export const PfadStateDoc = defineDoc<PfadState>({
  kind: "pfad.state",
  version: 1,
  scope: "conversation",
  history: "latest",
  fork: "current",
  initial: () => ({
    goal: null,
    milestones: [],
    todaySteps: [],
    momentum: {
      activeDays: 0,
      completedSteps: 0,
      partialSteps: 0,
    },
    scheduledCheckins: [],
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
