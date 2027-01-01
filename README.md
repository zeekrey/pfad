# Pfad `/pfaːt/`

*German for "path"* — an adaptive personal goal-coaching agent powered by **Pi Durable** (`@earendil-works/pi-durable`) running on a **Fly.io Sprite**, with native **macOS 26 & iOS 26 Liquid Glass** apps and a built-in **live web companion** served directly from the Sprite.

Built for [Fly.io Hack-mas 2026](https://fly.io/hackmas/) · **[Live Demo on Fly.io Sprites](https://pfad-bdfsw.sprites.app)**

---

## Demo

[![Watch the Pfad iOS 26 Product Demo](demo/poster.jpg)](https://github.com/zeekrey/pfad/raw/main/demo/pfad-ios-announcement.mp4)

> **▶ [Watch the 38-second iOS 26 announcement demo (`demo/pfad-ios-announcement.mp4`)](demo/pfad-ios-announcement.mp4)** · **🌐 [Try the live web companion on Fly.io Sprites](https://pfad-bdfsw.sprites.app)**

---

## Why Pfad?

Ambitious goals (learning piano, running a marathon, shipping a side project) usually fail for one reason: static checklists feel overwhelming and punish you the first time life gets busy.

**Pfad** turns any long-term goal into an adaptive, living path inspired by game progression—designed as a calm, everyday personal tool:

1. **AI Goal Planner → Next-Step Focus** — Enter any long-term goal; Pfad generates structured milestones and an ordered quest roadmap, then surfaces only the **1–3 actionable quests for today**.
2. **Adaptive Difficulty & Partial Wins** — Had a rough day? Check in by text or push-to-talk voice. Pfad logs partial progress instead of breaking a streak, adjusts energy level, and reshapes upcoming quest difficulty (`gentle` / `steady` / `stretch`).
3. **Real Artifacts on Disk** — Because the agent runs on a real Linux computer, it writes custom practice guides, drills, and checklists directly to the Sprite disk and serves them straight to macOS, iOS, and web.
4. **Proof Screenshots Synced to Box** — Attach a proof screenshot to any completed quest; Pfad archives it directly to **Box** through the **Fly.io Box Sprites Connector** (with live `app.box.com` links) without API keys ever entering the VM.
5. **Visible Momentum & Shareable Cards** — Track XP, capability levels, active days, milestones, and export clean Liquid Glass progress cards.

---

## Fly.io Sprites Connectors (Zero Secrets on the VM)

All third-party API calls route through the **Fly.io Sprites Gateway** (`sprite.internal/v1/gateway/...`) and are auto-discovered via `sprite-env connectors list`:

| Connector | Role in Pfad |
|---|---|
| **Deepgram** (`nova-3`) | Push-to-talk voice check-ins on macOS, iOS, and Web (`POST /transcribe`) with smart formatting & punctuation |
| **Box** | Automatic proof-screenshot archiving on quest completion (`POST /quests/:id/screenshot`) with direct `app.box.com` links |
| **OpenRouter / OpenAI / Anthropic** | Multi-provider LLM switching (`GET /providers`, `POST /settings/provider`) powering both the Goal Planner and the Pi Durable coaching agent |

No vendor API keys ever need to live inside the Sprite filesystem or environment.

---

## Architecture

```text
┌─────────────────────────┐  ┌─────────────────────────┐  ┌────────────────────────┐
│  macOS 26 SwiftUI App   │  │   iOS 26 SwiftUI App    │  │  Live Web Companion    │
│  (Liquid Glass + Audio) │  │  (Liquid Glass + Audio) │  │  (Served at GET /)     │
└────────────┬────────────┘  └────────────┬────────────┘  └───────────┬────────────┘
             └────────────────────────────┼───────────────────────────┘
                                          │ HTTPS + SSE (/events)
                                          ▼
                   ┌──────────────────────────────────────────────┐
                   │        Fly.io Sprite (auto-wake VM)          │
                   │  Bridge Server (Node.js / TypeScript)        │
                   │  ├─ REST + Server-Sent Events (/events)      │
                   │  ├─ Built-in Web Demo UI (GET /, /demo)      │
                   │  └─ @earendil-works/pi-durable Runtime       │
                   │       ├─ SQLite State (goals, quests, XP,    │
                   │       │  milestones, messages, instructions) │
                   │       ├─ Persistent Disk (/artifacts,        │
                   │       │  /screenshots)                       │
                   │       └─ Sprites Connectors Gateway          │
                   │            ├─ Deepgram (Nova-3 STT)          │
                   │            ├─ Box (Proof Archiving)          │
                   │            └─ OpenRouter / OpenAI / Anthropic│
                   └──────────────────────────────────────────────┘
```

### Why a Sprite + Pi Durable?
- **Multi-day durability across sleeps:** Goal coaching spans weeks, not a single chat window. **Pi Durable** persists conversation history, structured goal/quest/milestone documents, custom coaching instructions, and scheduled check-ins in SQLite on the Sprite's persistent disk—resuming seamlessly after Sprite sleep/wake cycles.
- **One personal backend, three frontends:** Every change made on macOS, iOS, or the public web demo streams instantaneously to all connected clients over Server-Sent Events (`GET /events`).

---

## Repository Layout

```text
pfad/
├── server/                     # Node.js + TypeScript Pi Durable bridge server
│   ├── src/
│   │   ├── index.ts            # HTTP + SSE server, REST API, and web demo routes
│   │   ├── runtime.ts          # Pi Durable Harness, SQLite doc persistence, SSE bus
│   │   ├── coach.ts            # Pfad coaching agent prompt & Pi Durable tools
│   │   ├── planner.ts          # Goal-to-milestones & quest roadmap planner
│   │   ├── box.ts              # Proof screenshot saving + Box Sprites Connector upload
│   │   ├── transcribe.ts       # Deepgram Nova-3 STT via Sprites Connector
│   │   ├── config.ts           # Auto-discovery of Sprites Connectors & provider routing
│   │   ├── state.ts            # Durable state schema, XP/leveling, milestone progress
│   │   └── demo.ts             # Zero-dependency Liquid Glass web demo UI (GET /)
│   └── .env.example            # Environment variable reference
├── apps/
│   ├── PfadMac/                # Native macOS 26 SwiftUI Liquid Glass app (SwiftPM)
│   └── PfadIOS/                # Native iOS 26 SwiftUI Liquid Glass app (XcodeGen)
├── demo/
│   ├── pfad-ios-announcement.mp4 # 1080p iOS 26 product announcement demo video
│   └── poster.jpg              # Preview thumbnail for README
└── README.md
```

---

## Key API Endpoints

| Endpoint | Description |
|---|---|
| `GET /` & `GET /demo` | Live interactive Liquid Glass web companion UI |
| `GET /health` | Sprite status, active model provider, and live Sprites Connectors probe |
| `GET /state` & `GET /events` | Full durable snapshot & real-time Server-Sent Events stream |
| `POST /goal/plan` | Generate milestones & ordered quests from a goal prompt |
| `POST /quests`, `PATCH /quests/:id`, `DELETE /quests/:id` | Full quest CRUD, difficulty updates, and completion/partial status |
| `POST /quests/:id/screenshot` | Save proof screenshot locally and sync to **Box** via Sprites Connector |
| `POST /checkin` | Stream an adaptive coaching turn with Pi Durable tool execution |
| `POST /transcribe` | Transcribe voice audio via **Deepgram Nova-3** Sprites Connector |
| `GET /artifacts` & `GET /artifacts/:filename` | Browse & read practice guides/drills written to Sprite disk |
| `GET /providers`, `POST /settings/provider`, `PUT /settings/instructions` | Live provider switching & custom coaching instructions |

---

## Running on a Fly.io Sprite

1. **Provision a Sprite** and enable your **Sprites Connectors** in the Fly.io dashboard (**OpenRouter** / **OpenAI** / **Anthropic**, **Deepgram**, and **Box**).
2. **Build and register the bridge server** on the Sprite:
   ```bash
   cd server
   npm install
   npm run build
   node dist/index.js
   ```
   Register it as a Sprite Service (private for personal use with a Bearer token, or public for a live web demo). Connectors are discovered automatically via `sprite-env connectors list`—see [`server/.env.example`](server/.env.example) for optional overrides.
3. **Open the live web companion** directly at `https://<your-sprite>.sprites.app/`.

### Running Locally (Development)

```bash
cd server
cp .env.example .env
# Add local dev keys if running outside a Fly.io Sprite
npm install
npm run dev
```

Then visit `http://localhost:8080/`.

---

## Running the Native Apple Apps

### macOS (`apps/PfadMac`)
Requires macOS 26 SDK / Swift 6:
```bash
cd apps/PfadMac
swift run
```
Open **Settings** in the app (or launch with `PFAD_SPRITE_URL=https://<your-sprite>.sprites.app`) and paste your Sprite URL + Bearer token (stored in Keychain).

### iOS (`apps/PfadIOS`)
Open `apps/PfadIOS/PfadIOS.xcodeproj` in Xcode (or regenerate via `xcodegen` using `apps/PfadIOS/project.yml`), run on Simulator or device, and enter your Sprite URL + Bearer token in **Settings**.
