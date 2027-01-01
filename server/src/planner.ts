import crypto from "node:crypto";
import type { Models } from "@earendil-works/pi-ai/models";
import type { ModelProviderId } from "./config.js";
import {
  extractTextFromContent,
  isStepDifficulty,
  levelTitleFor,
  type MilestoneItem,
  type QuestTodoItem,
  type StepDifficulty,
} from "./state.js";

export interface GoalPlanInput {
  goalTitle: string;
  goalDescription?: string;
  additionalContext?: string;
  customInstructions?: string;
}

export interface GeneratedGoalPlan {
  goal: {
    title: string;
    description: string;
    levelTitle: string;
  };
  milestones: MilestoneItem[];
  quests: QuestTodoItem[];
  coachNote: string;
  plannerModel: string;
  provider: ModelProviderId;
}

interface RawPlanPayload {
  goal?: {
    title?: unknown;
    description?: unknown;
    levelTitle?: unknown;
  };
  milestones?: Array<{
    id?: unknown;
    title?: unknown;
    description?: unknown;
  }>;
  quests?: Array<{
    id?: unknown;
    title?: unknown;
    description?: unknown;
    difficulty?: unknown;
    milestoneId?: unknown;
  }>;
  coachNote?: unknown;
}

function parseJsonResponse(rawText: string): RawPlanPayload {
  let cleaned = rawText.trim();

  // Strip optional markdown code fences (```json ... ``` or ``` ... ```)
  const fenceMatch = cleaned.match(/^```(?:json)?\s*\n?([\s\S]*?)\n?\s*```$/i);
  if (fenceMatch?.[1]) {
    cleaned = fenceMatch[1].trim();
  } else {
    const innerFence = cleaned.match(/```(?:json)?\s*\n?([\s\S]*?)\n?\s*```/i);
    if (innerFence?.[1]) {
      cleaned = innerFence[1].trim();
    }
  }

  try {
    return JSON.parse(cleaned) as RawPlanPayload;
  } catch {
    const firstBrace = cleaned.indexOf("{");
    const lastBrace = cleaned.lastIndexOf("}");
    if (firstBrace !== -1 && lastBrace > firstBrace) {
      const slice = cleaned.slice(firstBrace, lastBrace + 1);
      return JSON.parse(slice) as RawPlanPayload;
    }
    throw new Error("Foundation planner model did not return valid JSON.");
  }
}

function buildPlannerSystemPrompt(customInstructions?: string): string {
  const sections: string[] = [
    `You are Pfad's Foundation Goal Planner. Your role is to architect a complete, timeless Quest List of concrete, actionable todos for a user's long-term goal.

CRITICAL DESIGN RULES:
1. TIMELESS QUESTS ONLY: Never tie quests to days, dates, calendar weeks, or schedules. Do NOT write "Day 1", "Week 2", "Monday", "Today", "Tomorrow", or "For 7 days". Focus purely on what needs to be done next in logical sequence.
2. CONCRETE & ACTIONABLE: Each quest must be a specific, self-contained action the user can actually execute and check off (with optional proof/screenshot).
3. HUMANE PROGRESSION: Start with 2-3 low-friction "gentle" quests to build immediate momentum, progress through "steady" core skill/output builders, and culminate in rewarding "stretch" quests.
4. STRUCTURE:
   - 3 to 5 Milestones representing clear phases of mastery/completion.
   - 8 to 14 ordered Quests distributed cleanly across those Milestones (every quest must reference a valid milestoneId from your milestones array).
5. STRICT JSON OUTPUT: Respond with a single valid JSON object ONLY — no prose before or after, no markdown commentary.

Required JSON schema:
{
  "goal": {
    "title": "Concise, inspiring goal title",
    "description": "1-2 clear sentences describing what achieving this goal looks like",
    "levelTitle": "Short starting rank label (e.g. First Footstep)"
  },
  "milestones": [
    {
      "id": "ms-1",
      "title": "Milestone title",
      "description": "What this phase unlocks"
    }
  ],
  "quests": [
    {
      "id": "q-1",
      "title": "Concrete, timeless actionable todo",
      "description": "1-2 crisp practical sentences explaining how to complete it",
      "difficulty": "gentle" | "steady" | "stretch",
      "milestoneId": "ms-1"
    }
  ],
  "coachNote": "Short, calm, encouraging 1-2 sentence note to start the path"
}`,
  ];

  const trimmedInstructions = (customInstructions ?? "").trim();
  if (trimmedInstructions) {
    sections.push(
      `USER CUSTOM INSTRUCTIONS (tailor tone, constraints, depth, and quest style closely to these):\n${trimmedInstructions}`,
    );
  }

  return sections.join("\n\n");
}

function buildPlannerUserPrompt(input: GoalPlanInput): string {
  const lines: string[] = [`Goal: ${input.goalTitle.trim()}`];
  if (input.goalDescription?.trim()) {
    lines.push(`Description / Target Outcome: ${input.goalDescription.trim()}`);
  }
  if (input.additionalContext?.trim()) {
    lines.push(`Additional Context / Starting Point: ${input.additionalContext.trim()}`);
  }
  lines.push(
    "Create the complete timeless Quest List plan now (3-5 milestones, 8-14 ordered quests) as strict JSON.",
  );
  return lines.join("\n\n");
}

export async function generateQuestPlan(
  models: Models,
  provider: ModelProviderId,
  plannerModelId: string,
  input: GoalPlanInput,
): Promise<GeneratedGoalPlan> {
  const goalTitle = input.goalTitle.trim();
  if (!goalTitle) {
    throw new Error("Goal title is required to generate a quest plan.");
  }

  const model = models.getModel(provider, plannerModelId);
  if (!model) {
    throw new Error(
      `Planner model "${plannerModelId}" is not registered for provider "${provider}".`,
    );
  }

  const systemPrompt = buildPlannerSystemPrompt(input.customInstructions);
  const userPrompt = buildPlannerUserPrompt(input);

  const response = await models.completeSimple(
    model,
    {
      systemPrompt,
      messages: [
        {
          role: "user",
          content: userPrompt,
          timestamp: Date.now(),
        },
      ],
    },
    {
      maxTokens: 4096,
      reasoning: "low",
    },
  );

  if (response.stopReason === "error") {
    throw new Error(
      response.errorMessage ||
        `Foundation planner (${provider}/${plannerModelId}) returned an error.`,
    );
  }

  const rawText = extractTextFromContent(response.content);
  if (!rawText) {
    throw new Error(
      `Foundation planner (${provider}/${plannerModelId}) returned an empty response.`,
    );
  }

  const parsed = parseJsonResponse(rawText);

  const resolvedTitle =
    typeof parsed.goal?.title === "string" && parsed.goal.title.trim()
      ? parsed.goal.title.trim()
      : goalTitle;
  const resolvedDescription =
    typeof parsed.goal?.description === "string" && parsed.goal.description.trim()
      ? parsed.goal.description.trim()
      : input.goalDescription?.trim() || `Step-by-step quest path toward ${resolvedTitle}.`;
  const resolvedLevelTitle =
    typeof parsed.goal?.levelTitle === "string" && parsed.goal.levelTitle.trim()
      ? parsed.goal.levelTitle.trim()
      : levelTitleFor(1);

  const rawMilestones = Array.isArray(parsed.milestones) ? parsed.milestones : [];
  if (rawMilestones.length === 0) {
    throw new Error("Foundation planner JSON did not include any milestones.");
  }

  const milestoneIdMap = new Map<string, string>();
  const milestones: MilestoneItem[] = rawMilestones.slice(0, 8).map((m, idx) => {
    const rawId = typeof m?.id === "string" && m.id.trim() ? m.id.trim() : `ms-${idx + 1}`;
    const stableId = `ms-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`;
    milestoneIdMap.set(rawId, stableId);
    milestoneIdMap.set(rawId.toLowerCase(), stableId);
    return {
      id: stableId,
      title:
        typeof m?.title === "string" && m.title.trim()
          ? m.title.trim()
          : `Milestone ${idx + 1}`,
      description:
        typeof m?.description === "string" && m.description.trim()
          ? m.description.trim()
          : "",
      progress: 0,
      status: idx === 0 ? "active" : "upcoming",
    };
  });

  const rawQuests = Array.isArray(parsed.quests) ? parsed.quests : [];
  if (rawQuests.length === 0) {
    throw new Error("Foundation planner JSON did not include any quests.");
  }

  const validQuests = rawQuests
    .filter((q) => q && typeof q.title === "string" && q.title.trim().length > 0)
    .slice(0, 20);

  if (validQuests.length === 0) {
    throw new Error("Foundation planner JSON did not include any valid quest items.");
  }

  const quests: QuestTodoItem[] = validQuests.map((q, idx) => {
    const difficulty: StepDifficulty = isStepDifficulty(q.difficulty)
      ? q.difficulty
      : idx < 2
        ? "gentle"
        : idx >= validQuests.length - 2
          ? "stretch"
          : "steady";

    const rawMilestoneId =
      typeof q.milestoneId === "string" ? q.milestoneId.trim() : "";
    let milestoneId =
      milestoneIdMap.get(rawMilestoneId) ||
      milestoneIdMap.get(rawMilestoneId.toLowerCase());

    if (!milestoneId && milestones.length > 0) {
      const bucket = Math.min(
        milestones.length - 1,
        Math.floor((idx / validQuests.length) * milestones.length),
      );
      milestoneId = milestones[bucket].id;
    }

    return {
      id: `q-${idx + 1}-${crypto.randomUUID().slice(0, 6)}`,
      title: String(q.title).trim(),
      description:
        typeof q.description === "string" && q.description.trim()
          ? q.description.trim()
          : "",
      order: idx,
      difficulty,
      status: "pending",
      ...(milestoneId ? { milestoneId } : {}),
    };
  });

  const coachNote =
    typeof parsed.coachNote === "string" && parsed.coachNote.trim()
      ? parsed.coachNote.trim()
      : "Your quest path is ready. Start with the first gentle step whenever you have a moment.";

  return {
    goal: {
      title: resolvedTitle,
      description: resolvedDescription,
      levelTitle: resolvedLevelTitle,
    },
    milestones,
    quests,
    coachNote,
    plannerModel: plannerModelId,
    provider,
  };
}
