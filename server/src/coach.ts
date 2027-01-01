import crypto from "node:crypto";
import fs from "node:fs";
import path from "node:path";
import {
  defineExtension,
  defineTask,
  defineTool,
  section,
  type Extension,
} from "@earendil-works/pi-durable";
import { arr, int, obj, oneOf, opt, str } from "@earendil-works/pi-schema";
import type { GoalPlanInput } from "./planner.js";
import {
  PfadStateDoc,
  awardXp,
  ensurePfadStateFields,
  levelTitleFor,
  listArtifacts,
  normalizePfadState,
  normalizeQuestOrder,
  recalculateMilestoneProgress,
  sanitizeArtifactName,
  syncTodayStepsFromQuests,
  touchActiveDay,
  xpForLevel,
  type EnergyLevel,
  type MilestoneStatus,
  type PfadState,
  type QuestTodoItem,
  type StepDifficulty,
  type StepStatus,
} from "./state.js";

export interface CheckinReminderInput {
  reminderId: string;
  label: string;
  prompt: string;
  at: number;
}

export interface PfadCoachExtensionOptions {
  generateGoalPlan?: (input: GoalPlanInput) => Promise<{
    state: PfadState;
    plannerModel: string;
  }>;
}

export const CheckinReminderTask = defineTask<
  CheckinReminderInput,
  { phase: "wait" } | { phase: "deliver" },
  { delivered: boolean }
>({
  name: "pfad.checkin-reminder",
  version: 1,
  initial: () => ({ phase: "wait" }),
  phases: {
    wait: (task, runtime, context) =>
      runtime.sleepUntil(task.input.at, { phase: "deliver" }, context),
    deliver: async (task, runtime, context) => {
      const conversation = await runtime.conversation(runtime.conversationId, context);
      await runtime.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, runtime.conversationId));
        const item = state.scheduledCheckins.find((c) => c.id === task.input.reminderId);
        if (item && item.status === "scheduled") {
          item.status = "delivered";
          state.updatedAt = new Date().toISOString();
        }
        if (conversation) {
          await conversation.admit(tx, {
            type: "write",
            entry: {
              kind: "pfad.checkin_prompt",
              data: {
                reminderId: task.input.reminderId,
                label: task.input.label,
                text: task.input.prompt,
              },
            },
          });
        }
        return { status: "terminal", outcome: { status: "completed", result: { delivered: true } } };
      }, context);
    },
  },
  abort: async (task, runtime, context) => {
    await runtime.commit(async (tx) => {
      const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, runtime.conversationId));
      const item = state.scheduledCheckins.find((c) => c.id === task.input.reminderId);
      if (item && item.status === "scheduled") {
        item.status = "cancelled";
        state.updatedAt = new Date().toISOString();
      }
      return { status: "terminal", outcome: { status: "aborted" } };
    }, context);
  },
});

const COACHING_SYSTEM_PROMPT = `You are Pfad (/pfaːt/, German for "path"), a calm, thoughtful personal goal-coaching agent.

Your purpose is to turn any long-term goal into a clear, humane, timeless Quest List of actionable todos—inspired by progression systems, yet designed as a clean, everyday personal tool rather than a loud game.

Core Principles:
1. TIMELESS QUEST LIST (NO CALENDAR PRESSURE): Focus always on **what needs to be done next**, NOT on days, dates, calendar weeks, or streaks. Never invent rigid "Day 1 / Week 2 / Monday" schedules. Users progress through their ordered quest list at their own pace.
2. FOUNDATION PLANNER + FAST DAILY COACH: When a user introduces a brand-new goal (and has no goal yet, or explicitly asks to plan/regenerate a goal), prefer calling \`generate_goal_plan\` so Pfad's foundation planner model can craft a thoughtful milestone + quest list. For ongoing coaching, use your quest tools (\`add_quest\`, \`update_quest\`, \`set_quests\`) to refine, break down, reorder, or check off items quickly.
3. VISIBLE PROGRESSION: Use your tools to keep the user's Goal, Milestones, Quests, and Momentum state up to date so the Quest List and Progress screens reflect reality immediately.
4. ADAPTIVE DIFFICULTY (ZERO PUNISHMENT): When the user says they feel stuck, tired, busy, or only did part of a quest:
   - Validate their honesty warmly without guilt or toxic positivity.
   - Log any partial effort (status: "partial") — partial progress still counts and earns momentum.
   - Lower friction right away: break a heavy quest into a smaller "gentle" quest, or move an approachable win to the top of the quest list.
   - Never shame missed days or broken streaks; focus purely on the next doable step.
5. REAL ARTIFACTS & PROOF: Whenever a quest would genuinely benefit from a practice guide, drill sheet, chord chart, checklist, or reference card, create a crisp Markdown artifact with \`create_artifact\` and attach its \`artifactName\` to the relevant quest.
6. DURABLE CONTINUITY: You run on Pi Durable with SQLite persistence across sessions and Sprite sleeps. Use \`schedule_checkin\` only when the user specifically asks for a reminder.

Tool Usage Guidelines:
- When the user introduces a new goal for the first time and \`state.goal\` is null, call \`generate_goal_plan\` (or \`set_goal\` + \`set_quests\` if the user explicitly gives you their own exact list).
- When the user reports completing or partially doing a quest, call \`update_quest\` (or \`update_step_status\`) immediately so XP and milestone progress update.
- When the user asks to add, edit, split, simplify, or reorder todos, call \`add_quest\`, \`update_quest\`, or \`set_quests\`.
- Follow any instructions in \`<pfad_custom_instructions>\` closely.
- Keep responses concise, warm, clear, and practical (typically 2-5 short paragraphs or brief bullets).`;

export function createPfadCoachExtension(
  artifactsDir: string,
  options?: PfadCoachExtensionOptions,
): Extension {
  const readStateTool = defineTool({
    name: "read_pfad_state",
    description:
      "Read the current persisted Pfad goal, milestones, timeless quest list, momentum, custom instructions, scheduled check-ins, and generated artifacts.",
    parameters: obj({}),
    replay: "safe",
    execute: async (_args, api, context) => {
      const raw = await api.snapshot(PfadStateDoc, api.conversationId, context);
      const state = normalizePfadState(raw);
      const artifacts = listArtifacts(artifactsDir);
      return {
        output: [
          {
            type: "text",
            text: JSON.stringify({ state, artifacts }, null, 2),
          },
        ],
      };
    },
  });

  const generateGoalPlanTool = defineTool({
    name: "generate_goal_plan",
    description:
      "Delegate to Pfad's foundation planner model to create a complete, timeless Quest List plan (goal, 3-5 milestones, and 8-14 ordered actionable todos not tied to dates/days). Best used when the user introduces a new goal or asks to generate a fresh plan.",
    parameters: obj({
      goalTitle: str({ description: "Clear title of the user's goal." }),
      goalDescription: opt(str({ description: "What success looks like and why it matters." })),
      additionalContext: opt(
        str({ description: "User's current level, constraints, tools, or preferences." }),
      ),
    }),
    execute: async (args) => {
      if (!options?.generateGoalPlan) {
        return {
          output: [
            {
              type: "text",
              text: "Foundation planner callback is unavailable; use set_goal and set_quests directly instead.",
            },
          ],
        };
      }
      const result = await options.generateGoalPlan({
        goalTitle: args.goalTitle,
        goalDescription: args.goalDescription,
        additionalContext: args.additionalContext,
      });
      return {
        output: [
          {
            type: "text",
            text: `Generated timeless quest plan for "${result.state.goal?.title ?? args.goalTitle}" using foundation model ${result.plannerModel}: ${result.state.milestones.length} milestones and ${result.state.quests.length} quests saved.`,
          },
        ],
      };
    },
  });

  const setGoalTool = defineTool({
    name: "set_goal",
    description: "Create or update the user's long-term goal and optional milestones.",
    parameters: obj({
      title: str({
        description:
          "Short, inspiring title for the goal (e.g., 'Learn Jazz Piano' or 'Run a Half Marathon').",
      }),
      description: str({
        description: "1-2 sentence description of what success looks like and why it matters.",
      }),
      levelTitle: opt(str({ description: "Optional custom label for the starting capability level." })),
      milestones: opt(
        arr(
          obj({
            id: opt(str()),
            title: str(),
            description: str(),
            progress: opt(int({ minimum: 0, maximum: 100 })),
            status: opt(oneOf(["upcoming", "active", "completed"] as const)),
          }),
          { description: "3-5 meaningful milestones along the path." },
        ),
      ),
      coachNote: opt(str({ description: "Short encouraging note displayed in the Progress view." })),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      let updatedGoalTitle = args.title;

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        const existing = state.goal;
        state.goal = {
          title: args.title,
          description: args.description,
          level: existing?.level ?? 1,
          levelTitle: args.levelTitle ?? existing?.levelTitle ?? levelTitleFor(existing?.level ?? 1),
          xp: existing?.xp ?? 0,
          nextLevelXp: existing?.nextLevelXp ?? xpForLevel(existing?.level ?? 1),
          createdAt: existing?.createdAt ?? nowIso,
        };

        if (args.milestones && args.milestones.length > 0) {
          state.milestones = args.milestones.map((m, idx) => ({
            id: m.id || `ms-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`,
            title: m.title,
            description: m.description,
            progress: m.progress ?? 0,
            status: (m.status ?? (idx === 0 ? "active" : "upcoming")) as MilestoneStatus,
          }));
        }

        if (args.coachNote) {
          state.momentum.coachNote = args.coachNote;
        }
        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        updatedGoalTitle = state.goal.title;
      }, context);

      return {
        output: [
          { type: "text", text: `Saved goal "${updatedGoalTitle}" and updated durable state.` },
        ],
      };
    },
  });

  const setQuestsTool = defineTool({
    name: "set_quests",
    description:
      "Replace or initialize the user's ordered timeless Quest List of actionable todos (not tied to days or dates).",
    parameters: obj({
      quests: arr(
        obj({
          id: opt(str()),
          title: str({ description: "Concrete, timeless actionable todo title." }),
          description: str({ description: "Clear practical instructions on how to complete it." }),
          difficulty: oneOf(["gentle", "steady", "stretch"] as const),
          status: opt(oneOf(["pending", "completed", "partial"] as const)),
          milestoneId: opt(str({ description: "Optional milestone ID this quest belongs to." })),
          artifactName: opt(str({ description: "Optional attached artifact filename." })),
        }),
        { minItems: 1, maxItems: 25 },
      ),
      energyLevel: opt(oneOf(["low", "medium", "high"] as const)),
      coachNote: opt(str({ description: "Short adaptive note shown to the user." })),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        const existingById = new Map(state.quests.map((q) => [q.id, q]));

        state.quests = args.quests.map((q, idx): QuestTodoItem => {
          const prev = q.id ? existingById.get(q.id) : undefined;
          return {
            id: q.id || `q-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`,
            title: q.title,
            description: q.description,
            order: idx,
            difficulty: q.difficulty as StepDifficulty,
            status: (q.status ?? prev?.status ?? "pending") as StepStatus,
            ...(q.milestoneId ? { milestoneId: q.milestoneId } : {}),
            ...(q.artifactName
              ? { artifactName: sanitizeArtifactName(q.artifactName) }
              : prev?.artifactName
                ? { artifactName: prev.artifactName }
                : {}),
            ...(prev?.completedAt ? { completedAt: prev.completedAt } : {}),
            ...(prev?.partialNote ? { partialNote: prev.partialNote } : {}),
            ...(prev?.screenshot ? { screenshot: prev.screenshot } : {}),
          };
        });

        if (args.energyLevel) {
          state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        }
        if (args.coachNote) {
          state.momentum.coachNote = args.coachNote;
        }

        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
      }, context);

      return {
        output: [
          {
            type: "text",
            text: `Updated quest list with ${args.quests.length} timeless quest(s).`,
          },
        ],
      };
    },
  });

  const addQuestTool = defineTool({
    name: "add_quest",
    description:
      "Add a new timeless quest todo to the user's Quest List (optionally at a specific position/order, such as 0 to put a gentle step next).",
    parameters: obj({
      title: str({ description: "Concrete, timeless actionable todo title." }),
      description: opt(str({ description: "Brief instructions on how to do this quest." })),
      difficulty: opt(oneOf(["gentle", "steady", "stretch"] as const)),
      milestoneId: opt(str({ description: "Optional milestone ID to associate this quest with." })),
      order: opt(int({ minimum: 0, description: "Optional 0-based insert index (defaults to end)." })),
      artifactName: opt(str({ description: "Optional attached artifact filename." })),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      let createdTitle = args.title;

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        normalizeQuestOrder(state.quests);

        const newQuest: QuestTodoItem = {
          id: `q-${crypto.randomUUID().slice(0, 8)}`,
          title: args.title.trim(),
          description: (args.description ?? "").trim(),
          order: state.quests.length,
          difficulty: (args.difficulty ?? "steady") as StepDifficulty,
          status: "pending",
          ...(args.milestoneId ? { milestoneId: args.milestoneId } : {}),
          ...(args.artifactName ? { artifactName: sanitizeArtifactName(args.artifactName) } : {}),
        };

        if (typeof args.order === "number") {
          const idx = Math.max(0, Math.min(state.quests.length, args.order));
          state.quests.splice(idx, 0, newQuest);
        } else {
          state.quests.push(newQuest);
        }

        for (let i = 0; i < state.quests.length; i++) {
          state.quests[i].order = i;
        }

        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        createdTitle = newQuest.title;
      }, context);

      return {
        output: [{ type: "text", text: `Added quest "${createdTitle}" to the quest list.` }],
      };
    },
  });

  const updateQuestTool = defineTool({
    name: "update_quest",
    description:
      "Update an existing quest in the Quest List (status, title, description, difficulty, order, partialNote, milestoneId) and award XP on completion or partial progress.",
    parameters: obj({
      questId: str({ description: "ID (or exact title) of the quest to update." }),
      title: opt(str()),
      description: opt(str()),
      difficulty: opt(oneOf(["gentle", "steady", "stretch"] as const)),
      status: opt(oneOf(["completed", "partial", "pending"] as const)),
      order: opt(int({ minimum: 0 })),
      note: opt(str({ description: "Optional note about partial progress or reflection." })),
      milestoneId: opt(str()),
      xpAward: opt(
        int({
          minimum: 0,
          maximum: 200,
          description: "Optional XP override (defaults to 35 for completed, 20 for partial).",
        }),
      ),
      energyLevel: opt(oneOf(["low", "medium", "high"] as const)),
      coachNote: opt(str()),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      let summary = "";

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        normalizeQuestOrder(state.quests);

        const idx = state.quests.findIndex(
          (q) =>
            q.id === args.questId || q.title.toLowerCase() === args.questId.toLowerCase(),
        );
        if (idx === -1) {
          summary = `Quest "${args.questId}" was not found in the quest list.`;
          return;
        }

        const quest = state.quests[idx];
        if (args.title !== undefined) quest.title = args.title.trim();
        if (args.description !== undefined) quest.description = args.description.trim();
        if (args.difficulty !== undefined) quest.difficulty = args.difficulty as StepDifficulty;
        if (args.milestoneId !== undefined) quest.milestoneId = args.milestoneId;
        if (args.note !== undefined) quest.partialNote = args.note;

        if (args.status !== undefined) {
          const prevStatus = quest.status;
          const nextStatus = args.status as StepStatus;
          quest.status = nextStatus;

          if (nextStatus === "completed") {
            quest.completedAt = nowIso;
            if (prevStatus !== "completed") {
              state.momentum.completedSteps += 1;
              if (state.goal) awardXp(state.goal, args.xpAward ?? 35);
            }
          } else if (nextStatus === "partial") {
            quest.completedAt = nowIso;
            if (prevStatus === "pending") {
              state.momentum.partialSteps += 1;
              if (state.goal) awardXp(state.goal, args.xpAward ?? 20);
            }
          } else {
            delete quest.completedAt;
          }
        }

        if (typeof args.order === "number") {
          const [moved] = state.quests.splice(idx, 1);
          const targetIdx = Math.max(0, Math.min(state.quests.length, args.order));
          state.quests.splice(targetIdx, 0, moved);
          for (let i = 0; i < state.quests.length; i++) {
            state.quests[i].order = i;
          }
        }

        if (args.energyLevel) state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        if (args.coachNote) state.momentum.coachNote = args.coachNote;

        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        summary = `Updated quest "${quest.title}" (status: ${quest.status}).`;
      }, context);

      return { output: [{ type: "text", text: summary }] };
    },
  });

  const setTodayStepsTool = defineTool({
    name: "set_today_steps",
    description:
      "Set or prioritize the next 1 to 3 focused quests at the top of the pending Quest List (compatibility helper synced with quests and todaySteps).",
    parameters: obj({
      steps: arr(
        obj({
          id: opt(str()),
          title: str({ description: "Clear, concrete next quest title." }),
          description: str({ description: "Brief instructions on how to do this quest." }),
          durationMinutes: opt(int({ minimum: 1, maximum: 240 })),
          difficulty: oneOf(["gentle", "steady", "stretch"] as const),
          milestoneId: opt(str()),
          artifactName: opt(
            str({
              description: "Filename of an artifact created via create_artifact to attach.",
            }),
          ),
        }),
        { minItems: 1, maxItems: 3 },
      ),
      energyLevel: opt(oneOf(["low", "medium", "high"] as const)),
      coachNote: opt(str({ description: "Short adaptive note shown to the user." })),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      const clamped = args.steps.slice(0, 3);

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        normalizeQuestOrder(state.quests);

        const incomingIds = new Set<string>();
        const promoted: QuestTodoItem[] = clamped.map((s, idx) => {
          const existing = state.quests.find(
            (q) =>
              (s.id && q.id === s.id) ||
              q.title.toLowerCase() === s.title.toLowerCase(),
          );
          const id = existing?.id || s.id || `q-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`;
          incomingIds.add(id);
          return {
            id,
            title: s.title,
            description: s.description,
            order: idx,
            difficulty: s.difficulty as StepDifficulty,
            status: "pending",
            ...(s.milestoneId
              ? { milestoneId: s.milestoneId }
              : existing?.milestoneId
                ? { milestoneId: existing.milestoneId }
                : {}),
            ...(s.artifactName
              ? { artifactName: sanitizeArtifactName(s.artifactName) }
              : existing?.artifactName
                ? { artifactName: existing.artifactName }
                : {}),
            ...(existing?.screenshot ? { screenshot: existing.screenshot } : {}),
          };
        });

        const remaining = state.quests.filter((q) => !incomingIds.has(q.id));
        const completed = remaining.filter((q) => q.status !== "pending");
        const otherPending = remaining.filter((q) => q.status === "pending");

        state.quests = [...completed, ...promoted, ...otherPending].map((q, idx) => ({
          ...q,
          order: idx,
        }));

        if (args.energyLevel) {
          state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        }
        if (args.coachNote) {
          state.momentum.coachNote = args.coachNote;
        }

        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
      }, context);

      return {
        output: [
          {
            type: "text",
            text: `Prioritized ${clamped.length} next quest(s): ${clamped.map((s) => s.title).join("; ")}.`,
          },
        ],
      };
    },
  });

  const updateStepStatusTool = defineTool({
    name: "update_step_status",
    description:
      "Mark a quest/step as completed, partial, or pending, awarding XP and updating milestone progress and momentum.",
    parameters: obj({
      stepId: str({ description: "ID (or exact title) of the quest or step." }),
      status: oneOf(["completed", "partial", "pending"] as const),
      note: opt(str({ description: "Optional note about partial progress or how it went." })),
      xpAward: opt(
        int({
          minimum: 0,
          maximum: 200,
          description: "Optional XP to award (defaults to 35 for completed, 20 for partial).",
        }),
      ),
      energyLevel: opt(oneOf(["low", "medium", "high"] as const)),
      coachNote: opt(str()),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      let summary = "";

      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        const target =
          state.quests.find((q) => q.id === args.stepId) ||
          state.quests.find((q) => q.title.toLowerCase() === args.stepId.toLowerCase()) ||
          state.todaySteps.find((s) => s.id === args.stepId) ||
          state.todaySteps.find((s) => s.title.toLowerCase() === args.stepId.toLowerCase());

        if (!target) {
          summary = `Quest/step "${args.stepId}" was not found.`;
          return;
        }

        const prevStatus = target.status;
        const nextStatus = args.status as StepStatus;
        target.status = nextStatus;

        if (nextStatus === "completed") {
          target.completedAt = nowIso;
          if (prevStatus !== "completed") {
            state.momentum.completedSteps += 1;
            if (state.goal) awardXp(state.goal, args.xpAward ?? 35);
          }
        } else if (nextStatus === "partial") {
          target.completedAt = nowIso;
          if (args.note) target.partialNote = args.note;
          if (prevStatus === "pending") {
            state.momentum.partialSteps += 1;
            if (state.goal) awardXp(state.goal, args.xpAward ?? 20);
          }
        } else {
          delete target.completedAt;
        }

        if (args.note) target.partialNote = args.note;
        if (args.energyLevel) state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        if (args.coachNote) state.momentum.coachNote = args.coachNote;

        recalculateMilestoneProgress(state);
        syncTodayStepsFromQuests(state);
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        summary = `Marked "${target.title}" as ${nextStatus}.`;
      }, context);

      return { output: [{ type: "text", text: summary }] };
    },
  });

  const updateMilestonesTool = defineTool({
    name: "update_milestones",
    description:
      "Update progress or status of existing milestones, or replace the milestone list.",
    parameters: obj({
      milestones: arr(
        obj({
          id: str(),
          title: str(),
          description: str(),
          progress: int({ minimum: 0, maximum: 100 }),
          status: oneOf(["upcoming", "active", "completed"] as const),
        }),
        { minItems: 1, maxItems: 8 },
      ),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      await api.commit(async (tx) => {
        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        state.milestones = args.milestones.map((m) => ({
          id: m.id,
          title: m.title,
          description: m.description,
          progress: m.progress,
          status: m.status as MilestoneStatus,
        }));
        state.updatedAt = nowIso;
      }, context);

      return { output: [{ type: "text", text: `Updated ${args.milestones.length} milestone(s).` }] };
    },
  });

  const createArtifactTool = defineTool({
    name: "create_artifact",
    description:
      "Create or update a persistent practice guide, drill, cheat sheet, or interactive HTML/Markdown file saved on the Sprite.",
    parameters: obj({
      filename: str({
        description:
          "Filename with extension, e.g. 'chord-voicing-drill.md' or 'pacing-guide.html'.",
      }),
      content: str({ description: "Full Markdown or HTML content of the artifact." }),
      attachToStepId: opt(
        str({ description: "Optional quest/step ID or exact title to attach this artifact to." }),
      ),
    }),
    execute: async (args, api, context) => {
      const safeName = sanitizeArtifactName(args.filename);
      fs.mkdirSync(artifactsDir, { recursive: true });
      const fullPath = path.join(artifactsDir, safeName);
      fs.writeFileSync(fullPath, args.content, "utf8");

      if (args.attachToStepId) {
        const nowIso = new Date(api.now()).toISOString();
        await api.commit(async (tx) => {
          const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
          const quest =
            state.quests.find((q) => q.id === args.attachToStepId) ||
            state.quests.find(
              (q) => q.title.toLowerCase() === args.attachToStepId!.toLowerCase(),
            );
          if (quest) {
            quest.artifactName = safeName;
            syncTodayStepsFromQuests(state);
            state.updatedAt = nowIso;
            return;
          }
          const step =
            state.todaySteps.find((s) => s.id === args.attachToStepId) ||
            state.todaySteps.find(
              (s) => s.title.toLowerCase() === args.attachToStepId!.toLowerCase(),
            );
          if (step) {
            step.artifactName = safeName;
            state.updatedAt = nowIso;
          }
        }, context);
      }

      return {
        output: [
          {
            type: "text",
            text: `Created artifact "${safeName}" (${Buffer.byteLength(args.content, "utf8")} bytes) at /artifacts/${safeName}.`,
          },
        ],
      };
    },
  });

  const scheduleCheckinTool = defineTool({
    name: "schedule_checkin",
    description:
      "Schedule a durable future check-in reminder task in Pi Durable SQLite that survives Sprite sleep and restarts.",
    parameters: obj({
      label: str({ description: "Short label, e.g., 'Follow-up check-in'." }),
      delayMinutes: int({
        minimum: 1,
        maximum: 60 * 24 * 14,
        description: "Minutes from now until the reminder wakes up.",
      }),
      prompt: str({
        description: "The encouraging check-in prompt to post when the reminder wakes.",
      }),
    }),
    execute: async (args, api, context) => {
      const now = api.now();
      const targetAt = now + args.delayMinutes * 60 * 1000;
      const targetIso = new Date(targetAt).toISOString();
      const reminderId = `rem-${crypto.randomUUID().slice(0, 8)}`;

      await api.commit(async (tx) => {
        const taskId = await tx.createTask(
          CheckinReminderTask,
          {
            reminderId,
            label: args.label,
            prompt: args.prompt,
            at: targetAt,
          },
          {
            ownership: { kind: "conversation" },
            background: true,
          },
        );

        const state = ensurePfadStateFields(await tx.doc(PfadStateDoc, api.conversationId));
        state.scheduledCheckins.push({
          id: reminderId,
          taskId: String(taskId),
          label: args.label,
          scheduledFor: targetIso,
          status: "scheduled",
        });
        state.updatedAt = new Date(now).toISOString();
      }, context);

      return {
        output: [
          {
            type: "text",
            text: `Scheduled durable check-in "${args.label}" for ${targetIso}.`,
          },
        ],
      };
    },
  });

  return defineExtension({
    name: "pfad-coach",
    tasks: [CheckinReminderTask],
    tools: [
      readStateTool,
      generateGoalPlanTool,
      setGoalTool,
      setQuestsTool,
      addQuestTool,
      updateQuestTool,
      setTodayStepsTool,
      updateStepStatusTool,
      updateMilestonesTool,
      createArtifactTool,
      scheduleCheckinTool,
    ],
    sections: [
      section("pfad_coach", () => COACHING_SYSTEM_PROMPT, { tag: false }),
      section("pfad_custom_instructions", async (input, context) => {
        const raw = await input.read.snapshot(PfadStateDoc, input.conversationId, context);
        const instructions = (raw?.customInstructions ?? "").trim();
        if (!instructions) return undefined;
        return `Follow these user-provided custom coaching instructions carefully:\n${instructions}`;
      }),
      section("pfad_state", async (input, context) => {
        const raw = await input.read.snapshot(PfadStateDoc, input.conversationId, context);
        const state = normalizePfadState(raw);
        const artifacts = listArtifacts(artifactsDir);
        return JSON.stringify(
          {
            goal: state.goal,
            milestones: state.milestones,
            quests: state.quests,
            nextUp: state.quests.filter((q) => q.status === "pending").slice(0, 3),
            momentum: state.momentum,
            scheduledCheckins: state.scheduledCheckins.filter((c) => c.status === "scheduled"),
            artifacts: artifacts.map((a) => ({ name: a.name, title: a.title })),
          },
          null,
          2,
        );
      }),
    ],
  });
}
