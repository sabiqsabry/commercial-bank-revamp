// Records the web clips into videos/footage/. Needs the web dev server on localhost:5173.
//   node scripts/capture/capture_web.mjs [clip ...]      (BASE_URL overrides the server address)
//
// Frames are stepped, not screen-recorded: the page's clocks, timers, rAF and animations are
// driven by a virtual clock, one screenshot per 1/60 s, so no frame is dropped or repeated.
// "-slow-" clips advance the page clock at a quarter of the video clock.
import { createRequire } from "node:module";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { mkdirSync } from "node:fs";
import { fileURLToPath } from "node:url";

const require = createRequire(new URL("../../../apps/web/package.json", import.meta.url));
const { chromium } = require("@playwright/test");
const BASE = process.env.BASE_URL ?? "http://localhost:5173";
const OUT = fileURLToPath(new URL("../../footage/", import.meta.url));
const FPS = 60, W = 1440, H = 810;

// Runs in the page before any app code.
function virtualClock() {
  const real = { setTimeout: window.setTimeout.bind(window) };
  const epoch = Date.parse("2026-12-19T04:00:00Z");
  let now = 0, seq = 1;
  const timers = new Map();
  let frames = new Map();
  performance.now = () => now;
  Date.now = () => epoch + Math.floor(now);
  window.setTimeout = (fn, ms = 0, ...a) => (timers.set(seq, { at: now + Math.max(0, Number(ms) || 0), fn, a }), seq++);
  window.setInterval = (fn, ms = 0, ...a) => (timers.set(seq, { at: now + Math.max(4, ms), fn, a, every: Math.max(4, ms) }), seq++);
  window.clearTimeout = window.clearInterval = (id) => void timers.delete(id);
  window.requestAnimationFrame = (fn) => (frames.set(seq, fn), seq++);
  window.cancelAnimationFrame = (id) => void frames.delete(id);
  // The motion library stamps animations with performance.now() (virtual here), but the browser's
  // timeline is real time, so they would jump to the end. Ignore it; currentTime is set below.
  const startTime = Object.getOwnPropertyDescriptor(Animation.prototype, "startTime");
  Object.defineProperty(Animation.prototype, "startTime", { configurable: true, get: startTime.get, set() {} });
  const flush = () => new Promise((r) => real.setTimeout(r, 0));
  const born = new WeakMap(), done = new WeakSet();
  const syncAnimations = () => {
    for (const a of document.getAnimations()) {
      if (done.has(a)) continue;
      if (!born.has(a)) born.set(a, now);
      const t = now - born.get(a);
      const end = a.effect?.getComputedTiming().endTime;
      if (Number.isFinite(end) && t >= end) {
        done.add(a);
        try { a.finish(); } catch { /* cancelled meanwhile */ }
      } else {
        a.pause();
        a.currentTime = t;
      }
    }
  };
  window.__tick = async (ms) => {
    await flush();
    syncAnimations(); // anything started by input since the last frame begins now
    const target = now + ms;
    for (;;) {
      let next = null;
      for (const [id, t] of timers) if (t.at <= target && (!next || t.at < next[1].at)) next = [id, t];
      if (!next) break;
      const [id, t] = next;
      now = Math.max(now, t.at);
      if (t.every) t.at += t.every;
      else timers.delete(id);
      try { t.fn(...t.a); } catch (e) { console.error(e); }
    }
    now = target;
    const due = frames;
    frames = new Map();
    for (const fn of due.values()) try { fn(now); } catch (e) { console.error(e); }
    await flush();
    syncAnimations();
    await flush();
  };
}

// Cursor, click ring and key badge, in the top layer so dialogs do not cover them.
function overlay() {
  const el = document.createElement("div");
  el.id = "__cursor";
  el.setAttribute("popover", "manual");
  el.setAttribute("aria-hidden", "true");
  el.style.cssText = "position:fixed;inset:0;width:100vw;height:100vh;margin:0;padding:0;border:0;background:transparent;pointer-events:none;overflow:hidden";
  el.innerHTML = `<div data-ring style="position:absolute;width:44px;height:44px;margin:-22px;border-radius:50%;border:3px solid #1e90ff;background:rgba(30,144,255,.18);opacity:0"></div>
    <svg data-arrow width="26" height="26" viewBox="0 0 26 26" style="position:absolute;display:none;filter:drop-shadow(0 2px 3px rgba(0,0,0,.35))"><path d="M3 2v19l5-4.6 3.2 7.4 3.8-1.7-3.2-7.2 7-.4z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>
    <div data-key style="position:absolute;left:50%;bottom:36px;transform:translateX(-50%);padding:10px 20px;border-radius:12px;background:rgba(10,20,35,.92);color:#fff;border:1px solid rgba(255,255,255,.3);font:600 22px system-ui;white-space:nowrap;display:none"></div>`;
  document.documentElement.append(el);
  let dialogs = 0;
  window.__overlay = ({ x, y, ring, key }) => {
    const open = document.querySelectorAll("dialog[open]").length;
    if (!el.matches(":popover-open")) el.showPopover();
    else if (open !== dialogs) { el.hidePopover(); el.showPopover(); }
    dialogs = open;
    const arrow = el.querySelector("[data-arrow]"), r = el.querySelector("[data-ring]"), k = el.querySelector("[data-key]");
    arrow.style.display = x == null ? "none" : "block";
    if (x != null) { arrow.style.left = `${x - 3}px`; arrow.style.top = `${y - 2}px`; }
    r.style.opacity = ring == null ? 0 : 1 - ring;
    if (ring != null) { r.style.left = `${x}px`; r.style.top = `${y}px`; r.style.transform = `scale(${0.4 + ring})`; }
    k.style.display = key ? "block" : "none";
    k.textContent = key ?? "";
  };
}

const ease = (p) => (p < 0.5 ? 4 * p ** 3 : 1 - (-2 * p + 2) ** 3 / 2);

class Shot {
  constructor(page, rate) {
    Object.assign(this, { page, rate, frame: 0, ffmpeg: null, x: null, y: null, ringAt: null, key: null, keyUntil: 0 });
  }
  get t() { return this.frame / FPS; }
  /** Advance the page without recording. */
  async skip(seconds) {
    for (let i = 0; i < seconds * 30; i++) await this.page.evaluate(() => window.__tick(1000 / 30));
  }
  async step() {
    await this.page.evaluate((ms) => window.__tick(ms), (1000 / FPS) * this.rate);
    const ring = this.ringAt === null || this.t - this.ringAt > 0.45 ? null : (this.t - this.ringAt) / 0.45;
    await this.page.evaluate((s) => window.__overlay(s), { x: this.x, y: this.y, ring, key: this.t < this.keyUntil ? this.key : null });
    const png = await this.page.screenshot({ type: "jpeg", quality: 96 });
    if (!this.ffmpeg.stdin.write(png)) await once(this.ffmpeg.stdin, "drain");
    this.frame++;
  }
  async at(seconds) {
    while (this.frame < Math.round(seconds * FPS)) await this.step();
  }
  async scrollTo(y, seconds = 0.6) {
    const from = await this.page.evaluate(() => scrollY);
    const n = Math.round(seconds * FPS);
    for (let i = 1; i <= n; i++) {
      await this.page.evaluate((v) => window.scrollTo({ top: v, behavior: "instant" }), from + (y - from) * ease(i / n));
      await this.step();
    }
  }
  async box(locator) {
    const b = await locator.first().boundingBox();
    if (!b) throw new Error(`not visible: ${locator}`);
    return b;
  }
  /** Glide to the middle of an element, arriving at `seconds`, without clicking. */
  async move(seconds, locator, dur = 0.55) {
    await this.at(seconds - dur);
    let b = await this.box(locator);
    if (b.y < 70 || b.y + b.height > H - 30) {
      const y = await this.page.evaluate(() => scrollY);
      await this.scrollTo(Math.max(0, y + b.y + b.height / 2 - H / 2), 0.45);
      b = await this.box(locator);
    }
    const to = [b.x + Math.min(b.width / 2, b.width - 6), b.y + b.height / 2];
    const from = this.x === null ? [W * 0.62, H * 0.72] : [this.x, this.y];
    const n = Math.max(12, Math.round((seconds - this.t) * FPS));
    for (let i = 1; i <= n; i++) {
      [this.x, this.y] = [from[0] + (to[0] - from[0]) * ease(i / n), from[1] + (to[1] - from[1]) * ease(i / n)];
      await this.page.mouse.move(this.x, this.y);
      await this.step();
    }
  }
  async click(seconds, locator) {
    await this.move(seconds, locator);
    this.ringAt = this.t;
    await this.page.mouse.down();
    await this.at(this.t + 0.1);
    await this.page.mouse.up();
    await this.step();
  }
  badge(text, seconds = 0.8) {
    this.key = text;
    this.keyUntil = this.t + seconds;
  }
  async press(seconds, key, label = key) {
    await this.at(seconds);
    this.badge(label, 0.5);
    await this.page.keyboard.press(key);
  }
  async type(seconds, text, gap = 0.09) {
    await this.at(seconds);
    for (const c of text) {
      await this.page.keyboard.type(c);
      await this.at(this.t + gap);
    }
  }
}

let browser;
async function record(name, seconds, script, { path = "/", signedIn = true, settle = 2, calm = false, prefs = {}, before, startNear } = {}) {
  const theme = name.endsWith("-dark") ? "dark" : "light";
  const context = await browser.newContext({
    viewport: { width: W, height: H }, deviceScaleFactor: 2, colorScheme: theme,
    reducedMotion: calm ? "reduce" : "no-preference", locale: "en-GB", timezoneId: "Asia/Colombo",
  });
  await context.addInitScript(virtualClock);
  await context.addInitScript(([auth, p]) => {
    if (sessionStorage.getItem("seeded")) return;
    sessionStorage.setItem("seeded", "1");
    sessionStorage.setItem("cb.splash", "1");
    localStorage.setItem("cb.onboarded", "1");
    localStorage.setItem("cb.prefs", JSON.stringify(p));
    if (auth) sessionStorage.setItem("cb.auth", "1");
  }, [signedIn, { theme, simple: false, hideBalances: false, shortcuts: true, ...prefs }]);
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  await page.goto(BASE + path, { waitUntil: "networkidle" });
  const ready = page.locator(signedIn ? "main h1" : "form").first();
  // Lazy pages are revealed by a timer, which only runs when the virtual clock moves.
  await ready.waitFor({ timeout: 3000 }).catch(async () => {
    for (let i = 0; i < 120 && !(await ready.isVisible()); i++) await page.evaluate(() => window.__tick(1000 / 30));
  });
  await page.evaluate(() => document.fonts.ready);
  await page.evaluate(overlay);
  const s = new Shot(page, name.includes("-slow-") ? 0.25 : 1);
  if (settle) await s.skip(settle);
  if (before) await before(s, page);
  if (startNear) {
    // Short clips: the cursor starts beside its target.
    const b = await s.box(startNear(page));
    [s.x, s.y] = [b.x + b.width / 2 - 60, b.y + b.height + 70];
  }
  s.ffmpeg = spawn("ffmpeg", ["-v", "error", "-y", "-f", "image2pipe", "-framerate", `${FPS}`, "-c:v", "mjpeg", "-i", "-",
    "-vf", "scale=1920:1080:flags=lanczos:in_range=full:out_range=tv,format=yuv420p", "-c:v", "libx264", "-crf", "16",
    "-preset", "slow", "-g", "60", "-movflags", "+faststart", `${OUT}${name}.mp4`], { stdio: ["pipe", "inherit", "inherit"] });
  await script(s, page);
  await s.at(seconds);
  s.ffmpeg.stdin.end();
  const [code] = await once(s.ffmpeg, "close");
  await context.close();
  if (code !== 0) throw new Error(`ffmpeg failed for ${name}`);
  console.log(`saved footage/${name}.mp4 (${seconds} s)${errors.length ? ` PAGE ERRORS: ${errors.join(" | ")}` : ""}`);
}

const newPayment = (page) => page.getByRole("button", { name: "New payment" });
const rail = (page, name) => page.getByRole("navigation", { name: "Main" }).getByRole("link", { name });
const button = (page, name) => page.getByRole("button", { name, exact: true });

const shots = {};

shots["W01-light"] = [6.5, async (s, page) => {
  await s.move(0.45, page.getByLabel("Password", { exact: true }), 0.4);
  await page.getByLabel("Password", { exact: true }).fill("demo1234");
  s.badge("Password autofilled");
  await s.click(1.05, button(page, "Continue"));
  await s.click(2.3, page.getByLabel("6-digit code"));
  await s.at(2.6);
  await page.keyboard.insertText("123456");
  s.badge("Code pasted");
  await s.click(3.3, button(page, "Verify and sign in"));
  await s.move(5.0, page.locator("main h1"), 0.5);
}, {
  signedIn: false, settle: 0,
  // Reach the password step before recording.
  before: async (s, page) => {
    await s.skip(1);
    await page.getByLabel("Username").fill("demo");
    await button(page, "Continue").click();
    await s.skip(1.5);
  },
}];

// Same script in both themes, so the wipe between them lines up.
for (const theme of ["light", "dark"]) {
  shots[`W02-${theme}`] = [11, async (s, page) => {
    await s.click(3.4, rail(page, "Accounts"));
    await s.click(5.4, rail(page, "Cards"));
    await s.click(7.4, rail(page, "Home"));
    await s.scrollTo(0, 0.1);
    await s.move(8.6, page.locator("main h1"));
  }, { settle: 0 }];
}

shots["W03-light"] = [4, async (s, page) => {
  await s.click(0.6, newPayment(page));
  await s.move(2.0, page.locator(".menu-tile").nth(1));
  await s.move(2.8, page.locator(".menu-tile").nth(2), 0.4);
}];
shots["W03-dark"] = [3, async (s, page) => {
  await s.click(0.35, newPayment(page));
  await s.move(1.5, page.locator(".menu-tile").nth(1));
}, { startNear: newPayment }];
shots["W03-slow-dark"] = [5, async (s, page) => {
  await s.click(0.4, newPayment(page));
}, { startNear: newPayment }];

shots["W04-light"] = [9, async (s, page) => {
  await s.click(0.45, page.getByLabel("Amount", { exact: true }));
  await s.type(0.55, "12500", 0.07);
  await s.click(1.4, page.getByLabel("Purpose of payment"));
  await page.getByLabel("Purpose of payment").selectOption("Rent");
  await s.click(2.3, button(page, "Review payment"));
  await s.click(3.3, button(page, "Continue to authorise"));
  await s.click(4.1, page.getByLabel("6-digit code"));
  await s.type(4.2, "123456", 0.05);
  await s.click(5.1, button(page, "Send LKR 12,500.00"));
  await s.move(7.4, page.getByRole("heading", { name: "Money sent" }), 0.5);
}, { path: "/pay/other?payee=p2" }];

shots["W09-dark"] = [5.5, async (s) => {
  await s.press(0.35, "n", "N  ·  new payment");
  await s.press(1.0, "ArrowRight", "→");
  await s.press(1.45, "ArrowRight", "→");
  await s.press(1.9, "ArrowDown", "↓");
  await s.press(2.55, "Escape", "Esc  ·  close");
  await s.press(3.3, "/", "/  ·  search");
  await s.type(3.9, "rent", 0.12);
}];

// The note "timeout" is the demo trigger; it is entered before recording so it is never on screen.
shots["W11-dark"] = [6, async (s, page) => {
  await s.click(0.8, page.getByLabel("6-digit code"));
  await s.type(1.0, "123456", 0.08);
  await s.click(2.2, button(page, "Send LKR 2,500.00"));
  await s.move(4.4, page.getByRole("link", { name: "Open transaction history" }));
}, {
  path: "/pay/own",
  before: async (s, page) => {
    await page.getByLabel("Amount", { exact: true }).fill("2500");
    await page.getByLabel("Note (optional)").fill("timeout");
    await button(page, "Review payment").click();
    await s.skip(1);
    await button(page, "Continue to authorise").click();
    await s.skip(1.5);
  },
}];

shots["W12-web-dark"] = [5, async (s, page) => {
  await s.click(0.7, newPayment(page));
  await s.click(2.0, page.locator(".menu-tile").first());
  await s.click(3.4, rail(page, "Cards"));
}, { calm: true }];

mkdirSync(OUT, { recursive: true });
browser = await chromium.launch();
try {
  const wanted = process.argv.slice(2);
  for (const [name, [seconds, script, options = {}]] of Object.entries(shots)) {
    if (wanted.length && !wanted.includes(name)) continue;
    await record(name, seconds, script, options);
  }
} finally {
  await browser.close();
}
