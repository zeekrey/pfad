export interface DemoPageOptions {
  spriteName: string;
  readOnly: boolean;
}

export function renderDemoPage(options: DemoPageOptions): string {
  const initialConfig = JSON.stringify({
    spriteName: options.spriteName,
    readOnly: options.readOnly,
  }).replace(/</g, "\\u003c");

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  <title>Pfad /pfaːt/ — Personal Goal-Coaching Agent on Fly.io Sprites</title>
  <style>
    :root {
      --bg-0: #090d16;
      --bg-1: #0f172a;
      --glass: rgba(255, 255, 255, 0.065);
      --glass-strong: rgba(255, 255, 255, 0.11);
      --glass-hover: rgba(255, 255, 255, 0.14);
      --border: rgba(255, 255, 255, 0.13);
      --border-strong: rgba(255, 255, 255, 0.24);
      --text: #f8fafc;
      --text-muted: rgba(226, 232, 240, 0.72);
      --text-soft: rgba(203, 213, 225, 0.56);
      --accent: #38bdf8;
      --accent-2: #818cf8;
      --emerald: #34d399;
      --amber: #fbbf24;
      --rose: #fb7185;
      --radius-xl: 24px;
      --radius-lg: 18px;
      --radius-md: 13px;
      --radius-sm: 9px;
      --shadow: 0 20px 50px rgba(0, 0, 0, 0.42), inset 0 1px 0 rgba(255, 255, 255, 0.14);
    }

    * { box-sizing: border-box; }

    html, body {
      margin: 0;
      padding: 0;
      min-height: 100%;
      background: var(--bg-0);
      color: var(--text);
      font-family: -apple-system, BlinkMacSystemFont, "SF Pro Display", "SF Pro Text", "Inter", system-ui, sans-serif;
      -webkit-font-smoothing: antialiased;
    }

    body::before {
      content: "";
      position: fixed;
      inset: 0;
      z-index: -1;
      background:
        radial-gradient(900px 540px at 12% -10%, rgba(56, 189, 248, 0.24), transparent 60%),
        radial-gradient(760px 520px at 88% 4%, rgba(129, 140, 248, 0.22), transparent 60%),
        radial-gradient(640px 460px at 50% 100%, rgba(52, 211, 153, 0.14), transparent 65%),
        linear-gradient(180deg, #070b14 0%, #0d1424 100%);
    }

    .shell {
      max-width: 1120px;
      margin: 0 auto;
      padding: 24px 20px 80px;
    }

    .glass {
      background: var(--glass);
      border: 1px solid var(--border);
      backdrop-filter: blur(22px) saturate(160%);
      -webkit-backdrop-filter: blur(22px) saturate(160%);
      border-radius: var(--radius-xl);
      box-shadow: var(--shadow);
    }

    .topbar {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 14px;
      padding: 16px 20px;
      margin-bottom: 18px;
    }

    .brand {
      display: flex;
      align-items: center;
      gap: 14px;
    }

    .brand-mark {
      width: 44px;
      height: 44px;
      border-radius: 14px;
      background: linear-gradient(135deg, rgba(56, 189, 248, 0.9), rgba(129, 140, 248, 0.92));
      display: grid;
      place-items: center;
      font-weight: 700;
      font-size: 20px;
      color: #06101f;
      box-shadow: 0 10px 24px rgba(56, 189, 248, 0.35), inset 0 1px 1px rgba(255, 255, 255, 0.65);
    }

    .brand h1 {
      margin: 0;
      font-size: 20px;
      letter-spacing: -0.02em;
      display: flex;
      align-items: baseline;
      gap: 8px;
    }

    .ipa {
      font-weight: 500;
      font-size: 13px;
      color: var(--text-soft);
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
    }

    .subtitle {
      margin: 2px 0 0;
      font-size: 13px;
      color: var(--text-muted);
    }

    .status-strip {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 8px;
    }

    .pill {
      display: inline-flex;
      align-items: center;
      gap: 7px;
      padding: 6px 11px;
      border-radius: 999px;
      font-size: 12px;
      font-weight: 500;
      background: rgba(255, 255, 255, 0.07);
      border: 1px solid rgba(255, 255, 255, 0.13);
      color: var(--text-muted);
      white-space: nowrap;
    }

    .dot {
      width: 8px;
      height: 8px;
      border-radius: 50%;
      background: var(--text-soft);
      flex-shrink: 0;
    }
    .dot.ok { background: var(--emerald); box-shadow: 0 0 10px rgba(52, 211, 153, 0.75); }
    .dot.warn { background: var(--amber); box-shadow: 0 0 10px rgba(251, 191, 36, 0.65); }
    .dot.err { background: var(--rose); box-shadow: 0 0 10px rgba(251, 113, 133, 0.65); }

    .connector-bar {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
      padding: 12px 18px;
      margin-bottom: 18px;
      border-radius: var(--radius-lg);
      background: rgba(56, 189, 248, 0.07);
      border: 1px solid rgba(56, 189, 248, 0.22);
      font-size: 12.5px;
      color: var(--text-muted);
    }

    .connector-pills {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
      align-items: center;
    }

    .tabs {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
      padding: 6px;
      margin-bottom: 20px;
      border-radius: 16px;
      width: fit-content;
      max-width: 100%;
    }

    .tab-btn {
      appearance: none;
      border: 1px solid transparent;
      background: transparent;
      color: var(--text-muted);
      padding: 9px 16px;
      border-radius: 12px;
      font-size: 13.5px;
      font-weight: 600;
      cursor: pointer;
      transition: all 140ms ease;
    }

    .tab-btn:hover {
      color: var(--text);
      background: rgba(255, 255, 255, 0.06);
    }

    .tab-btn.active {
      color: var(--text);
      background: linear-gradient(180deg, rgba(255, 255, 255, 0.16), rgba(255, 255, 255, 0.09));
      border-color: rgba(255, 255, 255, 0.24);
      box-shadow: 0 6px 18px rgba(0, 0, 0, 0.25);
    }

    .panel { display: none; }
    .panel.active { display: block; }

    .grid-2 {
      display: grid;
      grid-template-columns: 1.25fr 0.95fr;
      gap: 18px;
    }

    @media (max-width: 880px) {
      .grid-2 { grid-template-columns: 1fr; }
    }

    .card {
      padding: 20px 22px;
      margin-bottom: 18px;
    }

    .card-head {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      margin-bottom: 14px;
    }

    .card-title {
      margin: 0;
      font-size: 16px;
      font-weight: 650;
      letter-spacing: -0.015em;
    }

    .muted { color: var(--text-muted); }
    .soft { color: var(--text-soft); }
    .small { font-size: 12.5px; }

    .btn {
      appearance: none;
      border: 1px solid var(--border);
      background: var(--glass-strong);
      color: var(--text);
      padding: 8px 14px;
      border-radius: 11px;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      gap: 7px;
      transition: all 140ms ease;
      text-decoration: none;
    }

    .btn:hover:not(:disabled) {
      background: var(--glass-hover);
      border-color: var(--border-strong);
      transform: translateY(-1px);
    }

    .btn:disabled {
      opacity: 0.45;
      cursor: not-allowed;
    }

    .btn-primary {
      background: linear-gradient(135deg, rgba(56, 189, 248, 0.92), rgba(129, 140, 248, 0.92));
      color: #06101f;
      border-color: rgba(255, 255, 255, 0.35);
    }

    .btn-primary:hover:not(:disabled) {
      filter: brightness(1.08);
      background: linear-gradient(135deg, rgba(56, 189, 248, 0.96), rgba(129, 140, 248, 0.96));
    }

    .btn-emerald {
      background: rgba(52, 211, 153, 0.16);
      border-color: rgba(52, 211, 153, 0.38);
      color: #a7f3d0;
    }

    .btn-amber {
      background: rgba(251, 191, 36, 0.15);
      border-color: rgba(251, 191, 36, 0.36);
      color: #fde68a;
    }

    .btn-rose {
      background: rgba(251, 113, 133, 0.15);
      border-color: rgba(251, 113, 133, 0.38);
      color: #fecdd3;
    }

    .btn-sm { padding: 6px 10px; font-size: 12px; border-radius: 9px; }

    .goal-hero {
      padding: 22px 24px;
      margin-bottom: 18px;
      background:
        radial-gradient(520px 260px at 90% 10%, rgba(56, 189, 248, 0.16), transparent 65%),
        var(--glass);
    }

    .goal-title {
      margin: 6px 0 6px;
      font-size: 24px;
      letter-spacing: -0.025em;
      line-height: 1.2;
    }

    .xp-track {
      height: 9px;
      border-radius: 999px;
      background: rgba(255, 255, 255, 0.09);
      overflow: hidden;
      margin: 12px 0 8px;
    }

    .xp-fill {
      height: 100%;
      border-radius: 999px;
      background: linear-gradient(90deg, var(--accent), var(--accent-2), var(--emerald));
      transition: width 320ms ease;
    }

    .stat-row {
      display: grid;
      grid-template-columns: repeat(4, minmax(0, 1fr));
      gap: 10px;
      margin-top: 14px;
    }

    @media (max-width: 640px) {
      .stat-row { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    }

    .stat-box {
      padding: 12px 14px;
      border-radius: var(--radius-md);
      background: rgba(255, 255, 255, 0.05);
      border: 1px solid rgba(255, 255, 255, 0.09);
    }

    .stat-val { font-size: 19px; font-weight: 700; letter-spacing: -0.02em; }
    .stat-lbl { font-size: 11.5px; color: var(--text-soft); margin-top: 2px; }

    .quest-list {
      display: flex;
      flex-direction: column;
      gap: 12px;
    }

    .quest-card {
      padding: 16px 18px;
      border-radius: var(--radius-lg);
      background: rgba(255, 255, 255, 0.055);
      border: 1px solid rgba(255, 255, 255, 0.11);
      transition: border-color 140ms ease, background 140ms ease;
    }

    .quest-card.done {
      border-color: rgba(52, 211, 153, 0.28);
      background: rgba(52, 211, 153, 0.06);
    }

    .quest-top {
      display: flex;
      flex-wrap: wrap;
      align-items: flex-start;
      justify-content: space-between;
      gap: 10px;
    }

    .quest-title {
      margin: 0;
      font-size: 15.5px;
      font-weight: 650;
    }

    .quest-desc {
      margin: 6px 0 0;
      font-size: 13.5px;
      line-height: 1.5;
      color: var(--text-muted);
    }

    .badges {
      display: flex;
      flex-wrap: wrap;
      gap: 6px;
      align-items: center;
    }

    .badge {
      display: inline-flex;
      align-items: center;
      gap: 5px;
      padding: 3px 9px;
      border-radius: 999px;
      font-size: 11px;
      font-weight: 600;
      text-transform: uppercase;
      letter-spacing: 0.04em;
      border: 1px solid rgba(255, 255, 255, 0.14);
      background: rgba(255, 255, 255, 0.07);
      color: var(--text-muted);
    }

    .badge.gentle { color: #a7f3d0; border-color: rgba(52, 211, 153, 0.34); background: rgba(52, 211, 153, 0.12); }
    .badge.steady { color: #bae6fd; border-color: rgba(56, 189, 248, 0.34); background: rgba(56, 189, 248, 0.12); }
    .badge.stretch { color: #ddd6fe; border-color: rgba(167, 139, 250, 0.36); background: rgba(167, 139, 250, 0.14); }
    .badge.completed { color: #a7f3d0; border-color: rgba(52, 211, 153, 0.42); background: rgba(52, 211, 153, 0.16); }
    .badge.partial { color: #fde68a; border-color: rgba(251, 191, 36, 0.4); background: rgba(251, 191, 36, 0.15); }
    .badge.box { color: #93c5fd; border-color: rgba(96, 165, 250, 0.45); background: rgba(59, 130, 246, 0.16); }

    .quest-actions {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 8px;
      margin-top: 12px;
    }

    .shot-preview {
      margin-top: 12px;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 12px;
      padding: 10px 12px;
      border-radius: 12px;
      background: rgba(0, 0, 0, 0.25);
      border: 1px solid rgba(255, 255, 255, 0.1);
    }

    .shot-preview img {
      width: 84px;
      height: 54px;
      object-fit: cover;
      border-radius: 8px;
      border: 1px solid rgba(255, 255, 255, 0.18);
    }

    .coach-note {
      margin-top: 14px;
      padding: 12px 14px;
      border-radius: 13px;
      background: rgba(129, 140, 248, 0.11);
      border: 1px solid rgba(129, 140, 248, 0.28);
      font-size: 13.5px;
      line-height: 1.5;
      color: #e0e7ff;
    }

    /* Check-in Chat */
    .chat-box {
      display: flex;
      flex-direction: column;
      gap: 12px;
      max-height: 460px;
      overflow-y: auto;
      padding: 6px 4px 12px;
    }

    .msg {
      max-width: 86%;
      padding: 12px 15px;
      border-radius: 16px;
      font-size: 14px;
      line-height: 1.55;
      white-space: pre-wrap;
      word-break: break-word;
    }

    .msg.user {
      align-self: flex-end;
      background: linear-gradient(135deg, rgba(56, 189, 248, 0.26), rgba(129, 140, 248, 0.26));
      border: 1px solid rgba(125, 211, 252, 0.34);
    }

    .msg.assistant {
      align-self: flex-start;
      background: rgba(255, 255, 255, 0.075);
      border: 1px solid rgba(255, 255, 255, 0.13);
    }

    .msg.streaming {
      border-color: rgba(56, 189, 248, 0.45);
      box-shadow: 0 0 24px rgba(56, 189, 248, 0.14);
    }

    .msg-meta {
      display: flex;
      flex-wrap: wrap;
      gap: 6px;
      align-items: center;
      font-size: 11px;
      color: var(--text-soft);
      margin-top: 6px;
    }

    .prompt-chips {
      display: flex;
      flex-wrap: wrap;
      gap: 8px;
      margin: 10px 0 12px;
    }

    .chip {
      appearance: none;
      border: 1px solid rgba(255, 255, 255, 0.14);
      background: rgba(255, 255, 255, 0.06);
      color: var(--text-muted);
      padding: 6px 11px;
      border-radius: 999px;
      font-size: 12px;
      cursor: pointer;
      transition: all 140ms ease;
    }

    .chip:hover {
      background: rgba(255, 255, 255, 0.13);
      color: var(--text);
    }

    .composer {
      display: flex;
      gap: 10px;
      align-items: flex-end;
      margin-top: 8px;
    }

    textarea, input[type="text"], select {
      width: 100%;
      background: rgba(6, 10, 20, 0.55);
      border: 1px solid var(--border);
      border-radius: 12px;
      color: var(--text);
      padding: 11px 13px;
      font-family: inherit;
      font-size: 14px;
      outline: none;
      transition: border-color 140ms ease;
    }

    textarea:focus, input[type="text"]:focus, select:focus {
      border-color: rgba(56, 189, 248, 0.65);
    }

    .mic-recording {
      animation: pulse 1.1s infinite;
      background: rgba(251, 113, 133, 0.25) !important;
      border-color: rgba(251, 113, 133, 0.65) !important;
      color: #fecdd3 !important;
    }

    @keyframes pulse {
      0%, 100% { box-shadow: 0 0 0 0 rgba(251, 113, 133, 0.45); }
      50% { box-shadow: 0 0 0 8px rgba(251, 113, 133, 0); }
    }

    /* Milestones & Artifacts */
    .ms-item {
      padding: 14px 16px;
      border-radius: 14px;
      background: rgba(255, 255, 255, 0.05);
      border: 1px solid rgba(255, 255, 255, 0.1);
      margin-bottom: 10px;
    }

    .artifact-row {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      padding: 12px 14px;
      border-radius: 13px;
      background: rgba(255, 255, 255, 0.05);
      border: 1px solid rgba(255, 255, 255, 0.1);
      margin-bottom: 8px;
    }

    .share-card {
      padding: 22px;
      border-radius: 20px;
      background:
        radial-gradient(360px 200px at 85% 15%, rgba(56, 189, 248, 0.28), transparent 70%),
        radial-gradient(300px 220px at 10% 90%, rgba(52, 211, 153, 0.22), transparent 70%),
        linear-gradient(145deg, #0d1629, #131c33);
      border: 1px solid rgba(255, 255, 255, 0.22);
    }

    /* Modal */
    .modal-backdrop {
      position: fixed;
      inset: 0;
      background: rgba(4, 8, 16, 0.72);
      backdrop-filter: blur(10px);
      display: none;
      align-items: center;
      justify-content: center;
      padding: 20px;
      z-index: 50;
    }
    .modal-backdrop.open { display: flex; }

    .modal {
      width: 100%;
      max-width: 580px;
      max-height: 86vh;
      overflow-y: auto;
      padding: 22px 24px;
      background: #10182b;
      border: 1px solid rgba(255, 255, 255, 0.2);
      border-radius: 22px;
      box-shadow: 0 30px 70px rgba(0, 0, 0, 0.65);
    }

    .field { margin-bottom: 14px; }
    .field label {
      display: block;
      font-size: 12.5px;
      font-weight: 600;
      color: var(--text-muted);
      margin-bottom: 6px;
    }

    .toast {
      position: fixed;
      bottom: 22px;
      right: 22px;
      max-width: 420px;
      padding: 12px 16px;
      border-radius: 14px;
      background: rgba(15, 23, 42, 0.94);
      border: 1px solid rgba(255, 255, 255, 0.22);
      color: var(--text);
      font-size: 13.5px;
      box-shadow: 0 18px 40px rgba(0, 0, 0, 0.55);
      transform: translateY(18px);
      opacity: 0;
      pointer-events: none;
      transition: all 180ms ease;
      z-index: 80;
    }
    .toast.show { transform: translateY(0); opacity: 1; }

    .code-pre {
      background: rgba(0, 0, 0, 0.38);
      border: 1px solid rgba(255, 255, 255, 0.12);
      border-radius: 12px;
      padding: 14px;
      overflow-x: auto;
      font-size: 13px;
      line-height: 1.55;
      white-space: pre-wrap;
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      color: #e2e8f0;
    }

    footer {
      margin-top: 28px;
      text-align: center;
      font-size: 12.5px;
      color: var(--text-soft);
    }

    footer a { color: var(--accent); text-decoration: none; }
    footer a:hover { text-decoration: underline; }
  </style>
</head>
<body>
  <div class="shell">
    <header class="glass topbar">
      <div class="brand">
        <div class="brand-mark">P</div>
        <div>
          <h1>Pfad <span class="ipa">/pfaːt/</span></h1>
          <p class="subtitle">Adaptive goal-coaching agent · Pi Durable on a Fly.io Sprite · macOS, iOS &amp; Web</p>
        </div>
      </div>
      <div class="status-strip">
        <span class="pill" id="conn-pill"><span class="dot warn" id="conn-dot"></span><span id="conn-text">Connecting to Sprite…</span></span>
        <span class="pill" id="model-pill">Model: —</span>
        <span class="pill" id="sprite-pill">Sprite: —</span>
      </div>
    </header>

    <div class="connector-bar">
      <div><strong>Fly.io Sprites Connectors</strong> · Zero API keys on the VM — calls route through <code>sprite.internal/v1/gateway</code></div>
      <div class="connector-pills" id="connector-pills">
        <span class="pill"><span class="dot"></span>Probing connectors…</span>
      </div>
    </div>

    <nav class="glass tabs" role="tablist">
      <button class="tab-btn active" data-tab="today">Today</button>
      <button class="tab-btn" data-tab="checkin">Check-in &amp; Voice</button>
      <button class="tab-btn" data-tab="progress">Progress &amp; Artifacts</button>
      <button class="tab-btn" data-tab="connectors">Connectors &amp; Architecture</button>
    </nav>

    <!-- TODAY TAB -->
    <section class="panel active" id="panel-today">
      <div class="glass goal-hero" id="goal-hero"></div>

      <div class="glass card">
        <div class="card-head">
          <div>
            <h2 class="card-title">Today's Focus Quests</h2>
            <div class="small muted" id="quest-subtitle">1–3 actionable steps so momentum never breaks</div>
          </div>
          <div style="display:flex; gap:8px; flex-wrap:wrap;">
            <button class="btn btn-sm" id="toggle-all-quests-btn">Show All Quests</button>
            <button class="btn btn-sm" id="open-add-quest-btn">+ Add Quest</button>
            <button class="btn btn-sm btn-primary" id="open-plan-goal-btn">✨ Plan New Goal</button>
          </div>
        </div>
        <div class="quest-list" id="quest-list"></div>
      </div>
    </section>

    <!-- CHECK-IN TAB -->
    <section class="panel" id="panel-checkin">
      <div class="glass card">
        <div class="card-head">
          <div>
            <h2 class="card-title">Coach Check-in (Pi Durable Runtime)</h2>
            <div class="small muted">Tell Pfad how today went — it logs partial progress, adapts difficulty, and writes practice artifacts to the Sprite disk.</div>
          </div>
          <div style="display:flex; gap:8px;">
            <button class="btn btn-sm btn-rose" id="abort-btn" style="display:none;">Stop Generation</button>
          </div>
        </div>

        <div class="chat-box" id="chat-box"></div>

        <div class="prompt-chips" id="prompt-chips">
          <button class="chip" data-prompt="Today was rough and I only have 10 minutes of energy. Log partial progress and reshape my next quest to be gentle.">Rough day — adapt difficulty</button>
          <button class="chip" data-prompt="Write a concise 10-minute guided drill artifact on disk for my current quest and link it to the step.">Generate practice artifact</button>
          <button class="chip" data-prompt="I completed today's step and feel energized! Review my progress and suggest a steady next step.">Log win &amp; keep momentum</button>
        </div>

        <div class="composer">
          <button class="btn" id="mic-btn" title="Hold or click to record voice check-in via Deepgram Nova-3 Sprites Connector">🎙️ Voice (Deepgram)</button>
          <textarea id="checkin-input" rows="2" placeholder="Share how today's step went, or tap Voice to transcribe with Deepgram Nova-3…"></textarea>
          <button class="btn btn-primary" id="send-checkin-btn">Send</button>
        </div>
        <div class="small soft" id="voice-status" style="margin-top:8px;"></div>
      </div>
    </section>

    <!-- PROGRESS & ARTIFACTS TAB -->
    <section class="panel" id="panel-progress">
      <div class="grid-2">
        <div>
          <div class="glass card">
            <div class="card-head">
              <h2 class="card-title">Milestones</h2>
              <span class="small muted" id="ms-count"></span>
            </div>
            <div id="milestones-list"></div>
          </div>

          <div class="glass card">
            <div class="card-head">
              <div>
                <h2 class="card-title">Sprite Disk Artifacts</h2>
                <div class="small muted">Real files created by the Pi Durable agent on the Sprite</div>
              </div>
            </div>
            <div id="artifacts-list"></div>
          </div>
        </div>

        <div>
          <div class="glass card">
            <div class="card-head">
              <h2 class="card-title">Shareable Progress Card</h2>
              <button class="btn btn-sm" id="copy-share-btn">Copy Summary</button>
            </div>
            <div class="share-card" id="share-card"></div>
          </div>
        </div>
      </div>
    </section>

    <!-- CONNECTORS & ARCHITECTURE TAB -->
    <section class="panel" id="panel-connectors">
      <div class="grid-2">
        <div class="glass card">
          <div class="card-head">
            <div>
              <h2 class="card-title">Live Sprites Connectors</h2>
              <div class="small muted">Auto-probed via <code>sprite-env connectors list</code></div>
            </div>
            <button class="btn btn-sm" id="refresh-health-btn">Re-probe</button>
          </div>
          <div id="connectors-detail"></div>
        </div>

        <div>
          <div class="glass card">
            <div class="card-head">
              <h2 class="card-title">Model Provider &amp; Custom Instructions</h2>
            </div>
            <div class="field">
              <label for="provider-select">Active Model Provider</label>
              <div style="display:flex; gap:8px;">
                <select id="provider-select"></select>
                <button class="btn btn-primary" id="save-provider-btn">Switch</button>
              </div>
              <div class="small soft" id="provider-hint" style="margin-top:6px;"></div>
            </div>
            <div class="field" style="margin-top:16px;">
              <label for="instructions-input">Custom Coaching Instructions (persisted in SQLite)</label>
              <textarea id="instructions-input" rows="4" placeholder="e.g., Keep steps under 15 minutes on weekdays, prefer concise bulleted guides…"></textarea>
              <div style="margin-top:8px; display:flex; justify-content:flex-end;">
                <button class="btn btn-sm btn-primary" id="save-instructions-btn">Save Instructions</button>
              </div>
            </div>
          </div>

          <div class="glass card">
            <h2 class="card-title" style="margin-bottom:10px;">Why Fly.io Sprite + Pi Durable?</h2>
            <ul class="small muted" style="line-height:1.65; padding-left:18px; margin:0;">
              <li><strong>Multi-day SQLite durability:</strong> Pi Durable stores conversations, quests, milestones, XP, and scheduled check-ins on the Sprite disk — surviving sleep/wake cycles cleanly.</li>
              <li><strong>Zero secrets on the VM:</strong> LLM inference (OpenRouter / OpenAI / Anthropic), voice transcription (<strong>Deepgram Nova-3</strong>), and proof screenshot archiving (<strong>Box</strong>) run through Fly.io Sprites Connectors.</li>
              <li><strong>Real artifacts on Linux:</strong> The agent writes practice guides &amp; drills directly to disk and serves them to macOS, iOS, and this web companion.</li>
              <li><strong>Native Apple clients:</strong> Companion macOS 26 &amp; iOS 26 SwiftUI Liquid Glass apps connect to this exact Sprite bridge API.</li>
            </ul>
          </div>
        </div>
      </div>
    </section>

    <footer>
      Built for <a href="https://fly.io/hackmas/" target="_blank" rel="noopener">Fly.io Hack-mas 2026</a> ·
      <a href="/health" target="_blank" rel="noopener">JSON Health</a> ·
      <a href="/state" target="_blank" rel="noopener">JSON State</a>
    </footer>
  </div>

  <!-- PLAN GOAL MODAL -->
  <div class="modal-backdrop" id="modal-plan">
    <div class="modal">
      <div class="card-head">
        <h3 class="card-title">✨ Plan a New Goal</h3>
        <button class="btn btn-sm" data-close="modal-plan">Close</button>
      </div>
      <p class="small muted" style="margin-top:0;">The planner model generates tailored milestones and an ordered roadmap of bite-sized quests saved directly to Pi Durable SQLite.</p>
      <div class="field">
        <label for="plan-title">Goal Title</label>
        <input type="text" id="plan-title" placeholder="e.g., Run a 10K without stopping, Learn jazz piano chords, Ship an iOS app" />
      </div>
      <div class="field">
        <label for="plan-desc">Description (optional)</label>
        <textarea id="plan-desc" rows="2" placeholder="What does success look like?"></textarea>
      </div>
      <div class="field">
        <label for="plan-ctx">Schedule &amp; Constraints (optional)</label>
        <textarea id="plan-ctx" rows="2" placeholder="e.g., 20 mins on weekdays, beginner level, recovering from busy work week"></textarea>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button class="btn" data-close="modal-plan">Cancel</button>
        <button class="btn btn-primary" id="submit-plan-btn">Generate Plan</button>
      </div>
    </div>
  </div>

  <!-- ADD QUEST MODAL -->
  <div class="modal-backdrop" id="modal-quest">
    <div class="modal">
      <div class="card-head">
        <h3 class="card-title">+ Add Quest</h3>
        <button class="btn btn-sm" data-close="modal-quest">Close</button>
      </div>
      <div class="field">
        <label for="quest-title-input">Quest Title</label>
        <input type="text" id="quest-title-input" placeholder="e.g., 10-minute C major scale warm-up" />
      </div>
      <div class="field">
        <label for="quest-desc-input">Description</label>
        <textarea id="quest-desc-input" rows="2" placeholder="Concrete, low-friction action for today"></textarea>
      </div>
      <div class="field">
        <label for="quest-diff-input">Difficulty</label>
        <select id="quest-diff-input">
          <option value="gentle">Gentle (low energy / 10 min)</option>
          <option value="steady" selected>Steady (regular / 20 min)</option>
          <option value="stretch">Stretch (high focus / 30 min)</option>
        </select>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button class="btn" data-close="modal-quest">Cancel</button>
        <button class="btn btn-primary" id="submit-quest-btn">Create Quest</button>
      </div>
    </div>
  </div>

  <!-- ARTIFACT VIEWER MODAL -->
  <div class="modal-backdrop" id="modal-artifact">
    <div class="modal" style="max-width:740px;">
      <div class="card-head">
        <h3 class="card-title" id="artifact-modal-title">Artifact</h3>
        <div style="display:flex; gap:8px;">
          <a class="btn btn-sm" id="artifact-raw-link" target="_blank" rel="noopener">Open Raw ↗</a>
          <button class="btn btn-sm" data-close="modal-artifact">Close</button>
        </div>
      </div>
      <pre class="code-pre" id="artifact-modal-body"></pre>
    </div>
  </div>

  <input type="file" id="hidden-shot-input" accept="image/*" style="display:none;" />
  <div class="toast" id="toast"></div>

  <script>
    const BOOT = ${initialConfig};
    let snapshot = null;
    let healthData = null;
    let showAllQuests = false;
    let activeShotQuestId = null;
    let mediaRecorder = null;
    let audioChunks = [];
    let isRecording = false;
    let toastTimer = null;

    function esc(v) {
      return String(v ?? "")
        .replace(/&/g, "&amp;")
        .replace(/</g, "&lt;")
        .replace(/>/g, "&gt;")
        .replace(/"/g, "&quot;")
        .replace(/'/g, "&#39;");
    }

    function showToast(msg, ms = 3600) {
      const el = document.getElementById("toast");
      el.textContent = msg;
      el.classList.add("show");
      clearTimeout(toastTimer);
      toastTimer = setTimeout(() => el.classList.remove("show"), ms);
    }

    async function api(path, opts = {}) {
      const res = await fetch(path, opts);
      const text = await res.text();
      let data = {};
      try { data = text ? JSON.parse(text) : {}; } catch { data = { raw: text }; }
      if (!res.ok) {
        throw new Error(data.error || ("HTTP " + res.status));
      }
      return data;
    }

    // Tabs
    document.querySelectorAll(".tab-btn").forEach((btn) => {
      btn.addEventListener("click", () => {
        document.querySelectorAll(".tab-btn").forEach((b) => b.classList.remove("active"));
        document.querySelectorAll(".panel").forEach((p) => p.classList.remove("active"));
        btn.classList.add("active");
        document.getElementById("panel-" + btn.dataset.tab).classList.add("active");
      });
    });

    // Modals
    function openModal(id) { document.getElementById(id).classList.add("open"); }
    function closeModal(id) { document.getElementById(id).classList.remove("open"); }
    document.querySelectorAll("[data-close]").forEach((el) => {
      el.addEventListener("click", () => closeModal(el.dataset.close));
    });
    document.querySelectorAll(".modal-backdrop").forEach((el) => {
      el.addEventListener("click", (e) => { if (e.target === el) el.classList.remove("open"); });
    });

    function renderConnectors() {
      const pillsEl = document.getElementById("connector-pills");
      const detailEl = document.getElementById("connectors-detail");
      if (!healthData || !healthData.connectors) return;

      const labels = {
        openrouter: "OpenRouter",
        openai: "OpenAI",
        anthropic: "Anthropic",
        deepgram: "Deepgram",
        box: "Box"
      };

      const entries = Object.entries(healthData.connectors);
      pillsEl.innerHTML = entries.map(([key, c]) => {
        const dotClass = c.status === "connected" ? "ok" : c.status === "restricted" ? "warn" : "";
        return '<span class="pill"><span class="dot ' + dotClass + '"></span>' + esc(labels[key] || key) + ': ' + esc(c.status) + '</span>';
      }).join("");

      detailEl.innerHTML = entries.map(([key, c]) => {
        const dotClass = c.status === "connected" ? "ok" : c.status === "restricted" ? "warn" : "";
        return '<div class="ms-item">' +
          '<div style="display:flex; justify-content:space-between; align-items:center; gap:8px;">' +
            '<strong>' + esc(labels[key] || key) + '</strong>' +
            '<span class="pill"><span class="dot ' + dotClass + '"></span>' + esc(c.status) + '</span>' +
          '</div>' +
          '<div class="small soft" style="margin-top:6px; word-break:break-all;">Gateway: <code>' + esc(c.baseUrl || "auto-discovered on Sprite") + '</code></div>' +
          (c.reason ? '<div class="small" style="color:#fde68a; margin-top:4px;">' + esc(c.reason) + '</div>' : '') +
        '</div>';
      }).join("");
    }

    function renderGoalHero() {
      const el = document.getElementById("goal-hero");
      const state = snapshot?.state;
      if (!state) {
        el.innerHTML = '<div class="muted">Loading Sprite state…</div>';
        return;
      }

      const goal = state.goal;
      const mom = state.momentum || {};
      if (!goal) {
        el.innerHTML =
          '<div class="badge steady">Ready for your path</div>' +
          '<h2 class="goal-title">Set your first long-term goal</h2>' +
          '<p class="muted" style="margin:6px 0 14px;">Pfad turns ambitious goals into 1–3 low-friction quests per day and adapts whenever life gets busy.</p>' +
          '<button class="btn btn-primary" onclick="openModal(\\'modal-plan\\')">✨ Plan a Goal Now</button>';
        return;
      }

      const pct = Math.min(100, Math.round(((goal.xp || 0) / Math.max(1, goal.nextLevelXp || 100)) * 100));
      el.innerHTML =
        '<div style="display:flex; flex-wrap:wrap; justify-content:space-between; align-items:center; gap:10px;">' +
          '<span class="badge steady">Level ' + esc(goal.level) + ' · ' + esc(goal.levelTitle) + '</span>' +
          (mom.energyLevel ? '<span class="badge">Energy: ' + esc(mom.energyLevel) + '</span>' : '') +
        '</div>' +
        '<h2 class="goal-title">' + esc(goal.title) + '</h2>' +
        (goal.description ? '<p class="muted" style="margin:0;">' + esc(goal.description) + '</p>' : '') +
        '<div class="xp-track"><div class="xp-fill" style="width:' + pct + '%"></div></div>' +
        '<div class="small soft" style="display:flex; justify-content:space-between;">' +
          '<span>' + esc(goal.xp) + ' / ' + esc(goal.nextLevelXp) + ' XP to next level</span>' +
          '<span>' + pct + '%</span>' +
        '</div>' +
        '<div class="stat-row">' +
          '<div class="stat-box"><div class="stat-val">' + esc(mom.activeDays || 0) + '</div><div class="stat-lbl">Active Days</div></div>' +
          '<div class="stat-box"><div class="stat-val">' + esc(mom.completedSteps || 0) + '</div><div class="stat-lbl">Completed Quests</div></div>' +
          '<div class="stat-box"><div class="stat-val">' + esc(mom.partialSteps || 0) + '</div><div class="stat-lbl">Partial Wins</div></div>' +
          '<div class="stat-box"><div class="stat-val">' + esc((snapshot.artifacts || []).length) + '</div><div class="stat-lbl">Sprite Artifacts</div></div>' +
        '</div>' +
        (mom.coachNote ? '<div class="coach-note"><strong>Coach Note:</strong> ' + esc(mom.coachNote) + '</div>' : '');
    }

    function renderQuests() {
      const listEl = document.getElementById("quest-list");
      const subEl = document.getElementById("quest-subtitle");
      const toggleBtn = document.getElementById("toggle-all-quests-btn");
      const quests = snapshot?.state?.quests || [];

      const pending = quests.filter((q) => q.status === "pending");
      const visible = showAllQuests
        ? quests
        : (pending.length > 0 ? pending.slice(0, 3) : quests.slice(Math.max(0, quests.length - 3)));

      toggleBtn.textContent = showAllQuests ? "Focus Mode (Top 3)" : ("Show All Quests (" + quests.length + ")");
      subEl.textContent = showAllQuests
        ? ("Showing all " + quests.length + " quests in your durable roadmap")
        : ("Showing " + visible.length + " focused steps out of " + quests.length + " total");

      if (visible.length === 0) {
        listEl.innerHTML = '<div class="muted small">No quests yet. Click <strong>✨ Plan New Goal</strong> or <strong>+ Add Quest</strong> above to get started.</div>';
        return;
      }

      listEl.innerHTML = visible.map((q) => {
        const disabledAttr = BOOT.readOnly ? "disabled" : "";
        const shot = q.screenshot;
        let shotHtml = "";
        if (shot) {
          const isBox = shot.storage === "box" || shot.storage === "box+local";
          shotHtml =
            '<div class="shot-preview">' +
              '<img src="/screenshots/' + encodeURIComponent(shot.filename) + '" alt="Quest proof screenshot" />' +
              '<div style="flex:1; min-width:160px;">' +
                '<div class="badges">' +
                  '<span class="badge ' + (isBox ? 'box' : '') + '">' + (isBox ? '☁️ Synced to Box' : 'Saved on Sprite') + '</span>' +
                  (shot.caption ? '<span class="small muted">' + esc(shot.caption) + '</span>' : '') +
                '</div>' +
                (shot.boxWebUrl
                  ? '<div style="margin-top:6px;"><a class="btn btn-sm" href="' + esc(shot.boxWebUrl) + '" target="_blank" rel="noopener">Open in Box ↗</a></div>'
                  : '') +
              '</div>' +
            '</div>';
        }

        return '<div class="quest-card ' + (q.status === "completed" ? "done" : "") + '">' +
          '<div class="quest-top">' +
            '<div style="flex:1; min-width:220px;">' +
              '<h3 class="quest-title">' + esc(q.title) + '</h3>' +
              (q.description ? '<p class="quest-desc">' + esc(q.description) + '</p>' : '') +
              (q.partialNote ? '<p class="small" style="color:#fde68a; margin:6px 0 0;">Partial note: ' + esc(q.partialNote) + '</p>' : '') +
            '</div>' +
            '<div class="badges">' +
              '<span class="badge ' + esc(q.difficulty) + '">' + esc(q.difficulty) + '</span>' +
              '<span class="badge ' + esc(q.status) + '">' + esc(q.status) + '</span>' +
            '</div>' +
          '</div>' +
          shotHtml +
          '<div class="quest-actions">' +
            (q.status !== "completed"
              ? '<button class="btn btn-sm btn-emerald" ' + disabledAttr + ' onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'completed\\')">✓ Complete</button>'
              : '<button class="btn btn-sm" ' + disabledAttr + ' onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'pending\\')">↺ Reopen</button>') +
            (q.status === "pending"
              ? '<button class="btn btn-sm btn-amber" ' + disabledAttr + ' onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'partial\\')">◐ Partial Win</button>'
              : '') +
            '<button class="btn btn-sm" ' + disabledAttr + ' onclick="pickScreenshot(\\'' + esc(q.id) + '\\')">📷 Upload Proof → Box</button>' +
            '<button class="btn btn-sm" ' + disabledAttr + ' onclick="uploadDemoProof(\\'' + esc(q.id) + '\\', \\'' + esc(q.title) + '\\')">✨ 1-Click Proof → Box</button>' +
            (q.artifactName
              ? '<button class="btn btn-sm" onclick="viewArtifact(\\'' + esc(q.artifactName) + '\\')">📄 ' + esc(q.artifactName) + '</button>'
              : '') +
          '</div>' +
        '</div>';
      }).join("");
    }

    function renderChat() {
      const box = document.getElementById("chat-box");
      const abortBtn = document.getElementById("abort-btn");
      const messages = snapshot?.messages || [];
      const live = snapshot?.live || { busy: false, streamingText: "", activeTools: [] };

      abortBtn.style.display = live.busy ? "inline-flex" : "none";

      let html = "";
      if (messages.length === 0 && !live.busy) {
        html = '<div class="muted small" style="padding:14px 4px;">No check-ins yet. Try one of the quick prompts below or record a voice check-in with Deepgram Nova-3!</div>';
      } else {
        html = messages.map((m) => {
          const tools = (m.toolNames || []).map((t) => '<span class="badge">' + esc(t) + '</span>').join("");
          return '<div class="msg ' + esc(m.role) + '">' +
            esc(m.text) +
            (tools ? '<div class="msg-meta">' + tools + '</div>' : '') +
          '</div>';
        }).join("");
      }

      if (live.busy) {
        const toolBadges = (live.activeTools || []).map((t) => '<span class="badge steady">⚙ ' + esc(t.name) + ' (' + esc(t.status) + ')</span>').join("");
        html += '<div class="msg assistant streaming">' +
          (live.streamingText ? esc(live.streamingText) : '<span class="muted">Pfad coach is thinking…</span>') +
          (toolBadges ? '<div class="msg-meta">' + toolBadges + '</div>' : '') +
        '</div>';
      }

      if (live.runFailure) {
        html += '<div class="msg assistant" style="border-color:rgba(251,113,133,0.45); color:#fecdd3;">' +
          '<strong>Agent error:</strong> ' + esc(live.runFailure.reason) +
          (live.runFailure.detail ? ' — ' + esc(live.runFailure.detail) : '') +
        '</div>';
      }

      box.innerHTML = html;
      box.scrollTop = box.scrollHeight;
    }

    function renderProgressAndArtifacts() {
      const msList = document.getElementById("milestones-list");
      const msCount = document.getElementById("ms-count");
      const artList = document.getElementById("artifacts-list");
      const shareEl = document.getElementById("share-card");

      const milestones = snapshot?.state?.milestones || [];
      const artifacts = snapshot?.artifacts || [];
      const goal = snapshot?.state?.goal;
      const mom = snapshot?.state?.momentum || {};

      msCount.textContent = milestones.length + " total";
      msList.innerHTML = milestones.length === 0
        ? '<div class="muted small">Milestones will appear once a goal plan is generated.</div>'
        : milestones.map((m) => {
            const pct = Math.round((m.progress || 0) * 100);
            return '<div class="ms-item">' +
              '<div style="display:flex; justify-content:space-between; align-items:center; gap:8px;">' +
                '<strong>' + esc(m.title) + '</strong>' +
                '<span class="badge ' + esc(m.status) + '">' + esc(m.status) + ' · ' + pct + '%</span>' +
              '</div>' +
              (m.description ? '<div class="small muted" style="margin-top:4px;">' + esc(m.description) + '</div>' : '') +
              '<div class="xp-track" style="height:6px; margin:10px 0 0;"><div class="xp-fill" style="width:' + pct + '%"></div></div>' +
            '</div>';
          }).join("");

      artList.innerHTML = artifacts.length === 0
        ? '<div class="muted small">No artifacts on Sprite disk yet. Ask the coach to write a practice guide or drill!</div>'
        : artifacts.map((a) => {
            const kb = Math.max(1, Math.round((a.sizeBytes || 0) / 1024));
            return '<div class="artifact-row">' +
              '<div>' +
                '<div><strong>' + esc(a.title || a.name) + '</strong></div>' +
                '<div class="small soft">' + esc(a.name) + ' · ' + kb + ' KB</div>' +
              '</div>' +
              '<button class="btn btn-sm" onclick="viewArtifact(\\'' + esc(a.name) + '\\')">View</button>' +
            '</div>';
          }).join("");

      const boxCount = (snapshot?.state?.quests || []).filter((q) => q.screenshot && (q.screenshot.storage === "box" || q.screenshot.storage === "box+local")).length;
      shareEl.innerHTML =
        '<div style="display:flex; justify-content:space-between; align-items:center;">' +
          '<span class="badge steady">Pfad /pfaːt/</span>' +
          '<span class="small soft">Fly.io Sprite</span>' +
        '</div>' +
        '<h3 style="margin:12px 0 4px; font-size:21px;">' + esc(goal ? goal.title : "Ready for the next path") + '</h3>' +
        '<div class="small muted">' + esc(goal ? ("Level " + goal.level + " · " + goal.levelTitle) : "Adaptive personal goal coaching") + '</div>' +
        '<div class="stat-row" style="grid-template-columns:repeat(3, minmax(0, 1fr)); margin-top:16px;">' +
          '<div class="stat-box"><div class="stat-val">' + esc(mom.activeDays || 0) + '</div><div class="stat-lbl">Active Days</div></div>' +
          '<div class="stat-box"><div class="stat-val">' + esc(mom.completedSteps || 0) + '</div><div class="stat-lbl">Quests Done</div></div>' +
          '<div class="stat-box"><div class="stat-val">' + esc(boxCount) + '</div><div class="stat-lbl">Box Proofs</div></div>' +
        '</div>';
    }

    function renderSettings() {
      const select = document.getElementById("provider-select");
      const hint = document.getElementById("provider-hint");
      const instr = document.getElementById("instructions-input");
      const providers = snapshot?.providers || [];
      const selected = snapshot?.provider || snapshot?.state?.settings?.selectedProvider;

      select.innerHTML = providers.map((p) => {
        const suffix = p.available ? " (Connected)" : (" (" + p.status + ")");
        return '<option value="' + esc(p.id) + '" ' + (p.id === selected ? "selected" : "") + '>' + esc(p.name + suffix) + '</option>';
      }).join("");

      const activeP = providers.find((p) => p.id === selected);
      hint.textContent = activeP
        ? ("Planner: " + activeP.plannerModel + " · Agent: " + activeP.agentModel + (activeP.reason ? " — " + activeP.reason : ""))
        : "";

      if (document.activeElement !== instr) {
        instr.value = snapshot?.state?.customInstructions || "";
      }
    }

    function renderAll() {
      if (!snapshot) return;
      document.getElementById("model-pill").textContent = "Model: " + (snapshot.model || "—");
      document.getElementById("sprite-pill").textContent = "Sprite: " + (snapshot.spriteName || BOOT.spriteName || "local");
      renderGoalHero();
      renderQuests();
      renderChat();
      renderProgressAndArtifacts();
      renderSettings();
    }

    async function loadHealth() {
      try {
        healthData = await api("/health");
        renderConnectors();
      } catch (err) {
        console.error(err);
      }
    }

    function connectSSE() {
      const dot = document.getElementById("conn-dot");
      const txt = document.getElementById("conn-text");
      const es = new EventSource("/events");

      es.addEventListener("open", () => {
        dot.className = "dot ok";
        txt.textContent = "Live SSE connected";
      });

      es.addEventListener("snapshot", (e) => {
        snapshot = JSON.parse(e.data);
        renderAll();
      });

      es.addEventListener("state", (e) => {
        const payload = JSON.parse(e.data);
        if (snapshot) {
          snapshot.state = payload.state;
          snapshot.artifacts = payload.artifacts;
          renderAll();
        }
      });

      es.addEventListener("live", (e) => {
        const payload = JSON.parse(e.data);
        if (snapshot) {
          snapshot.live = payload;
          renderChat();
        }
      });

      es.addEventListener("messages", (e) => {
        const payload = JSON.parse(e.data);
        if (snapshot) {
          snapshot.messages = payload.messages;
          renderChat();
        }
      });

      es.onerror = () => {
        dot.className = "dot warn";
        txt.textContent = "Reconnecting…";
      };
    }

    // Actions
    window.setQuestStatus = async function(id, status) {
      try {
        await api("/quests/" + encodeURIComponent(id), {
          method: "PATCH",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ status })
        });
        showToast("Quest marked " + status + "!");
      } catch (err) {
        showToast("Error: " + err.message);
      }
    };

    window.pickScreenshot = function(questId) {
      activeShotQuestId = questId;
      document.getElementById("hidden-shot-input").click();
    };

    document.getElementById("hidden-shot-input").addEventListener("change", async (e) => {
      const file = e.target.files?.[0];
      e.target.value = "";
      if (!file || !activeShotQuestId) return;
      try {
        showToast("Uploading proof screenshot to Sprite & Box…");
        const buf = await file.arrayBuffer();
        const res = await api("/quests/" + encodeURIComponent(activeShotQuestId) + "/screenshot?filename=" + encodeURIComponent(file.name), {
          method: "POST",
          headers: {
            "Content-Type": file.type || "image/png",
            "X-Pfad-Caption": "Uploaded from Pfad Web Demo"
          },
          body: buf
        });
        showToast(res.boxUploaded ? "☁️ Proof screenshot synced to Box!" : (res.boxWarning || "Saved locally on Sprite."));
      } catch (err) {
        showToast("Upload failed: " + err.message);
      }
    });

    window.uploadDemoProof = async function(questId, questTitle) {
      try {
        showToast("Generating proof card & syncing to Box…");
        const canvas = document.createElement("canvas");
        canvas.width = 960;
        canvas.height = 540;
        const ctx = canvas.getContext("2d");
        const grad = ctx.createLinearGradient(0, 0, 960, 540);
        grad.addColorStop(0, "#0b1224");
        grad.addColorStop(1, "#182848");
        ctx.fillStyle = grad;
        ctx.fillRect(0, 0, 960, 540);
        ctx.fillStyle = "rgba(56, 189, 248, 0.22)";
        ctx.beginPath(); ctx.arc(820, 100, 180, 0, Math.PI * 2); ctx.fill();
        ctx.fillStyle = "#38bdf8";
        ctx.font = "700 28px -apple-system, system-ui, sans-serif";
        ctx.fillText("PFAD /pfaːt/ · QUEST PROOF", 56, 92);
        ctx.fillStyle = "#f8fafc";
        ctx.font = "700 40px -apple-system, system-ui, sans-serif";
        ctx.fillText(String(questTitle).slice(0, 38), 56, 210);
        ctx.fillStyle = "#34d399";
        ctx.font = "600 26px -apple-system, system-ui, sans-serif";
        ctx.fillText("✓ Verified · Synced via Fly.io Box Connector", 56, 300);
        ctx.fillStyle = "#94a3b8";
        ctx.font = "500 22px ui-monospace, Menlo, monospace";
        ctx.fillText("Timestamp: " + new Date().toISOString(), 56, 460);

        const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/png"));
        const res = await api("/quests/" + encodeURIComponent(questId) + "/screenshot?filename=pfad-proof.png", {
          method: "POST",
          headers: {
            "Content-Type": "image/png",
            "X-Pfad-Caption": "1-Click Hack-mas Demo Proof"
          },
          body: await blob.arrayBuffer()
        });
        showToast(res.boxUploaded ? "☁️ Demo proof synced straight to Box!" : (res.boxWarning || "Saved on Sprite."));
      } catch (err) {
        showToast("Proof upload failed: " + err.message);
      }
    };

    window.viewArtifact = async function(name) {
      try {
        const res = await fetch("/artifacts/" + encodeURIComponent(name));
        const text = await res.text();
        document.getElementById("artifact-modal-title").textContent = name;
        document.getElementById("artifact-raw-link").href = "/artifacts/" + encodeURIComponent(name);
        document.getElementById("artifact-modal-body").textContent = text;
        openModal("modal-artifact");
      } catch (err) {
        showToast("Could not load artifact: " + err.message);
      }
    };

    document.getElementById("toggle-all-quests-btn").addEventListener("click", () => {
      showAllQuests = !showAllQuests;
      renderQuests();
    });

    document.getElementById("open-plan-goal-btn").addEventListener("click", () => openModal("modal-plan"));
    document.getElementById("open-add-quest-btn").addEventListener("click", () => openModal("modal-quest"));
    document.getElementById("refresh-health-btn").addEventListener("click", () => { loadHealth(); showToast("Re-probed Sprites Connectors"); });

    document.getElementById("submit-plan-btn").addEventListener("click", async () => {
      const title = document.getElementById("plan-title").value.trim();
      const desc = document.getElementById("plan-desc").value.trim();
      const ctx = document.getElementById("plan-ctx").value.trim();
      if (!title) return showToast("Please enter a goal title.");
      const btn = document.getElementById("submit-plan-btn");
      btn.disabled = true;
      btn.textContent = "Planning…";
      try {
        await api("/goal/plan", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ goalTitle: title, goalDescription: desc, additionalContext: ctx })
        });
        closeModal("modal-plan");
        document.getElementById("plan-title").value = "";
        document.getElementById("plan-desc").value = "";
        document.getElementById("plan-ctx").value = "";
        showToast("✨ Goal roadmap generated & saved to SQLite!");
      } catch (err) {
        showToast("Plan failed: " + err.message);
      } finally {
        btn.disabled = false;
        btn.textContent = "Generate Plan";
      }
    });

    document.getElementById("submit-quest-btn").addEventListener("click", async () => {
      const title = document.getElementById("quest-title-input").value.trim();
      const desc = document.getElementById("quest-desc-input").value.trim();
      const difficulty = document.getElementById("quest-diff-input").value;
      if (!title) return showToast("Please enter a quest title.");
      try {
        await api("/quests", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ title, description: desc, difficulty })
        });
        closeModal("modal-quest");
        document.getElementById("quest-title-input").value = "";
        document.getElementById("quest-desc-input").value = "";
        showToast("Quest added!");
      } catch (err) {
        showToast("Error: " + err.message);
      }
    });

    async function sendCheckin(message) {
      const text = (message || "").trim();
      if (!text) return;
      document.getElementById("checkin-input").value = "";
      try {
        await api("/checkin", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ message: text })
        });
      } catch (err) {
        showToast("Check-in error: " + err.message);
      }
    }

    document.getElementById("send-checkin-btn").addEventListener("click", () => {
      sendCheckin(document.getElementById("checkin-input").value);
    });

    document.getElementById("checkin-input").addEventListener("keydown", (e) => {
      if (e.key === "Enter" && !e.shiftKey) {
        e.preventDefault();
        sendCheckin(e.target.value);
      }
    });

    document.querySelectorAll(".chip").forEach((chip) => {
      chip.addEventListener("click", () => sendCheckin(chip.dataset.prompt));
    });

    document.getElementById("abort-btn").addEventListener("click", async () => {
      await api("/abort", { method: "POST" });
      showToast("Generation stopped.");
    });

    // Deepgram Voice Check-in via Browser MediaRecorder
    const micBtn = document.getElementById("mic-btn");
    const voiceStatus = document.getElementById("voice-status");
    micBtn.addEventListener("click", async () => {
      if (BOOT.readOnly) return showToast("Demo is in read-only mode.");
      if (!isRecording) {
        try {
          const stream = await navigator.mediaDevices.getUserMedia({ audio: true });
          const mime = MediaRecorder.isTypeSupported("audio/webm;codecs=opus")
            ? "audio/webm;codecs=opus"
            : MediaRecorder.isTypeSupported("audio/webm")
              ? "audio/webm"
              : "audio/mp4";
          audioChunks = [];
          mediaRecorder = new MediaRecorder(stream, { mimeType: mime });
          mediaRecorder.ondataavailable = (e) => { if (e.data.size > 0) audioChunks.push(e.data); };
          mediaRecorder.onstop = async () => {
            stream.getTracks().forEach((t) => t.stop());
            const blob = new Blob(audioChunks, { type: mime.split(";")[0] });
            voiceStatus.textContent = "Transcribing with Deepgram Nova-3 Sprites Connector…";
            try {
              const res = await api("/transcribe", {
                method: "POST",
                headers: { "Content-Type": blob.type || "audio/webm" },
                body: await blob.arrayBuffer()
              });
              if (res.text) {
                document.getElementById("checkin-input").value = res.text;
                voiceStatus.textContent = "Deepgram transcript ready (" + Math.round((res.confidence || 0) * 100) + "% confidence) — press Send or edit.";
                showToast("🎙️ Transcribed via Deepgram Nova-3!");
              } else {
                voiceStatus.textContent = "No speech detected — try speaking closer to your mic.";
              }
            } catch (err) {
              voiceStatus.textContent = "Deepgram error: " + err.message;
              showToast("Transcription failed: " + err.message);
            }
          };
          mediaRecorder.start();
          isRecording = true;
          micBtn.classList.add("mic-recording");
          micBtn.textContent = "⏹ Stop & Transcribe";
          voiceStatus.textContent = "Recording… click Stop & Transcribe when finished.";
        } catch (err) {
          showToast("Microphone unavailable: " + err.message);
        }
      } else {
        isRecording = false;
        micBtn.classList.remove("mic-recording");
        micBtn.textContent = "🎙️ Voice (Deepgram)";
        mediaRecorder?.stop();
      }
    });

    document.getElementById("save-provider-btn").addEventListener("click", async () => {
      const provider = document.getElementById("provider-select").value;
      try {
        await api("/settings/provider", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ provider })
        });
        showToast("Switched provider to " + provider);
        loadHealth();
      } catch (err) {
        showToast("Provider switch failed: " + err.message);
      }
    });

    document.getElementById("save-instructions-btn").addEventListener("click", async () => {
      const customInstructions = document.getElementById("instructions-input").value;
      try {
        await api("/settings/instructions", {
          method: "PUT",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ customInstructions })
        });
        showToast("Custom instructions saved to SQLite!");
      } catch (err) {
        showToast("Save failed: " + err.message);
      }
    });

    document.getElementById("copy-share-btn").addEventListener("click", async () => {
      const g = snapshot?.state?.goal;
      const m = snapshot?.state?.momentum || {};
      const txt = g
        ? ("Pfad Progress — " + g.title + " | Level " + g.level + " (" + g.levelTitle + ") | " + (m.activeDays || 0) + " active days, " + (m.completedSteps || 0) + " quests done. Powered by Pi Durable on a Fly.io Sprite.")
        : "Tracking my goals with Pfad on a Fly.io Sprite!";
      await navigator.clipboard.writeText(txt);
      showToast("Shareable summary copied to clipboard!");
    });

    if (BOOT.readOnly) {
      ["open-plan-goal-btn", "open-add-quest-btn", "send-checkin-btn", "save-provider-btn", "save-instructions-btn"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.disabled = true;
      });
    }

    // Boot
    loadHealth();
    connectSSE();
  </script>
</body>
</html>`;
}
