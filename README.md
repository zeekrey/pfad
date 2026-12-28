# NextStep *(working title)*

A personal goal-coaching agent for **macOS and iOS**, powered by **Pi** running on a **Fly.io Sprite**.

Built for [Fly.io Hack-mas 2026](https://fly.io/hackmas/).

---

## Purpose

Big goals (learning piano, running a marathon, picking up a new skill) usually fail because static plans feel overwhelming and punish you the moment you have an off day.

**NextStep** turns any long-term goal into an adaptive, guided path—inspired by game progression systems, but designed as a clean, everyday personal tool rather than a game.

### Core Mechanics
1. **Next-step focus** — Only surface the 1–3 actionable steps for today, never an intimidating multi-month checklist.
2. **Visible progression** — Show tangible momentum through milestones, progress bars, and capability levels.
3. **Adaptive difficulty** — When a day is hard or you fall short, tell the agent; it logs partial progress, lowers friction, and reshapes tomorrow's step instead of breaking a streak.

### Why a Sprite + Connectors?
- **Persistent workspace:** Your goal state, check-in history, and custom materials live as real files on the Sprite's persistent disk.
- **Real artifacts:** Because Pi runs on a real Linux computer, it doesn't just chat—it can generate practice guides, training charts, or interactive drills served straight from the Sprite.
- **Real-world actions (zero secrets on the VM):** Sprites Connectors let the agent transcribe voice check-ins, schedule sessions, fetch curated guides, and store progress artifacts without API keys ever entering the Sprite.

---

## Technical Architecture

```text
SwiftUI App (macOS & iOS)
   │  HTTPS / WebSocket (Authorization: Bearer <SPRITES_TOKEN>)
   ▼
Fly.io Sprite — Private Service URL (auto-wakes on request)
   │
   ▼
Thin Bridge Server (Bun / Node.js)
   │  Pi SDK or `pi --mode rpc`
   ▼
Pi Agent Harness
   ├── Persistent Workspace (/workspace: goals, steps, journal, artifacts)
   └── Sprites Connectors (https://api.sprites.dev/v1/gateway/...)
```

### Components
- **Sprite Workspace:** Structured files (`goals/`, `steps/`, `journal/`, `artifacts/`) read and updated directly by Pi.
- **Bridge Server:** Registered as a private Sprite Service (`sprite-env service register`). Handles TLS, auth via Fly's Sprite token, and auto-wake from sleep. Exposes WebSocket/SSE for live Pi streaming plus lightweight REST endpoints for current steps, progress, and artifacts.
- **Sprites Connectors (pick 1–2 for MVP):**
  - *Deepgram* — Voice check-ins & audio responses on iOS/macOS.
  - *Google Workspace* — Schedule today's step onto Google Calendar.
  - *Tavily / Exa* — Attach vetted guides/tutorials to each step.
  - *Box or Pinecone* — Store practice artifacts or long-term reflection memory.
- **SwiftUI Client (macOS + iOS):** Three focused screens:
  1. **Progress** — Current goal, milestone progress, recent momentum.
  2. **Today** — 1–3 active steps with attached guides/artifacts and one-tap completion.
  3. **Check-in** — Text or voice conversation with the agent to log how it went and adapt upcoming steps.

---

## What Needs to Be Built (MVP Checklist)

- [ ] **1. Sprite & Pi setup**
  - Provision Sprite, enable at least one Sprites Connector, define workspace schema (`goal.json`, `steps.json`, `journal.md`), and craft Pi's coaching system prompt / skills.
- [ ] **2. Bridge server**
  - Build minimal Bun/Node server wrapping Pi (SDK or RPC mode) with WebSocket/SSE streaming + REST endpoints (`GET /state`, `POST /checkin`, `GET /artifacts/*`).
  - Register as a private Sprite Service and verify wake-on-request.
- [ ] **3. Native macOS / iOS app (SwiftUI)**
  - Multiplatform SwiftUI app connecting to the private Sprite URL with a scoped Bearer token.
  - Implement Progress, Today, and Check-in (text + voice) views.
- [ ] **4. End-to-end demo & Hack-mas submission**
  - Record a short demo video showing one complete journey (set goal → get first step → report a hard day → watch agent adapt + trigger connector).
  - Post with `@flydotio` and submit before **Jan 1, 2027, 11:59 PM PST**.
