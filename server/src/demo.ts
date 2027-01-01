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
  <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover" />
  <title>Pfad /pfaːt/ — Personal Goal-Coaching Agent on Fly.io Sprites</title>
  <style>
    :root {
      --gold: rgb(171, 133, 59);
      --gold-deep: rgb(146, 108, 39);
      --gold-light: rgb(212, 179, 107);
      --gold-grad: linear-gradient(90deg, rgb(163, 122, 51), rgb(209, 173, 99));
      --gold-grad-diag: linear-gradient(135deg, rgb(163, 122, 51), rgb(212, 179, 107));
      --ink: rgb(28, 28, 26);
      --ink-soft: rgba(28, 28, 26, 0.84);
      --stone: rgb(110, 105, 97);
      --stone-soft: rgba(110, 105, 97, 0.72);
      --hairline: rgba(171, 135, 66, 0.20);
      --hairline-strong: rgba(171, 133, 59, 0.42);
      --card-fill: rgba(255, 255, 255, 0.78);
      --card-fill-strong: rgba(255, 255, 255, 0.88);
      --glass-dock: rgba(255, 255, 255, 0.74);
      --emerald: rgb(43, 128, 86);
      --rose: rgb(185, 56, 62);
      --radius-xl: 22px;
      --radius-lg: 18px;
      --radius-md: 13px;
      --shadow-card: 0 5px 22px rgba(28, 24, 16, 0.05), inset 0 1px 0 rgba(255, 255, 255, 0.85);
      --shadow-dock: 0 14px 36px rgba(28, 24, 16, 0.12), inset 0 1px 0 rgba(255, 255, 255, 0.92);
      --serif: "New York", "Iowan Old Style", "Palatino Linotype", "Georgia", serif;
      --sans: -apple-system, BlinkMacSystemFont, "SF Pro Text", "SF Pro Display", "Inter", system-ui, sans-serif;
    }

    * { box-sizing: border-box; }

    html, body {
      margin: 0;
      padding: 0;
      min-height: 100%;
      background-color: #f8f6f2;
      color: var(--ink);
      font-family: var(--sans);
      -webkit-font-smoothing: antialiased;
      color-scheme: light;
    }

    /* Full-bleed Calacatta Gold marble background (shared with Pfad iOS) */
    .marble-bg {
      position: fixed;
      inset: 0;
      z-index: -2;
      background-color: #f8f6f2;
      background-image:
        radial-gradient(900px 600px at 14% 6%, rgba(255, 253, 249, 0.55), transparent 65%),
        radial-gradient(760px 560px at 88% 92%, rgba(212, 179, 107, 0.14), transparent 65%),
        url("/assets/marble.jpg");
      background-size: cover;
      background-position: center;
      background-repeat: no-repeat;
    }

    .marble-veil {
      position: fixed;
      inset: 0;
      z-index: -1;
      background: linear-gradient(180deg, rgba(255, 254, 251, 0.18) 0%, rgba(255, 253, 248, 0.08) 50%, rgba(250, 246, 238, 0.32) 100%);
      pointer-events: none;
    }

    .shell {
      max-width: 780px;
      margin: 0 auto;
      padding: 16px 20px 132px;
    }

    @media (min-width: 720px) {
      .shell { padding: 22px 28px 138px; }
    }

    /* Top Minimal Editorial Nav Bar (matches TodayView toolbar) */
    .topbar {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      padding: 6px 2px 18px;
    }

    .wordmark {
      display: inline-flex;
      align-items: baseline;
      gap: 7px;
      font-family: var(--serif);
      font-size: 20px;
      font-weight: 600;
      letter-spacing: -0.015em;
      color: var(--ink);
    }

    .wordmark .ipa {
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      font-size: 11.5px;
      font-weight: 500;
      color: var(--stone-soft);
    }

    .top-actions {
      display: flex;
      align-items: center;
      gap: 8px;
    }

    /* PfadCardStyle equivalent */
    .pfad-card {
      background: var(--card-fill);
      border: 0.75px solid var(--hairline);
      border-radius: var(--radius-xl);
      backdrop-filter: blur(22px) saturate(165%);
      -webkit-backdrop-filter: blur(22px) saturate(165%);
      box-shadow: var(--shadow-card);
      padding: 18px 20px;
      margin-bottom: 16px;
    }

    .pfad-card.highlighted {
      border: 1px solid var(--hairline-strong);
      background: rgba(255, 255, 255, 0.84);
    }

    /* Editorial Eyebrow & Serif Headings */
    .eyebrow {
      font-size: 11px;
      font-weight: 600;
      letter-spacing: 0.145em;
      text-transform: uppercase;
      color: var(--gold);
      margin: 0 0 8px;
      display: inline-flex;
      align-items: center;
      gap: 6px;
    }

    .hero-title {
      font-family: var(--serif);
      font-size: clamp(29px, 5vw, 38px);
      font-weight: 600;
      line-height: 1.15;
      letter-spacing: -0.02em;
      color: var(--ink);
      margin: 0 0 8px;
    }

    .section-title {
      font-family: var(--serif);
      font-size: 20px;
      font-weight: 600;
      letter-spacing: -0.015em;
      color: var(--ink);
      margin: 0;
    }

    .card-head {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 10px;
      margin-bottom: 12px;
    }

    .stone { color: var(--stone); }
    .soft { color: var(--stone-soft); }
    .small { font-size: 12.5px; }
    .mono { font-variant-numeric: tabular-nums; }

    /* Pills & Badges */
    .pill {
      display: inline-flex;
      align-items: center;
      gap: 6px;
      padding: 5px 11px;
      border-radius: 999px;
      font-size: 11.5px;
      font-weight: 600;
      background: rgba(255, 255, 255, 0.72);
      border: 0.75px solid var(--hairline);
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      color: var(--ink-soft);
      white-space: nowrap;
    }

    .dot {
      width: 7px;
      height: 7px;
      border-radius: 50%;
      background: var(--stone-soft);
      flex-shrink: 0;
    }
    .dot.ok { background: var(--emerald); box-shadow: 0 0 8px rgba(43, 128, 86, 0.45); }
    .dot.warn { background: var(--gold); box-shadow: 0 0 8px rgba(171, 133, 59, 0.45); }
    .dot.err { background: var(--rose); }

    .badge {
      display: inline-flex;
      align-items: center;
      gap: 4px;
      padding: 3px 9px;
      border-radius: 999px;
      font-size: 10.5px;
      font-weight: 600;
      letter-spacing: 0.05em;
      text-transform: uppercase;
      border: 0.75px solid var(--hairline);
      background: rgba(255, 255, 255, 0.65);
      color: var(--stone);
    }

    .badge.gentle { color: rgb(42, 114, 79); border-color: rgba(42, 114, 79, 0.28); background: rgba(42, 114, 79, 0.08); }
    .badge.steady { color: var(--gold-deep); border-color: rgba(171, 133, 59, 0.34); background: rgba(171, 133, 59, 0.10); }
    .badge.stretch { color: rgb(115, 76, 36); border-color: rgba(146, 108, 39, 0.42); background: rgba(212, 179, 107, 0.22); }
    .badge.completed { color: rgb(35, 112, 74); border-color: rgba(43, 128, 86, 0.32); background: rgba(43, 128, 86, 0.10); }
    .badge.partial { color: var(--gold-deep); border-color: rgba(171, 133, 59, 0.4); background: rgba(212, 179, 107, 0.20); }
    .badge.box { color: rgb(28, 94, 168); border-color: rgba(28, 94, 168, 0.3); background: rgba(28, 94, 168, 0.09); }

    /* Buttons */
    .btn {
      appearance: none;
      border: 0.75px solid var(--hairline);
      background: rgba(255, 255, 255, 0.76);
      color: var(--ink);
      padding: 8px 14px;
      border-radius: 999px;
      font-family: inherit;
      font-size: 13px;
      font-weight: 600;
      cursor: pointer;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      gap: 6px;
      backdrop-filter: blur(14px);
      -webkit-backdrop-filter: blur(14px);
      box-shadow: 0 2px 10px rgba(28, 24, 16, 0.04);
      transition: all 150ms ease;
      text-decoration: none;
    }

    .btn:hover:not(:disabled) {
      background: rgba(255, 255, 255, 0.94);
      border-color: var(--hairline-strong);
      transform: translateY(-1px);
    }

    .btn:disabled { opacity: 0.45; cursor: not-allowed; }

    .btn-gold {
      background: var(--gold-grad);
      color: #fffdf9;
      border-color: rgba(146, 108, 39, 0.45);
      box-shadow: 0 6px 18px rgba(163, 122, 51, 0.25);
    }

    .btn-gold:hover:not(:disabled) {
      filter: brightness(1.05);
      background: var(--gold-grad);
      border-color: rgba(146, 108, 39, 0.6);
    }

    .btn-subtle {
      background: rgba(28, 28, 26, 0.045);
      border-color: transparent;
      box-shadow: none;
      color: var(--ink-soft);
    }
    .btn-subtle:hover:not(:disabled) {
      background: rgba(28, 28, 26, 0.085);
      border-color: transparent;
      transform: none;
    }

    .btn-sm { padding: 6px 11px; font-size: 12px; }
    .btn-rose { color: var(--rose); border-color: rgba(185, 56, 62, 0.28); background: rgba(185, 56, 62, 0.07); }

    /* Refined Gold XP / Progress Track */
    .xp-track {
      height: 5px;
      border-radius: 999px;
      background: rgba(28, 28, 26, 0.08);
      overflow: hidden;
      margin: 7px 0 4px;
    }

    .xp-fill {
      height: 100%;
      border-radius: 999px;
      background: var(--gold-grad);
      transition: width 420ms cubic-bezier(0.22, 1, 0.36, 1);
    }

    /* Editorial Goal Header (borderless on marble, just like TodayView.swift) */
    .editorial-header {
      padding: 4px 2px 18px;
    }

    .editorial-desc {
      margin: 0 0 14px;
      font-size: 14.5px;
      line-height: 1.5;
      color: var(--stone);
      max-width: 64ch;
    }

    .xp-meta {
      display: flex;
      justify-content: space-between;
      align-items: baseline;
      font-size: 12.5px;
    }

    .connector-ribbon {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      justify-content: space-between;
      gap: 8px;
      padding: 10px 14px;
      margin-bottom: 18px;
      border-radius: 16px;
      background: rgba(255, 255, 255, 0.66);
      border: 0.75px solid var(--hairline);
      backdrop-filter: blur(18px);
      -webkit-backdrop-filter: blur(18px);
      font-size: 12px;
      color: var(--stone);
    }

    .connector-pills {
      display: flex;
      flex-wrap: wrap;
      gap: 6px;
      align-items: center;
    }

    /* Quests */
    .quest-stack {
      display: flex;
      flex-direction: column;
      gap: 12px;
    }

    .quest-row {
      display: flex;
      align-items: flex-start;
      gap: 13px;
    }

    .check-orb {
      width: 26px;
      height: 26px;
      border-radius: 50%;
      border: 1.5px solid rgba(171, 133, 59, 0.55);
      background: rgba(255, 255, 255, 0.8);
      color: transparent;
      display: grid;
      place-items: center;
      flex-shrink: 0;
      margin-top: 2px;
      cursor: pointer;
      transition: all 160ms ease;
      font-size: 13px;
      font-weight: 700;
      padding: 0;
    }

    .check-orb:hover:not(:disabled) {
      border-color: var(--gold);
      background: rgba(212, 179, 107, 0.16);
    }

    .check-orb.done {
      background: var(--gold-grad);
      border-color: transparent;
      color: #fffdf9;
      box-shadow: 0 4px 12px rgba(163, 122, 51, 0.3);
    }

    .check-orb.partial {
      background: rgba(212, 179, 107, 0.24);
      border-color: var(--gold);
      color: var(--gold-deep);
    }

    .quest-title {
      margin: 0;
      font-size: 15.5px;
      font-weight: 600;
      color: var(--ink);
      line-height: 1.35;
    }

    .quest-desc {
      margin: 5px 0 0;
      font-size: 13.5px;
      line-height: 1.5;
      color: var(--stone);
    }

    .quest-actions {
      display: flex;
      flex-wrap: wrap;
      gap: 7px;
      margin-top: 12px;
    }

    .shot-preview {
      margin-top: 12px;
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: 12px;
      padding: 10px 12px;
      border-radius: 14px;
      background: rgba(248, 244, 236, 0.78);
      border: 0.75px solid var(--hairline);
    }

    .shot-preview img {
      width: 82px;
      height: 54px;
      object-fit: cover;
      border-radius: 9px;
      border: 0.75px solid var(--hairline-strong);
    }

    /* Stats Row */
    .stat-row {
      display: grid;
      grid-template-columns: repeat(4, minmax(0, 1fr));
      gap: 10px;
      margin-bottom: 16px;
    }

    @media (max-width: 580px) {
      .stat-row { grid-template-columns: repeat(2, minmax(0, 1fr)); }
    }

    .stat-box {
      padding: 14px 15px;
      border-radius: 18px;
      background: var(--card-fill);
      border: 0.75px solid var(--hairline);
      backdrop-filter: blur(18px);
      -webkit-backdrop-filter: blur(18px);
      box-shadow: var(--shadow-card);
    }

    .stat-val {
      font-family: var(--serif);
      font-size: 24px;
      font-weight: 600;
      color: var(--ink);
      font-variant-numeric: tabular-nums;
      line-height: 1.1;
    }

    .stat-lbl {
      font-size: 11px;
      font-weight: 600;
      letter-spacing: 0.08em;
      text-transform: uppercase;
      color: var(--stone);
      margin-top: 4px;
    }

    /* Panels */
    .panel { display: none; }
    .panel.active { display: block; animation: fadeIn 180ms ease; }
    @keyframes fadeIn { from { opacity: 0; transform: translateY(4px); } to { opacity: 1; transform: translateY(0); } }

    /* Chat (Coach Tab) */
    .chat-box {
      display: flex;
      flex-direction: column;
      gap: 11px;
      max-height: 440px;
      overflow-y: auto;
      padding: 4px 2px 12px;
    }

    .msg {
      max-width: 86%;
      padding: 12px 15px;
      border-radius: 18px;
      font-size: 14px;
      line-height: 1.55;
      white-space: pre-wrap;
      word-break: break-word;
    }

    .msg.user {
      align-self: flex-end;
      background: var(--gold-grad-diag);
      color: #fffdf9;
      box-shadow: 0 6px 18px rgba(163, 122, 51, 0.22);
      border-bottom-right-radius: 6px;
    }

    .msg.assistant {
      align-self: flex-start;
      background: rgba(255, 255, 255, 0.86);
      color: var(--ink);
      border: 0.75px solid var(--hairline);
      box-shadow: 0 3px 14px rgba(28, 24, 16, 0.04);
      border-bottom-left-radius: 6px;
    }

    .msg.streaming {
      border-color: var(--hairline-strong);
      box-shadow: 0 4px 20px rgba(171, 133, 59, 0.14);
    }

    .msg-meta {
      display: flex;
      flex-wrap: wrap;
      gap: 5px;
      margin-top: 7px;
    }

    .prompt-chips {
      display: flex;
      flex-wrap: wrap;
      gap: 7px;
      margin: 10px 0 12px;
    }

    .chip {
      appearance: none;
      border: 0.75px solid var(--hairline);
      background: rgba(255, 255, 255, 0.7);
      color: var(--stone);
      padding: 6px 11px;
      border-radius: 999px;
      font-family: inherit;
      font-size: 12px;
      font-weight: 500;
      cursor: pointer;
      transition: all 140ms ease;
    }

    .chip:hover {
      background: rgba(255, 255, 255, 0.96);
      border-color: var(--hairline-strong);
      color: var(--ink);
    }

    .composer {
      display: flex;
      gap: 9px;
      align-items: flex-end;
    }

    textarea, input[type="text"], select {
      width: 100%;
      background: rgba(255, 255, 255, 0.84);
      border: 0.75px solid var(--hairline);
      border-radius: 14px;
      color: var(--ink);
      padding: 10px 13px;
      font-family: inherit;
      font-size: 14px;
      outline: none;
      transition: border-color 140ms ease, box-shadow 140ms ease;
    }

    textarea:focus, input[type="text"]:focus, select:focus {
      border-color: var(--gold);
      box-shadow: 0 0 0 3px rgba(171, 133, 59, 0.14);
    }

    /* Shareable Card Studio (Calacatta Gold / Obsidian Noir / Champagne Glass) */
    .share-card {
      padding: 24px;
      border-radius: 22px;
      transition: all 220ms ease;
      position: relative;
      overflow: hidden;
    }

    .share-card.theme-calacatta {
      background-color: #faf7f1;
      background-image:
        linear-gradient(155deg, rgba(255, 255, 255, 0.84), rgba(248, 243, 232, 0.74)),
        url("/assets/marble.jpg");
      background-size: cover;
      border: 1px solid rgba(171, 133, 59, 0.36);
      color: var(--ink);
    }

    .share-card.theme-obsidian {
      background:
        radial-gradient(320px 200px at 90% 10%, rgba(212, 179, 107, 0.22), transparent 65%),
        linear-gradient(155deg, #161513, #0e0d0c);
      border: 1px solid rgba(212, 179, 107, 0.35);
      color: #f9f6ef;
    }

    .share-card.theme-champagne {
      background:
        radial-gradient(360px 220px at 85% 15%, rgba(255, 252, 244, 0.65), transparent 65%),
        linear-gradient(150deg, #f3e6d0, #e3cea8);
      border: 1px solid rgba(146, 108, 39, 0.32);
      color: #211d16;
    }

    .share-card.theme-obsidian .stone,
    .share-card.theme-obsidian .soft { color: rgba(240, 232, 216, 0.7); }
    .share-card.theme-obsidian .share-stat { background: rgba(255, 255, 255, 0.06); border-color: rgba(212, 179, 107, 0.22); }

    .share-stat {
      padding: 12px;
      border-radius: 14px;
      background: rgba(255, 255, 255, 0.62);
      border: 0.75px solid rgba(171, 133, 59, 0.22);
    }

    .swatch-row {
      display: flex;
      gap: 7px;
      flex-wrap: wrap;
    }

    .swatch-btn {
      appearance: none;
      border: 1px solid var(--hairline);
      background: rgba(255, 255, 255, 0.75);
      color: var(--ink-soft);
      padding: 5px 11px;
      border-radius: 999px;
      font-size: 11.5px;
      font-weight: 600;
      cursor: pointer;
    }
    .swatch-btn.active {
      border-color: var(--gold);
      background: rgba(212, 179, 107, 0.22);
      color: var(--ink);
    }

    /* Milestones & Artifacts */
    .item-tile {
      padding: 14px 16px;
      border-radius: 16px;
      background: rgba(255, 255, 255, 0.64);
      border: 0.75px solid var(--hairline);
      margin-bottom: 10px;
    }

    .artifact-row {
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      padding: 12px 14px;
      border-radius: 15px;
      background: rgba(255, 255, 255, 0.64);
      border: 0.75px solid var(--hairline);
      margin-bottom: 8px;
    }

    /* Floating iOS 26 Liquid Glass Bottom Dock (PfadBottomBar) */
    .dock-wrap {
      position: fixed;
      left: 0;
      right: 0;
      bottom: max(12px, env(safe-area-inset-bottom));
      z-index: 40;
      display: flex;
      flex-direction: column;
      align-items: center;
      gap: 9px;
      padding: 0 16px;
      pointer-events: none;
    }

    .dock-row {
      width: 100%;
      max-width: 680px;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 12px;
      pointer-events: auto;
    }

    .nav-capsule {
      display: inline-flex;
      align-items: center;
      gap: 3px;
      padding: 5px;
      border-radius: 999px;
      background: var(--glass-dock);
      border: 0.75px solid rgba(255, 255, 255, 0.85);
      box-shadow: var(--shadow-dock);
      backdrop-filter: blur(26px) saturate(185%);
      -webkit-backdrop-filter: blur(26px) saturate(185%);
    }

    .nav-tab {
      appearance: none;
      border: none;
      background: transparent;
      color: var(--stone);
      min-width: 66px;
      height: 46px;
      padding: 0 13px;
      border-radius: 999px;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      gap: 2px;
      cursor: pointer;
      font-family: inherit;
      transition: all 160ms ease;
    }

    .nav-tab svg { width: 17px; height: 17px; stroke-width: 1.85; }
    .nav-tab span { font-size: 10px; font-weight: 600; letter-spacing: 0.01em; }

    .nav-tab:hover { color: var(--ink); }

    .nav-tab.active {
      color: var(--ink);
      background: rgba(28, 28, 26, 0.08);
    }

    .ptt-orb {
      appearance: none;
      border: 0.75px solid rgba(255, 255, 255, 0.9);
      height: 56px;
      min-width: 56px;
      padding: 0 18px;
      border-radius: 999px;
      background: var(--glass-dock);
      color: var(--ink);
      box-shadow: var(--shadow-dock);
      backdrop-filter: blur(26px) saturate(185%);
      -webkit-backdrop-filter: blur(26px) saturate(185%);
      display: inline-flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      cursor: pointer;
      font-family: inherit;
      font-size: 13px;
      font-weight: 600;
      transition: all 180ms ease;
    }

    .ptt-orb:hover:not(:disabled) {
      border-color: var(--hairline-strong);
      background: rgba(255, 255, 255, 0.88);
      transform: translateY(-1px);
    }

    .ptt-orb svg { width: 18px; height: 18px; color: var(--gold-deep); }

    .ptt-orb.recording {
      background: linear-gradient(135deg, #c9444a, #a62c32);
      color: #fff;
      border-color: rgba(255, 255, 255, 0.45);
      animation: recPulse 1.15s infinite;
    }
    .ptt-orb.recording svg { color: #fff; }

    @keyframes recPulse {
      0%, 100% { box-shadow: 0 0 0 0 rgba(201, 68, 74, 0.42), var(--shadow-dock); }
      50% { box-shadow: 0 0 0 10px rgba(201, 68, 74, 0), var(--shadow-dock); }
    }

    /* Floating Glass Toast above Dock (matches xpToast in PushToTalkDock.swift) */
    .toast {
      pointer-events: auto;
      max-width: 520px;
      padding: 9px 16px;
      border-radius: 999px;
      background: rgba(255, 255, 255, 0.88);
      border: 0.75px solid var(--hairline-strong);
      backdrop-filter: blur(22px);
      -webkit-backdrop-filter: blur(22px);
      color: var(--ink);
      font-size: 13px;
      font-weight: 600;
      box-shadow: 0 10px 28px rgba(28, 24, 16, 0.12);
      transform: translateY(10px);
      opacity: 0;
      transition: all 180ms ease;
    }
    .toast.show { transform: translateY(0); opacity: 1; }

    /* Modal */
    .modal-backdrop {
      position: fixed;
      inset: 0;
      background: rgba(28, 25, 20, 0.36);
      backdrop-filter: blur(10px);
      -webkit-backdrop-filter: blur(10px);
      display: none;
      align-items: center;
      justify-content: center;
      padding: 20px;
      z-index: 60;
    }
    .modal-backdrop.open { display: flex; }

    .modal {
      width: 100%;
      max-width: 560px;
      max-height: 85vh;
      overflow-y: auto;
      padding: 22px 24px;
      background: rgba(253, 251, 247, 0.96);
      border: 1px solid var(--hairline-strong);
      border-radius: 24px;
      box-shadow: 0 28px 70px rgba(28, 24, 16, 0.22);
    }

    .field { margin-bottom: 14px; }
    .field label {
      display: block;
      font-size: 11.5px;
      font-weight: 600;
      letter-spacing: 0.08em;
      text-transform: uppercase;
      color: var(--stone);
      margin-bottom: 6px;
    }

    .code-pre {
      background: rgba(28, 28, 26, 0.045);
      border: 0.75px solid var(--hairline);
      border-radius: 14px;
      padding: 14px;
      overflow-x: auto;
      font-size: 13px;
      line-height: 1.55;
      white-space: pre-wrap;
      font-family: ui-monospace, SFMono-Regular, Menlo, monospace;
      color: var(--ink);
    }

    footer {
      margin-top: 24px;
      text-align: center;
      font-size: 12px;
      color: var(--stone-soft);
    }
    footer a { color: var(--gold-deep); text-decoration: none; font-weight: 500; }
    footer a:hover { text-decoration: underline; }

    @media (max-width: 540px) {
      .nav-tab { min-width: 56px; padding: 0 9px; }
      .ptt-label { display: none; }
      .ptt-orb { padding: 0; width: 56px; }
    }
  </style>
</head>
<body>
  <div class="marble-bg" aria-hidden="true"></div>
  <div class="marble-veil" aria-hidden="true"></div>

  <div class="shell">
    <!-- Minimal Editorial Toolbar -->
    <header class="topbar">
      <button class="btn btn-sm" id="open-plan-goal-btn">+ New Goal</button>
      <div class="wordmark">Pfad <span class="ipa">/pfaːt/</span></div>
      <div class="top-actions">
        <span class="pill" id="conn-pill"><span class="dot warn" id="conn-dot"></span><span id="conn-text">Connecting</span></span>
      </div>
    </header>

    <!-- Subtle Live Sprites Connectors Ribbon -->
    <div class="connector-ribbon">
      <span><strong>Fly.io Sprite</strong> · Zero API keys on VM</span>
      <div class="connector-pills" id="connector-pills">
        <span class="pill"><span class="dot"></span>Probing…</span>
      </div>
    </div>

    <!-- NEXT (TODAY) TAB -->
    <section class="panel active" id="panel-today">
      <div class="editorial-header" id="goal-hero"></div>

      <div id="coach-note-slot"></div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">ACTIVE STEPS</div>
            <h2 class="section-title">Today's Quests</h2>
          </div>
          <div style="display:flex; gap:7px; flex-wrap:wrap;">
            <button class="btn btn-sm btn-subtle" id="toggle-all-quests-btn">All Quests</button>
            <button class="btn btn-sm" id="open-add-quest-btn">+ Quest</button>
          </div>
        </div>
        <div class="small stone" id="quest-subtitle" style="margin:-4px 0 14px;">Focused on 1–3 steps so momentum never breaks.</div>
        <div class="quest-stack" id="quest-list"></div>
      </div>

      <div id="horizon-slot"></div>
    </section>

    <!-- PATH (PROGRESS & ARTIFACTS) TAB -->
    <section class="panel" id="panel-progress">
      <div class="editorial-header" style="padding-bottom:10px;">
        <div class="eyebrow">YOUR PATH</div>
        <h2 class="hero-title" style="font-size:clamp(26px, 4.4vw, 34px);">Momentum &amp; Milestones</h2>
      </div>

      <div class="stat-row" id="progress-stats"></div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">ROADMAP</div>
            <h3 class="section-title">Milestones</h3>
          </div>
          <span class="small stone mono" id="ms-count"></span>
        </div>
        <div id="milestones-list"></div>
      </div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">SHAREABLE STUDIO</div>
            <h3 class="section-title">Progress Card</h3>
          </div>
          <div style="display:flex; gap:8px; align-items:center; flex-wrap:wrap;">
            <div class="swatch-row" id="card-theme-swatches">
              <button class="swatch-btn active" data-card-theme="calacatta">Calacatta</button>
              <button class="swatch-btn" data-card-theme="obsidian">Obsidian</button>
              <button class="swatch-btn" data-card-theme="champagne">Champagne</button>
            </div>
            <button class="btn btn-sm btn-gold" id="copy-share-btn">Copy</button>
          </div>
        </div>
        <div class="share-card theme-calacatta" id="share-card"></div>
      </div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">SPRITE DISK</div>
            <h3 class="section-title">Practice Artifacts</h3>
          </div>
        </div>
        <div class="small stone" style="margin:-4px 0 12px;">Real guides &amp; drills created by the Pi Durable agent on the Sprite filesystem.</div>
        <div id="artifacts-list"></div>
      </div>
    </section>

    <!-- COACH (CHECK-IN & VOICE) TAB -->
    <section class="panel" id="panel-checkin">
      <div class="editorial-header" style="padding-bottom:10px;">
        <div class="eyebrow">COACH CHECK-IN</div>
        <h2 class="hero-title" style="font-size:clamp(26px, 4.4vw, 34px);">Adapt Your Path</h2>
        <p class="editorial-desc" style="margin-bottom:0;">Share how today went by text or Deepgram voice — Pfad logs partial progress, adjusts difficulty, and writes practice guides straight to the Sprite.</p>
      </div>

      <div class="pfad-card">
        <div class="card-head">
          <span class="small stone" id="chat-model-label">Pi Durable Runtime</span>
          <button class="btn btn-sm btn-rose" id="abort-btn" style="display:none;">Stop</button>
        </div>

        <div class="chat-box" id="chat-box"></div>

        <div class="prompt-chips">
          <button class="chip" data-prompt="Today was rough and I only have 10 minutes of energy. Log partial progress and reshape my next quest to be gentle.">Rough day — adapt difficulty</button>
          <button class="chip" data-prompt="Write a concise 10-minute guided practice artifact on disk for my current quest and link it to the step.">Write practice artifact</button>
          <button class="chip" data-prompt="I completed today's step and feel energized! Review my progress and suggest a steady next step.">Log win &amp; momentum</button>
        </div>

        <div class="composer">
          <textarea id="checkin-input" rows="2" placeholder="Tell Pfad how today went, or tap Speak below for Deepgram Nova-3…"></textarea>
          <button class="btn btn-gold" id="send-checkin-btn" style="height:44px; padding:0 18px;">Send</button>
        </div>
        <div class="small stone" id="voice-status" style="margin-top:8px;"></div>
      </div>
    </section>

    <!-- SETUP (CONNECTORS & SETTINGS) TAB -->
    <section class="panel" id="panel-connectors">
      <div class="editorial-header" style="padding-bottom:10px;">
        <div class="eyebrow">SPRITE &amp; CONNECTORS</div>
        <h2 class="hero-title" style="font-size:clamp(26px, 4.4vw, 34px);">Zero-Secret Architecture</h2>
      </div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">LIVE GATEWAY</div>
            <h3 class="section-title">Sprites Connectors</h3>
          </div>
          <button class="btn btn-sm" id="refresh-health-btn">Re-probe</button>
        </div>
        <div id="connectors-detail"></div>
      </div>

      <div class="pfad-card">
        <div class="card-head">
          <div>
            <div class="eyebrow" style="margin-bottom:4px;">MODEL ROUTING</div>
            <h3 class="section-title">Provider &amp; Coaching Style</h3>
          </div>
          <span class="pill" id="sprite-pill">Sprite: —</span>
        </div>

        <div class="field">
          <label for="provider-select">Active Model Provider</label>
          <div style="display:flex; gap:8px;">
            <select id="provider-select"></select>
            <button class="btn btn-gold" id="save-provider-btn">Switch</button>
          </div>
          <div class="small stone" id="provider-hint" style="margin-top:6px;"></div>
        </div>

        <div class="field" style="margin-top:16px; margin-bottom:0;">
          <label for="instructions-input">Custom Coaching Instructions (SQLite Durable)</label>
          <textarea id="instructions-input" rows="3" placeholder="e.g., Keep weekday steps under 15 minutes, use concise bullet points…"></textarea>
          <div style="margin-top:10px; display:flex; justify-content:flex-end;">
            <button class="btn btn-sm btn-gold" id="save-instructions-btn">Save Instructions</button>
          </div>
        </div>
      </div>

      <div class="pfad-card highlighted">
        <div class="eyebrow">BUILT FOR FLY.IO HACK-MAS 2026</div>
        <h3 class="section-title" style="margin-bottom:8px;">Why Sprite + Pi Durable + Native Apple Apps</h3>
        <ul class="small stone" style="line-height:1.7; padding-left:18px; margin:0;">
          <li><strong>Multi-day SQLite durability:</strong> Pi Durable persists conversations, quests, XP, milestones, and scheduled check-ins across Sprite sleep/wake cycles.</li>
          <li><strong>Zero secrets on the VM:</strong> LLM inference, <strong>Deepgram Nova-3</strong> voice transcription, and <strong>Box</strong> proof screenshot archiving run through Fly.io Sprites Connectors.</li>
          <li><strong>Unified companion clients:</strong> Native macOS 26 &amp; iOS 26 SwiftUI Liquid Glass apps share this exact Calacatta Gold marble design and real-time SSE stream.</li>
        </ul>
      </div>
    </section>

    <footer>
      <a href="https://fly.io/hackmas/" target="_blank" rel="noopener">Fly.io Hack-mas 2026</a> ·
      <a href="https://github.com/zeekrey/pfad" target="_blank" rel="noopener">GitHub</a> ·
      <a href="/health" target="_blank" rel="noopener">/health</a> ·
      <a href="/state" target="_blank" rel="noopener">/state</a>
    </footer>
  </div>

  <!-- FLOATING LIQUID GLASS BOTTOM DOCK (mirrors PfadBottomBar on iOS) -->
  <div class="dock-wrap">
    <div class="toast" id="toast" role="status" aria-live="polite"></div>
    <div class="dock-row">
      <nav class="nav-capsule" role="tablist" aria-label="Pfad navigation">
        <button class="nav-tab active" data-tab="today" role="tab">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="m9 12 2 2 4-4"/></svg>
          <span>Next</span>
        </button>
        <button class="nav-tab" data-tab="progress" role="tab">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M3 17l6-6 4 4 8-8"/><path d="M17 7h4v4"/></svg>
          <span>Path</span>
        </button>
        <button class="nav-tab" data-tab="checkin" role="tab">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a4 4 0 0 1-4 4H8l-5 3V7a4 4 0 0 1 4-4h10a4 4 0 0 1 4 4z"/></svg>
          <span>Coach</span>
        </button>
        <button class="nav-tab" data-tab="connectors" role="tab">
          <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="6" x2="20" y2="6"/><circle cx="9" cy="6" r="2"/><line x1="4" y1="12" x2="20" y2="12"/><circle cx="15" cy="12" r="2"/><line x1="4" y1="18" x2="20" y2="18"/><circle cx="10" cy="18" r="2"/></svg>
          <span>Setup</span>
        </button>
      </nav>

      <button class="ptt-orb" id="mic-btn" title="Voice check-in via Deepgram Nova-3 Sprites Connector">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 10a7 7 0 0 0 14 0"/><line x1="12" y1="19" x2="12" y2="22"/></svg>
        <span class="ptt-label" id="ptt-label">Speak</span>
      </button>
    </div>
  </div>

  <!-- PLAN GOAL MODAL -->
  <div class="modal-backdrop" id="modal-plan">
    <div class="modal">
      <div class="card-head">
        <div>
          <div class="eyebrow" style="margin-bottom:2px;">GOAL PLANNER</div>
          <h3 class="section-title">Start a New Path</h3>
        </div>
        <button class="btn btn-sm btn-subtle" data-close="modal-plan">Close</button>
      </div>
      <p class="small stone" style="margin-top:0;">Generate tailored milestones and an ordered roadmap of bite-sized quests persisted in Pi Durable SQLite.</p>
      <div class="field">
        <label for="plan-title">Goal Title</label>
        <input type="text" id="plan-title" placeholder="e.g., Run a half marathon, Learn jazz piano chords, Ship an iOS app" />
      </div>
      <div class="field">
        <label for="plan-desc">Description (optional)</label>
        <textarea id="plan-desc" rows="2" placeholder="What does steady progress look like?"></textarea>
      </div>
      <div class="field">
        <label for="plan-ctx">Schedule &amp; Constraints (optional)</label>
        <textarea id="plan-ctx" rows="2" placeholder="e.g., 20 mins on weekdays, beginner level, prioritize recovery"></textarea>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button class="btn btn-subtle" data-close="modal-plan">Cancel</button>
        <button class="btn btn-gold" id="submit-plan-btn">Generate Path</button>
      </div>
    </div>
  </div>

  <!-- ADD QUEST MODAL -->
  <div class="modal-backdrop" id="modal-quest">
    <div class="modal">
      <div class="card-head">
        <div>
          <div class="eyebrow" style="margin-bottom:2px;">NEW STEP</div>
          <h3 class="section-title">Add a Quest</h3>
        </div>
        <button class="btn btn-sm btn-subtle" data-close="modal-quest">Close</button>
      </div>
      <div class="field">
        <label for="quest-title-input">Quest Title</label>
        <input type="text" id="quest-title-input" placeholder="e.g., 15-minute easy conversational pace jog" />
      </div>
      <div class="field">
        <label for="quest-desc-input">Description</label>
        <textarea id="quest-desc-input" rows="2" placeholder="Concrete, low-friction step"></textarea>
      </div>
      <div class="field">
        <label for="quest-diff-input">Difficulty</label>
        <select id="quest-diff-input">
          <option value="gentle">Gentle (low energy · ~10 min)</option>
          <option value="steady" selected>Steady (regular rhythm · ~20 min)</option>
          <option value="stretch">Stretch (focused push · ~30 min)</option>
        </select>
      </div>
      <div style="display:flex; justify-content:flex-end; gap:8px;">
        <button class="btn btn-subtle" data-close="modal-quest">Cancel</button>
        <button class="btn btn-gold" id="submit-quest-btn">Create Quest</button>
      </div>
    </div>
  </div>

  <!-- ARTIFACT VIEWER MODAL -->
  <div class="modal-backdrop" id="modal-artifact">
    <div class="modal" style="max-width:720px;">
      <div class="card-head">
        <div>
          <div class="eyebrow" style="margin-bottom:2px;">SPRITE ARTIFACT</div>
          <h3 class="section-title" id="artifact-modal-title">Artifact</h3>
        </div>
        <div style="display:flex; gap:8px;">
          <a class="btn btn-sm" id="artifact-raw-link" target="_blank" rel="noopener">Open Raw ↗</a>
          <button class="btn btn-sm btn-subtle" data-close="modal-artifact">Close</button>
        </div>
      </div>
      <pre class="code-pre" id="artifact-modal-body"></pre>
    </div>
  </div>

  <input type="file" id="hidden-shot-input" accept="image/*" style="display:none;" />

  <script>
    const BOOT = ${initialConfig};
    let snapshot = null;
    let healthData = null;
    let showAllQuests = false;
    let shareCardTheme = "calacatta";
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

    function switchTab(tabName) {
      document.querySelectorAll(".nav-tab").forEach((b) => {
        b.classList.toggle("active", b.dataset.tab === tabName);
      });
      document.querySelectorAll(".panel").forEach((p) => {
        p.classList.toggle("active", p.id === "panel-" + tabName);
      });
      window.scrollTo({ top: 0, behavior: "smooth" });
    }

    document.querySelectorAll(".nav-tab").forEach((btn) => {
      btn.addEventListener("click", () => switchTab(btn.dataset.tab));
    });

    function openModal(id) { document.getElementById(id).classList.add("open"); }
    function closeModal(id) { document.getElementById(id).classList.remove("open"); }
    document.querySelectorAll("[data-close]").forEach((el) => {
      el.addEventListener("click", () => closeModal(el.dataset.close));
    });
    document.querySelectorAll(".modal-backdrop").forEach((el) => {
      el.addEventListener("click", (e) => { if (e.target === el) el.classList.remove("open"); });
    });

    document.querySelectorAll("[data-card-theme]").forEach((btn) => {
      btn.addEventListener("click", () => {
        shareCardTheme = btn.dataset.cardTheme;
        document.querySelectorAll("[data-card-theme]").forEach((b) => b.classList.toggle("active", b === btn));
        renderProgressAndArtifacts();
      });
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
      const primaryKeys = ["openrouter", "deepgram", "box"];
      pillsEl.innerHTML = entries
        .filter(([k, c]) => primaryKeys.includes(k) || c.status === "connected" || c.status === "restricted")
        .map(([key, c]) => {
          const dotClass = c.status === "connected" ? "ok" : c.status === "restricted" ? "warn" : "";
          return '<span class="pill"><span class="dot ' + dotClass + '"></span>' + esc(labels[key] || key) + '</span>';
        }).join("");

      detailEl.innerHTML = entries.map(([key, c]) => {
        const dotClass = c.status === "connected" ? "ok" : c.status === "restricted" ? "warn" : "";
        return '<div class="item-tile">' +
          '<div style="display:flex; justify-content:space-between; align-items:center; gap:8px;">' +
            '<strong>' + esc(labels[key] || key) + '</strong>' +
            '<span class="pill"><span class="dot ' + dotClass + '"></span>' + esc(c.status) + '</span>' +
          '</div>' +
          '<div class="small stone" style="margin-top:6px; word-break:break-all;">Gateway: <code>' + esc(c.baseUrl || "auto-discovered on Sprite") + '</code></div>' +
          (c.reason ? '<div class="small" style="color:var(--gold-deep); margin-top:4px;">' + esc(c.reason) + '</div>' : '') +
        '</div>';
      }).join("");
    }

    function renderGoalHero() {
      const el = document.getElementById("goal-hero");
      const noteSlot = document.getElementById("coach-note-slot");
      const horizonSlot = document.getElementById("horizon-slot");
      const state = snapshot?.state;

      if (!state) {
        el.innerHTML = '<div class="eyebrow">CONNECTING</div><h1 class="hero-title">Loading your path…</h1>';
        return;
      }

      const goal = state.goal;
      const mom = state.momentum || {};

      if (!goal) {
        el.innerHTML =
          '<div class="eyebrow">YOUR PATH</div>' +
          '<h1 class="hero-title">Begin your next chapter</h1>' +
          '<p class="editorial-desc">Turn any long-term goal into 1–3 calm, adaptive quests per day — powered by Pi Durable on a Fly.io Sprite.</p>' +
          '<button class="btn btn-gold" onclick="openModal(\\'modal-plan\\')">Plan Your Goal</button>';
        noteSlot.innerHTML = "";
        horizonSlot.innerHTML = "";
        return;
      }

      const pct = Math.min(100, Math.round(((goal.xp || 0) / Math.max(1, goal.nextLevelXp || 100)) * 100));
      el.innerHTML =
        '<div class="eyebrow">NEXT UP</div>' +
        '<h1 class="hero-title">' + esc(goal.title) + '</h1>' +
        (goal.description ? '<p class="editorial-desc">' + esc(goal.description) + '</p>' : '') +
        '<div class="xp-meta">' +
          '<strong style="color:var(--ink-soft);">Level ' + esc(goal.level) + ' · ' + esc(goal.levelTitle) + '</strong>' +
          '<span class="stone mono">' + esc(goal.xp) + ' / ' + esc(goal.nextLevelXp) + ' XP</span>' +
        '</div>' +
        '<div class="xp-track"><div class="xp-fill" style="width:' + Math.max(4, pct) + '%"></div></div>';

      noteSlot.innerHTML = mom.coachNote
        ? '<div class="pfad-card highlighted">' +
            '<div class="eyebrow" style="margin-bottom:5px;">COACH NOTE</div>' +
            '<div style="font-size:14px; line-height:1.55; color:var(--ink-soft);">' + esc(mom.coachNote) + '</div>' +
          '</div>'
        : "";

      const activeMs = (state.milestones || []).find((m) => m.status === "active") || (state.milestones || []).find((m) => m.status !== "completed");
      if (activeMs) {
        const msPct = Math.round((activeMs.progress || 0) * 100);
        horizonSlot.innerHTML =
          '<div class="pfad-card">' +
            '<div class="eyebrow" style="margin-bottom:5px;">ON THE HORIZON</div>' +
            '<div style="display:flex; justify-content:space-between; align-items:baseline; gap:10px;">' +
              '<strong style="font-family:var(--serif); font-size:17px;">' + esc(activeMs.title) + '</strong>' +
              '<span class="small stone mono">' + msPct + '%</span>' +
            '</div>' +
            (activeMs.description ? '<div class="small stone" style="margin-top:4px; line-height:1.45;">' + esc(activeMs.description) + '</div>' : '') +
            '<div class="xp-track" style="margin-top:10px;"><div class="xp-fill" style="width:' + Math.max(3, msPct) + '%"></div></div>' +
          '</div>';
      } else {
        horizonSlot.innerHTML = "";
      }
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

      toggleBtn.textContent = showAllQuests ? "Focus Top 3" : ("All (" + quests.length + ")");
      subEl.textContent = showAllQuests
        ? ("Showing all " + quests.length + " steps in your durable roadmap.")
        : ("Showing " + visible.length + " focused steps out of " + quests.length + " total.");

      if (visible.length === 0) {
        listEl.innerHTML = '<div class="small stone">No quests yet. Tap <strong>+ New Goal</strong> or <strong>+ Quest</strong> to create your first step.</div>';
        return;
      }

      listEl.innerHTML = visible.map((q) => {
        const disabledAttr = BOOT.readOnly ? "disabled" : "";
        const isDone = q.status === "completed";
        const isPartial = q.status === "partial";
        const nextStatus = isDone ? "pending" : "completed";
        const orbClass = isDone ? "done" : (isPartial ? "partial" : "");
        const orbIcon = isDone ? "✓" : (isPartial ? "◐" : "");

        const shot = q.screenshot;
        let shotHtml = "";
        if (shot) {
          const isBox = shot.storage === "box" || shot.storage === "box+local";
          shotHtml =
            '<div class="shot-preview">' +
              '<img src="/screenshots/' + encodeURIComponent(shot.filename) + '" alt="Quest proof screenshot" />' +
              '<div style="flex:1; min-width:150px;">' +
                '<div style="display:flex; gap:6px; flex-wrap:wrap; align-items:center;">' +
                  '<span class="badge ' + (isBox ? 'box' : '') + '">' + (isBox ? 'Synced to Box' : 'Saved on Sprite') + '</span>' +
                  (shot.caption ? '<span class="small stone">' + esc(shot.caption) + '</span>' : '') +
                '</div>' +
                (shot.boxWebUrl
                  ? '<div style="margin-top:6px;"><a class="btn btn-sm" href="' + esc(shot.boxWebUrl) + '" target="_blank" rel="noopener">Open in Box ↗</a></div>'
                  : '') +
              '</div>' +
            '</div>';
        }

        return '<div class="item-tile" style="margin-bottom:0; background:rgba(255,255,255,0.72);">' +
          '<div class="quest-row">' +
            '<button class="check-orb ' + orbClass + '" ' + disabledAttr + ' title="' + (isDone ? 'Mark pending' : 'Mark completed') + '" onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'' + nextStatus + '\\')">' + orbIcon + '</button>' +
            '<div style="flex:1; min-width:0;">' +
              '<div style="display:flex; flex-wrap:wrap; justify-content:space-between; align-items:flex-start; gap:8px;">' +
                '<h3 class="quest-title" style="' + (isDone ? 'text-decoration:line-through; color:var(--stone);' : '') + '">' + esc(q.title) + '</h3>' +
                '<div style="display:flex; gap:5px; flex-wrap:wrap;">' +
                  '<span class="badge ' + esc(q.difficulty) + '">' + esc(q.difficulty) + '</span>' +
                  (q.status !== "pending" ? '<span class="badge ' + esc(q.status) + '">' + esc(q.status) + '</span>' : '') +
                '</div>' +
              '</div>' +
              (q.description ? '<p class="quest-desc">' + esc(q.description) + '</p>' : '') +
              (q.partialNote ? '<p class="small" style="color:var(--gold-deep); margin:5px 0 0;">Note: ' + esc(q.partialNote) + '</p>' : '') +
              shotHtml +
              '<div class="quest-actions">' +
                (q.status === "pending"
                  ? '<button class="btn btn-sm btn-gold" ' + disabledAttr + ' onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'completed\\')">Complete</button>' +
                    '<button class="btn btn-sm btn-subtle" ' + disabledAttr + ' onclick="setQuestStatus(\\'' + esc(q.id) + '\\', \\'partial\\')">Partial Win</button>'
                  : '') +
                '<button class="btn btn-sm btn-subtle" ' + disabledAttr + ' onclick="pickScreenshot(\\'' + esc(q.id) + '\\')">Attach Proof</button>' +
                '<button class="btn btn-sm btn-subtle" ' + disabledAttr + ' onclick="uploadDemoProof(\\'' + esc(q.id) + '\\', \\'' + esc(q.title) + '\\')">1-Click Proof → Box</button>' +
                (q.artifactName
                  ? '<button class="btn btn-sm" onclick="viewArtifact(\\'' + esc(q.artifactName) + '\\')">Guide: ' + esc(q.artifactName) + '</button>'
                  : '') +
              '</div>' +
            '</div>' +
          '</div>' +
        '</div>';
      }).join("");
    }

    function renderChat() {
      const box = document.getElementById("chat-box");
      const abortBtn = document.getElementById("abort-btn");
      const modelLabel = document.getElementById("chat-model-label");
      const messages = snapshot?.messages || [];
      const live = snapshot?.live || { busy: false, streamingText: "", activeTools: [] };

      abortBtn.style.display = live.busy ? "inline-flex" : "none";
      modelLabel.textContent = "Pi Durable · " + (snapshot?.model || "—");

      let html = "";
      if (messages.length === 0 && !live.busy) {
        html = '<div class="small stone" style="padding:12px 2px;">No check-ins yet. Tap a prompt below or press <strong>Speak</strong> in the dock to transcribe with Deepgram Nova-3.</div>';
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
        const toolBadges = (live.activeTools || []).map((t) => '<span class="badge steady">' + esc(t.name) + ' · ' + esc(t.status) + '</span>').join("");
        html += '<div class="msg assistant streaming">' +
          (live.streamingText ? esc(live.streamingText) : '<span class="stone">Pfad coach is thinking…</span>') +
          (toolBadges ? '<div class="msg-meta">' + toolBadges + '</div>' : '') +
        '</div>';
      }

      if (live.runFailure) {
        html += '<div class="msg assistant" style="border-color:rgba(185,56,62,0.4); color:var(--rose);">' +
          '<strong>Agent error:</strong> ' + esc(live.runFailure.reason) +
          (live.runFailure.detail ? ' — ' + esc(live.runFailure.detail) : '') +
        '</div>';
      }

      box.innerHTML = html;
      box.scrollTop = box.scrollHeight;
    }

    function renderProgressAndArtifacts() {
      const statsEl = document.getElementById("progress-stats");
      const msList = document.getElementById("milestones-list");
      const msCount = document.getElementById("ms-count");
      const artList = document.getElementById("artifacts-list");
      const shareEl = document.getElementById("share-card");

      const milestones = snapshot?.state?.milestones || [];
      const artifacts = snapshot?.artifacts || [];
      const goal = snapshot?.state?.goal;
      const mom = snapshot?.state?.momentum || {};

      statsEl.innerHTML =
        '<div class="stat-box"><div class="stat-val">' + esc(goal ? goal.level : 1) + '</div><div class="stat-lbl">Level</div></div>' +
        '<div class="stat-box"><div class="stat-val">' + esc(mom.activeDays || 0) + '</div><div class="stat-lbl">Active Days</div></div>' +
        '<div class="stat-box"><div class="stat-val">' + esc(mom.completedSteps || 0) + '</div><div class="stat-lbl">Completed</div></div>' +
        '<div class="stat-box"><div class="stat-val">' + esc(artifacts.length) + '</div><div class="stat-lbl">Artifacts</div></div>';

      msCount.textContent = milestones.length + " milestones";
      msList.innerHTML = milestones.length === 0
        ? '<div class="small stone">Milestones will appear once a goal plan is generated.</div>'
        : milestones.map((m) => {
            const pct = Math.round((m.progress || 0) * 100);
            return '<div class="item-tile">' +
              '<div style="display:flex; justify-content:space-between; align-items:center; gap:8px;">' +
                '<strong style="font-family:var(--serif); font-size:16px;">' + esc(m.title) + '</strong>' +
                '<span class="badge ' + esc(m.status) + '">' + esc(m.status) + ' · ' + pct + '%</span>' +
              '</div>' +
              (m.description ? '<div class="small stone" style="margin-top:4px; line-height:1.45;">' + esc(m.description) + '</div>' : '') +
              '<div class="xp-track" style="margin-top:10px;"><div class="xp-fill" style="width:' + Math.max(2, pct) + '%"></div></div>' +
            '</div>';
          }).join("");

      artList.innerHTML = artifacts.length === 0
        ? '<div class="small stone">No artifacts on Sprite disk yet. Ask your coach to write a guided drill or practice sheet!</div>'
        : artifacts.map((a) => {
            const kb = Math.max(1, Math.round((a.sizeBytes || 0) / 1024));
            return '<div class="artifact-row">' +
              '<div>' +
                '<div><strong>' + esc(a.title || a.name) + '</strong></div>' +
                '<div class="small stone mono">' + esc(a.name) + ' · ' + kb + ' KB</div>' +
              '</div>' +
              '<button class="btn btn-sm" onclick="viewArtifact(\\'' + esc(a.name) + '\\')">Read</button>' +
            '</div>';
          }).join("");

      const boxCount = (snapshot?.state?.quests || []).filter((q) => q.screenshot && (q.screenshot.storage === "box" || q.screenshot.storage === "box+local")).length;
      shareEl.className = "share-card theme-" + shareCardTheme;
      shareEl.innerHTML =
        '<div style="display:flex; justify-content:space-between; align-items:center;">' +
          '<span class="eyebrow" style="margin:0;">PFAD /pfaːt/</span>' +
          '<span class="small soft">Fly.io Sprite</span>' +
        '</div>' +
        '<h3 style="font-family:var(--serif); font-size:25px; font-weight:600; margin:10px 0 4px; line-height:1.2;">' + esc(goal ? goal.title : "Ready for the next path") + '</h3>' +
        '<div class="small stone">' + esc(goal ? ("Level " + goal.level + " · " + goal.levelTitle + " · " + goal.xp + "/" + goal.nextLevelXp + " XP") : "Adaptive personal goal coaching") + '</div>' +
        '<div style="display:grid; grid-template-columns:repeat(3, minmax(0, 1fr)); gap:10px; margin-top:18px;">' +
          '<div class="share-stat"><div style="font-family:var(--serif); font-size:22px; font-weight:600;">' + esc(mom.activeDays || 0) + '</div><div class="small stone">Active Days</div></div>' +
          '<div class="share-stat"><div style="font-family:var(--serif); font-size:22px; font-weight:600;">' + esc(mom.completedSteps || 0) + '</div><div class="small stone">Quests Done</div></div>' +
          '<div class="share-stat"><div style="font-family:var(--serif); font-size:22px; font-weight:600;">' + esc(boxCount) + '</div><div class="small stone">Box Proofs</div></div>' +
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
        txt.textContent = "Live";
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
        txt.textContent = "Reconnecting";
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
        showToast(status === "completed" ? "+25 XP · Quest completed" : ("Quest marked " + status));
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
        showToast("Uploading proof screenshot…");
        const buf = await file.arrayBuffer();
        const res = await api("/quests/" + encodeURIComponent(activeShotQuestId) + "/screenshot?filename=" + encodeURIComponent(file.name), {
          method: "POST",
          headers: {
            "Content-Type": file.type || "image/png",
            "X-Pfad-Caption": "Uploaded from Pfad Web"
          },
          body: buf
        });
        showToast(res.boxUploaded ? "Proof synced to Box" : (res.boxWarning || "Proof saved on Sprite"));
      } catch (err) {
        showToast("Upload failed: " + err.message);
      }
    });

    window.uploadDemoProof = async function(questId, questTitle) {
      try {
        showToast("Rendering Calacatta Gold proof card…");
        const canvas = document.createElement("canvas");
        canvas.width = 960;
        canvas.height = 540;
        const ctx = canvas.getContext("2d");
        const grad = ctx.createLinearGradient(0, 0, 960, 540);
        grad.addColorStop(0, "#faf7f1");
        grad.addColorStop(0.55, "#f3ece0");
        grad.addColorStop(1, "#e8dbc4");
        ctx.fillStyle = grad;
        ctx.fillRect(0, 0, 960, 540);
        ctx.strokeStyle = "rgba(171, 133, 59, 0.45)";
        ctx.lineWidth = 4;
        ctx.strokeRect(24, 24, 912, 492);
        ctx.fillStyle = "#ab853b";
        ctx.font = "600 22px -apple-system, system-ui, sans-serif";
        ctx.fillText("PFAD /pfaːt/ · QUEST PROOF", 60, 94);
        ctx.fillStyle = "#1c1c1a";
        ctx.font = "600 42px Georgia, serif";
        ctx.fillText(String(questTitle).slice(0, 36), 60, 214);
        ctx.fillStyle = "#6e6961";
        ctx.font = "500 24px -apple-system, system-ui, sans-serif";
        ctx.fillText("Verified · Fly.io Sprite + Box Connector", 60, 294);
        const barGrad = ctx.createLinearGradient(60, 0, 520, 0);
        barGrad.addColorStop(0, "#a37a33");
        barGrad.addColorStop(1, "#d1ad63");
        ctx.fillStyle = barGrad;
        ctx.fillRect(60, 336, 420, 8);
        ctx.fillStyle = "#8a8378";
        ctx.font = "500 20px ui-monospace, Menlo, monospace";
        ctx.fillText(new Date().toISOString(), 60, 456);

        const blob = await new Promise((resolve) => canvas.toBlob(resolve, "image/png"));
        const res = await api("/quests/" + encodeURIComponent(questId) + "/screenshot?filename=pfad-calacatta-proof.png", {
          method: "POST",
          headers: {
            "Content-Type": "image/png",
            "X-Pfad-Caption": "Calacatta Gold Proof Card"
          },
          body: await blob.arrayBuffer()
        });
        showToast(res.boxUploaded ? "Proof synced straight to Box" : (res.boxWarning || "Proof saved on Sprite"));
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
        showToast("New path generated & saved to SQLite");
        switchTab("today");
      } catch (err) {
        showToast("Plan failed: " + err.message);
      } finally {
        btn.disabled = false;
        btn.textContent = "Generate Path";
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
        showToast("Quest added to your path");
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
      showToast("Generation stopped");
    });

    // Persistent Dock Push-to-Talk Voice (Deepgram Nova-3 Sprites Connector)
    const micBtn = document.getElementById("mic-btn");
    const pttLabel = document.getElementById("ptt-label");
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
            showToast("Transcribing with Deepgram Nova-3…");
            voiceStatus.textContent = "Transcribing via Deepgram Nova-3 Sprites Connector…";
            try {
              const res = await api("/transcribe", {
                method: "POST",
                headers: { "Content-Type": blob.type || "audio/webm" },
                body: await blob.arrayBuffer()
              });
              if (res.text) {
                switchTab("checkin");
                document.getElementById("checkin-input").value = res.text;
                voiceStatus.textContent = "Deepgram transcript ready (" + Math.round((res.confidence || 0) * 100) + "% confidence) — press Send or edit.";
                showToast("Deepgram transcript ready");
              } else {
                voiceStatus.textContent = "No speech detected — try speaking closer to your mic.";
                showToast("No speech detected");
              }
            } catch (err) {
              voiceStatus.textContent = "Deepgram error: " + err.message;
              showToast("Transcription failed: " + err.message);
            }
          };
          mediaRecorder.start();
          isRecording = true;
          micBtn.classList.add("recording");
          pttLabel.textContent = "Stop";
          showToast("Listening… tap Stop to transcribe");
        } catch (err) {
          showToast("Microphone unavailable: " + err.message);
        }
      } else {
        isRecording = false;
        micBtn.classList.remove("recording");
        pttLabel.textContent = "Speak";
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
        showToast("Custom instructions saved");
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
      showToast("Progress summary copied");
    });

    if (BOOT.readOnly) {
      ["open-plan-goal-btn", "open-add-quest-btn", "send-checkin-btn", "save-provider-btn", "save-instructions-btn"].forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.disabled = true;
      });
    }

    loadHealth();
    connectSSE();
  </script>
</body>
</html>`;
}
