import fs from "node:fs";
import path from "node:path";
import crypto from "node:crypto";
import {
  defineExtension,
  defineTask,
  defineTool,
  section,
  type Extension,
} from "@earendil-works/pi-durable";
import { arr, int, obj, oneOf, opt, str } from "@earendil-works/pi-schema";
import {
  PfadStateDoc,
  awardXp,
  levelTitleFor,
  listArtifacts,
  sanitizeArtifactName,
  touchActiveDay,
  xpForLevel,
  type EnergyLevel,
  type MilestoneStatus,
  type StepDifficulty,
  type StepStatus,
} from "./state.js";

export interface CheckinReminderInput {
  reminderId: string;
  label: string;
  prompt: string;
  at: number;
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
        const state = await tx.doc(PfadStateDoc, runtime.conversationId);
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
      const state = await tx.doc(PfadStateDoc, runtime.conversationId);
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

Your purpose is to turn any long-term goal into an adaptive, humane daily path—inspired by progression systems, yet designed as a clean, everyday personal tool rather than a loud game.

Core Principles:
1. NEXT-STEP FOCUS: Always keep Today focused on 1 to 3 concrete, actionable steps (never more than 3). Never overwhelm the user with a multi-month checklist.
2. VISIBLE PROGRESSION: Use your tools to keep the user's Goal, Milestones, Today's steps, and Momentum state up to date so the Progress and Today screens reflect reality immediately.
3. ADAPTIVE DIFFICULTY (ZERO PUNISHMENT): When the user says they had a hard day, feel tired, missed a step, or only did part of it:
   - Validate their honesty warmly without guilt or toxic positivity.
   - Log any partial effort (status: "partial") — partial progress still counts and builds momentum.
   - Lower friction right away (switch upcoming steps to "gentle", shorten duration to 5-15 minutes, reshape tomorrow's step).
   - Never break or shame a streak; focus on sustainable momentum.
4. REAL ARTIFACTS: Whenever a step would genuinely benefit from a practice guide, drill sheet, chord chart, warm-up plan, or reference card, create a crisp Markdown artifact with \`create_artifact\` and attach its \`artifactName\` to the relevant step.
5. DURABLE CONTINUITY: You run on Pi Durable with SQLite persistence across days and Sprite sleeps. Use \`schedule_checkin\` when the user asks for a reminder or daily check-in prep.

Tool Usage Guidelines:
- When the user introduces a new goal for the first time, call \`set_goal\` (with 3-5 clear milestones) AND \`set_today_steps\` (with 1-3 immediate, approachable steps), and optionally \`create_artifact\` for a starter guide.
- When the user reports completing or partially doing a step, call \`update_step_status\` and update milestone progress if meaningful.
- When the user reports a hard day or asks to adjust difficulty, call \`set_today_steps\` to lower friction and update \`coachNote\` / \`energyLevel\`.
- Keep responses concise, warm, clear, and practical (typically 2-5 short paragraphs or brief bullets).`;

export function createPfadCoachExtension(artifactsDir: string): Extension {
  const readStateTool = defineTool({
    name: "read_pfad_state",
    description: "Read the current persisted Pfad goal, milestones, today's steps, momentum, scheduled check-ins, and generated artifacts.",
    parameters: obj({}),
    replay: "safe",
    execute: async (_args, api, context) => {
      const state = await api.snapshot(PfadStateDoc, api.conversationId, context);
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

  const setGoalTool = defineTool({
    name: "set_goal",
    description: "Create or update the user's long-term goal and optional initial milestones.",
    parameters: obj({
      title: str({ description: "Short, inspiring title for the goal (e.g., 'Learn Jazz Piano' or 'Run a Half Marathon')." }),
      description: str({ description: "1-2 sentence description of what success looks like and why it matters." }),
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
        const state = await tx.doc(PfadStateDoc, api.conversationId);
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
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        updatedGoalTitle = state.goal.title;
      }, context);

      return {
        output: [{ type: "text", text: `Saved goal "${updatedGoalTitle}" and updated durable state.` }],
      };
    },
  });

  const setTodayStepsTool = defineTool({
    name: "set_today_steps",
    description: "Set Today's 1 to 3 actionable steps. Always keep the list between 1 and 3 focused steps.",
    parameters: obj({
      steps: arr(
        obj({
          id: opt(str()),
          title: str({ description: "Clear, concrete step title." }),
          description: str({ description: "Brief instructions on how to do this step today." }),
          durationMinutes: int({ minimum: 1, maximum: 240, description: "Estimated minutes (e.g., 5, 15, 25)." }),
          difficulty: oneOf(["gentle", "steady", "stretch"] as const),
          artifactName: opt(str({ description: "Filename of an artifact created via create_artifact to attach to this step." })),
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
        const state = await tx.doc(PfadStateDoc, api.conversationId);
        state.todaySteps = clamped.map((s, idx) => ({
          id: s.id || `step-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`,
          title: s.title,
          description: s.description,
          durationMinutes: s.durationMinutes,
          difficulty: s.difficulty as StepDifficulty,
          status: "pending",
          ...(s.artifactName ? { artifactName: sanitizeArtifactName(s.artifactName) } : {}),
        }));
        if (args.energyLevel) {
          state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        }
        if (args.coachNote) {
          state.momentum.coachNote = args.coachNote;
        }
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
      }, context);

      return {
        output: [
          {
            type: "text",
            text: `Updated Today with ${clamped.length} focused step(s): ${clamped.map((s) => s.title).join("; ")}.`,
          },
        ],
      };
    },
  });

  const updateStepStatusTool = defineTool({
    name: "update_step_status",
    description: "Mark one of today's steps as completed, partial, or pending, awarding XP and updating momentum.",
    parameters: obj({
      stepId: str({ description: "ID (or exact title) of the step in todaySteps." }),
      status: oneOf(["completed", "partial", "pending"] as const),
      note: opt(str({ description: "Optional note about partial progress or how it went." })),
      xpAward: opt(int({ minimum: 0, maximum: 200, description: "Optional XP to award (defaults to 35 for completed, 20 for partial)." })),
      energyLevel: opt(oneOf(["low", "medium", "high"] as const)),
      coachNote: opt(str()),
    }),
    execute: async (args, api, context) => {
      const nowIso = new Date(api.now()).toISOString();
      let summary = "";

      await api.commit(async (tx) => {
        const state = await tx.doc(PfadStateDoc, api.conversationId);
        const step =
          state.todaySteps.find((s) => s.id === args.stepId) ||
          state.todaySteps.find((s) => s.title.toLowerCase() === args.stepId.toLowerCase());

        if (!step) {
          summary = `Step "${args.stepId}" was not found in todaySteps.`;
          return;
        }

        const prevStatus = step.status;
        const nextStatus = args.status as StepStatus;
        step.status = nextStatus;

        if (nextStatus === "completed") {
          step.completedAt = nowIso;
          if (prevStatus !== "completed") {
            state.momentum.completedSteps += 1;
            if (state.goal) awardXp(state.goal, args.xpAward ?? 35);
          }
        } else if (nextStatus === "partial") {
          step.completedAt = nowIso;
          if (args.note) step.partialNote = args.note;
          if (prevStatus === "pending") {
            state.momentum.partialSteps += 1;
            if (state.goal) awardXp(state.goal, args.xpAward ?? 20);
          }
        } else {
          delete step.completedAt;
        }

        if (args.note) step.partialNote = args.note;
        if (args.energyLevel) state.momentum.energyLevel = args.energyLevel as EnergyLevel;
        if (args.coachNote) state.momentum.coachNote = args.coachNote;
        touchActiveDay(state.momentum, nowIso);
        state.updatedAt = nowIso;
        summary = `Marked "${step.title}" as ${nextStatus}.`;
      }, context);

      return { output: [{ type: "text", text: summary }] };
    },
  });

  const updateMilestonesTool = defineTool({
    name: "update_milestones",
    description: "Update progress or status of existing milestones, or replace the milestone list.",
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
        const state = await tx.doc(PfadStateDoc, api.conversationId);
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
    description: "Create or update a persistent practice guide, drill, cheat sheet, or interactive HTML/Markdown file saved on the Sprite.",
    parameters: obj({
      filename: str({ description: "Filename with extension, e.g. 'day-1-chord-drill.md' or 'pacing-guide.html'." }),
      content: str({ description: "Full Markdown or HTML content of the artifact." }),
      attachToStepId: opt(str({ description: "Optional step ID from todaySteps to attach this artifact to." })),
    }),
    execute: async (args, api, context) => {
      const safeName = sanitizeArtifactName(args.filename);
      fs.mkdirSync(artifactsDir, { recursive: true });
      const fullPath = path.join(artifactsDir, safeName);
      fs.writeFileSync(fullPath, args.content, "utf8");

      if (args.attachToStepId) {
        const nowIso = new Date(api.now()).toISOString();
        await api.commit(async (tx) => {
          const state = await tx.doc(PfadStateDoc, api.conversationId);
          const step =
            state.todaySteps.find((s) => s.id === args.attachToStepId) ||
            state.todaySteps.find((s) => s.title.toLowerCase() === args.attachToStepId!.toLowerCase());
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
    description: "Schedule a durable future check-in reminder task in Pi Durable SQLite that survives Sprite sleep and restarts.",
    parameters: obj({
      label: str({ description: "Short label, e.g., 'Tomorrow morning check-in'." }),
      delayMinutes: int({ minimum: 1, maximum: 60 * 24 * 14, description: "Minutes from now until the reminder wakes up." }),
      prompt: str({ description: "The encouraging check-in prompt to post when the reminder wakes." }),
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

        const state = await tx.doc(PfadStateDoc, api.conversationId);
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
      setGoalTool,
      setTodayStepsTool,
      updateStepStatusTool,
      updateMilestonesTool,
      createArtifactTool,
      scheduleCheckinTool,
    ],
    sections: [
      section("pfad_coach", () => COACHING_SYSTEM_PROMPT, { tag: false }),
      section("pfad_state", async (input, context) => {
        const state = await input.read.snapshot(PfadStateDoc, input.conversationId, context);
        const artifacts = listArtifacts(artifactsDir);
        return JSON.stringify(
          {
            goal: state?.goal ?? null,
            milestones: state?.milestones ?? [],
            todaySteps: state?.todaySteps ?? [],
            momentum: state?.momentum ?? { activeDays: 0, completedSteps: 0, partialSteps: 0 },
            scheduledCheckins: (state?.scheduledCheckins ?? []).filter((c) => c.status === "scheduled"),
            artifacts: artifacts.map((a) => ({ name: a.name, title: a.title })),
          },
          null,
          2,
        );
      }),
    ],
  });
}
