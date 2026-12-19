// Records the web clips into videos/footage/. Needs the web dev server on localhost:5173.
//   node scripts/capture/capture_web.mjs [clip ...]      (BASE_URL overrides the server address)
//
// Frames are stepped, not screen-recorded: the page's clocks, timers, rAF and animations are
// driven by a virtual clock, one screenshot per 1/60 s, so no frame is dropped or repeated.
// The cursor (a touch dot on tablet and phone) and click ring are baked in. Events with their
// positions in output pixels go to footage/meta/<clip>.json, then manifest.json is refreshed.
import { createRequire } from "node:module";
import { spawn, spawnSync } from "node:child_process";
import { once } from "node:events";
import { mkdirSync, writeFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

const require = createRequire(new URL("../../../apps/web/package.json", import.meta.url));
const { chromium } = require("@playwright/test");
const BASE = process.env.BASE_URL ?? "http://localhost:5173";
const OUT = fileURLToPath(new URL("../../footage/", import.meta.url));
const FPS = 60;
// CSS viewport, device scale factor and video size.
const DEVICES = {
  desktop: { w: 1440, h: 810, dsf: 2, out: [1920, 1080], touch: false },
  tablet: { w: 834, h: 1112, dsf: 2, out: [1668, 2224], touch: true },
  phone: { w: 390, h: 844, dsf: 3, out: [1170, 2532], touch: true },
};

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

// Cursor (or touch dot) and click ring, in the top layer so dialogs do not cover them.
function overlay(touch) {
  const el = document.createElement("div");
  el.id = "__cursor";
  el.setAttribute("popover", "manual");
  el.setAttribute("aria-hidden", "true");
  el.style.cssText = "position:fixed;inset:0;width:100vw;height:100vh;margin:0;padding:0;border:0;background:transparent;pointer-events:none;overflow:hidden";
  const arrow = touch
    ? `<div data-arrow style="position:absolute;width:30px;height:30px;margin:-15px;border-radius:50%;background:rgba(30,144,255,.38);border:2px solid rgba(255,255,255,.95);box-shadow:0 1px 6px rgba(0,0,0,.35);display:none"></div>`
    : `<svg data-arrow width="26" height="26" viewBox="0 0 26 26" style="position:absolute;display:none;filter:drop-shadow(0 2px 3px rgba(0,0,0,.35))"><path d="M3 2v19l5-4.6 3.2 7.4 3.8-1.7-3.2-7.2 7-.4z" fill="#111" stroke="#fff" stroke-width="1.6" stroke-linejoin="round"/></svg>`;
  el.innerHTML = `<div data-ring style="position:absolute;width:44px;height:44px;margin:-22px;border-radius:50%;border:3px solid #1e90ff;background:rgba(30,144,255,.18);opacity:0"></div>${arrow}`;
  document.documentElement.append(el);
  let dialogs = 0;
  window.__overlay = ({ x, y, ring }) => {
    const open = document.querySelectorAll("dialog[open]").length;
    if (!el.matches(":popover-open")) el.showPopover();
    else if (open !== dialogs) { el.hidePopover(); el.showPopover(); }
    dialogs = open;
    const a = el.querySelector("[data-arrow]"), r = el.querySelector("[data-ring]");
    a.style.display = x == null ? "none" : "block";
    if (x != null) { a.style.left = `${touch ? x : x - 3}px`; a.style.top = `${touch ? y : y - 2}px`; }
    r.style.opacity = ring == null ? 0 : 1 - ring;
    if (ring != null) { r.style.left = `${x}px`; r.style.top = `${y}px`; r.style.transform = `scale(${0.4 + ring})`; }
  };
}

const ease = (p) => (p < 0.5 ? 4 * p ** 3 : 1 - (-2 * p + 2) ** 3 / 2);

class Shot {
  constructor(page, device) {
    Object.assign(this, { page, device, frame: 0, ffmpeg: null, x: null, y: null, ringAt: null, events: [] });
  }
  get t() { return this.frame / FPS; }
  log(type, label, at) {
    const k = this.device.out[0] / this.device.w;
    this.events.push({ t: +this.t.toFixed(3), type, label, ...(at ? { x: Math.round(at[0] * k), y: Math.round(at[1] * k) } : {}) });
  }
  screen(label) { this.log("screen", label); }
  async result(label, hold = 2.8) {
    this.log("result", label);
    await this.wait(hold);
  }
  /** Advance the page without recording. */
  async skip(seconds) {
    for (let i = 0; i < seconds * 30; i++) await this.page.evaluate(() => window.__tick(1000 / 30));
  }
  async step() {
    await this.page.evaluate((ms) => window.__tick(ms), 1000 / FPS);
    const ring = this.ringAt === null || this.t - this.ringAt > 0.45 ? null : (this.t - this.ringAt) / 0.45;
    await this.page.evaluate((s) => window.__overlay(s), { x: this.x, y: this.y, ring });
    const png = await this.page.screenshot({ type: "jpeg", quality: 96 });
    if (!this.ffmpeg.stdin.write(png)) await once(this.ffmpeg.stdin, "drain");
    this.frame++;
  }
  async wait(seconds) {
    const end = this.frame + Math.round(seconds * FPS);
    while (this.frame < end) await this.step();
  }
  async scrollTo(y, seconds = 0.9) {
    const [from, max] = await this.page.evaluate(() => [scrollY, document.documentElement.scrollHeight - innerHeight]);
    y = Math.max(0, Math.min(y, max));
    if (Math.abs(y - from) < 2) return;
    this.log("scroll", "scroll");
    const n = Math.round(seconds * FPS);
    for (let i = 1; i <= n; i++) {
      await this.page.evaluate((v) => window.scrollTo({ top: v, behavior: "instant" }), from + (y - from) * ease(i / n));
      await this.step();
    }
  }
  async box(locator) {
    for (let i = 0; i < FPS * 5 && !(await locator.first().isVisible()); i++) await this.step();
    const b = await locator.first().boundingBox();
    if (!b) throw new Error(`not visible: ${locator}`);
    return b;
  }
  async reveal(locator) {
    let b = await this.box(locator);
    const { h, w } = this.device;
    const bottom = w < 600 ? 100 : 30;
    if (b.y >= 70 && b.y + b.height <= h - bottom) return b;
    const inDialog = await locator.first().evaluate((el) => Boolean(el.closest("dialog, .bottombar, header, .rail")));
    if (inDialog) return b;
    await this.scrollTo((await this.page.evaluate(() => scrollY)) + b.y + b.height / 2 - h / 2);
    return this.box(locator);
  }
  /** Glide to the middle of an element without clicking. */
  async move(locator, seconds = 0.6) {
    const b = await this.reveal(locator);
    const { w, h } = this.device;
    const to = [b.x + Math.min(b.width / 2, b.width - 6), b.y + b.height / 2];
    const from = this.x === null ? [w * 0.62, h * 0.72] : [this.x, this.y];
    const n = Math.max(12, Math.round(seconds * FPS));
    for (let i = 1; i <= n; i++) {
      [this.x, this.y] = [from[0] + (to[0] - from[0]) * ease(i / n), from[1] + (to[1] - from[1]) * ease(i / n)];
      if (!this.device.touch) await this.page.mouse.move(this.x, this.y);
      await this.step();
    }
  }
  async click(locator, label, after = 1.0) {
    await this.move(locator);
    await this.wait(0.15);
    this.ringAt = this.t;
    this.log("tap", label, [this.x, this.y]);
    await this.page.mouse.move(this.x, this.y);
    await this.page.mouse.down();
    await this.wait(0.1);
    await this.page.mouse.up();
    await this.wait(after);
  }
  async type(text, label, after = 0.6, gap = 0.12) {
    this.log("type", label, this.x === null ? null : [this.x, this.y]);
    for (const c of text) {
      await this.page.keyboard.type(c);
      await this.wait(gap);
    }
    await this.wait(after);
  }
  /** A native select: its list is drawn by the system, so only the chosen value appears. */
  async choose(locator, value, label, after = 1.0) {
    await this.click(locator, label, 0.35);
    await this.page.keyboard.press("Escape");
    await locator.selectOption({ label: value });
    this.log("screen", `${label}: ${value}`);
    await this.wait(after);
  }
}

let browser;
async function record(name, script, { path = "/", device = "desktop", theme = "light" } = {}) {
  const d = DEVICES[device];
  const context = await browser.newContext({
    viewport: { width: d.w, height: d.h }, deviceScaleFactor: d.dsf, colorScheme: theme,
    reducedMotion: "no-preference", locale: "en-GB", timezoneId: "Asia/Colombo", acceptDownloads: true,
  });
  await context.addInitScript(virtualClock);
  await context.addInitScript(([p]) => {
    if (sessionStorage.getItem("seeded")) return;
    sessionStorage.setItem("seeded", "1");
    sessionStorage.setItem("cb.splash", "1");
    sessionStorage.setItem("cb.auth", "1");
    localStorage.setItem("cb.onboarded", "1");
    localStorage.setItem("cb.prefs", JSON.stringify(p));
  }, [{ theme, simple: false, hideBalances: false, shortcuts: true }]);
  const page = await context.newPage();
  const errors = [];
  page.on("pageerror", (e) => errors.push(e.message));
  page.on("console", (m) => m.type() === "error" && errors.push(m.text()));
  await page.goto(BASE + path, { waitUntil: "networkidle" });
  const ready = page.locator("main h1").first();
  // Lazy pages are revealed by a timer, which only runs when the virtual clock moves.
  await ready.waitFor({ timeout: 3000 }).catch(async () => {
    for (let i = 0; i < 120 && !(await ready.isVisible()); i++) await page.evaluate(() => window.__tick(1000 / 30));
  });
  await page.evaluate(() => document.fonts.ready);
  await page.evaluate(overlay, d.touch);
  const s = new Shot(page, d);
  await s.skip(3);
  const [ow, oh] = d.out;
  s.ffmpeg = spawn("ffmpeg", ["-v", "error", "-y", "-f", "image2pipe", "-framerate", `${FPS}`, "-c:v", "mjpeg", "-i", "-",
    "-vf", `scale=${ow}:${oh}:flags=lanczos:in_range=full:out_range=tv,format=yuv420p`, "-c:v", "libx264", "-crf", "16",
    "-preset", "medium", "-g", "60", "-movflags", "+faststart", `${OUT}${name}.mp4`], { stdio: ["pipe", "inherit", "inherit"] });
  await script(s, page);
  s.ffmpeg.stdin.end();
  const [code] = await once(s.ffmpeg, "close");
  await context.close();
  if (code !== 0) throw new Error(`ffmpeg failed for ${name}`);
  mkdirSync(`${OUT}meta`, { recursive: true });
  writeFileSync(`${OUT}meta/${name}.json`, JSON.stringify({ status: "recorded", duration: +(s.frame / FPS).toFixed(3), events: s.events }) + "\n");
  spawnSync("python3", [fileURLToPath(new URL("manifest.py", import.meta.url))], { stdio: "inherit" });
  console.log(`saved footage/${name}.mp4 (${(s.frame / FPS).toFixed(1)} s)${errors.length ? ` PAGE ERRORS: ${errors.join(" | ")}` : ""}`);
}

const rail = (page, name) => page.getByRole("navigation", { name: "Main" }).getByRole("link", { name });
const button = (page, name) => page.getByRole("button", { name, exact: true });
const tile = (page, name) => page.locator(".menu-tile", { hasText: name });
const account = (page) => page.locator('a[data-account="acc-sav"]');

const shots = {};

shots["W07a-dashboard-transfer"] = [async (s, page) => {
  s.screen("Dashboard");
  await s.wait(2.2);
  await s.click(button(page, "New payment"), "New payment", 1.4);
  s.screen("New payment menu (morph)");
  await s.click(tile(page, "Other bank"), "Other bank", 1.6);
  s.screen("To another bank");
  await s.click(button(page, "Amma"), "Saved payee Amma", 1.0);
  await s.click(page.getByLabel("Amount", { exact: true }), "Amount", 0.3);
  await s.type("25000", "25000", 0.9);
  await s.result("Fee and arrival for each rail", 0.2);
  await s.choose(page.getByLabel("Purpose of payment"), "Family support", "Purpose of payment", 0.8);
  await s.click(button(page, "Review payment"), "Review payment", 2.4);
  s.screen("Review");
  await s.click(button(page, "Continue to authorise"), "Continue to authorise", 1.2);
  s.screen("Authorise");
  await s.click(page.getByLabel("6-digit code"), "6-digit code", 0.3);
  await s.type("123456", "code", 0.5, 0.1);
  await s.click(page.getByRole("button", { name: /^Send LKR/ }), "Send", 0.2);
  await s.box(page.getByRole("heading", { name: "Money sent" }));
  await s.wait(0.8);
  await s.result("Receipt: Money sent", 3.5);
}];

shots["W07b-search-filter"] = [async (s, page) => {
  s.screen("Dashboard");
  await s.wait(1.2);
  await s.click(rail(page, "Accounts"), "Accounts in the side rail", 1.6);
  s.screen("Accounts");
  await s.click(account(page), "Everyday Savings", 1.8);
  s.screen("Account");
  const search = page.getByLabel("Search history");
  await s.reveal(search);
  await s.scrollTo((await page.evaluate(() => scrollY)) + (await s.box(search)).y - 140);
  await s.click(search, "Search history", 0.3);
  await s.type("keells", "keells", 1.2);
  await s.result("Search results", 1.0);
  await s.click(page.locator("table tbody tr").first().getByRole("button").first(), "Open transaction", 2.6);
  await s.result("Transaction receipt", 0.8);
  await s.click(page.getByRole("button", { name: /close/i }).first(), "Close", 0.9);
  await s.click(page.getByRole("button", { name: "Clear filters" }), "Clear filters", 0.8);
  await s.click(page.getByText("Money out", { exact: true }), "Money out", 1.2);
  await s.click(button(page, "Filters"), "Filters", 1.0);
  await s.choose(page.getByLabel("Category"), "Dining", "Category", 0.5);
  await s.result("Money out, Dining", 2.8);
}];

shots["W07c-statement"] = [async (s, page) => {
  s.screen("Dashboard");
  await s.wait(1.0);
  await s.click(rail(page, "Accounts"), "Accounts in the side rail", 1.5);
  await s.click(account(page), "Everyday Savings", 1.8);
  s.screen("Account");
  await s.click(button(page, "Statement"), "Statement", 1.6);
  s.screen("Request a statement");
  await s.click(page.getByText("Last 90 days"), "Last 90 days", 1.2);
  await s.click(button(page, "Get statement"), "Get statement", 0.4);
  await s.box(page.getByText("Statement downloaded"));
  await s.result("Statement downloaded (CSV)", 3.0);
}];

shots["W07d-tablet"] = [async (s, page) => {
  s.screen("Dashboard, tablet width");
  await s.wait(2.0);
  await s.scrollTo(420, 1.4);
  await s.wait(0.8);
  await s.scrollTo(0, 1.0);
  await s.click(rail(page, "Accounts"), "Accounts in the side rail", 1.8);
  s.screen("Accounts");
  await s.click(account(page), "Everyday Savings", 2.0);
  s.screen("Account");
  await s.scrollTo(380, 1.4);
  await s.wait(1.0);
  await s.scrollTo(0, 0.8);
  await s.click(button(page, "New payment"), "New payment", 1.6);
  await s.result("Same New payment menu at tablet width", 1.6);
  await s.click(tile(page, "Pay a bill"), "Pay a bill", 0.6);
  await s.result("Pay a bill", 2.2);
}, { device: "tablet" }];

shots["W07e-phone"] = [async (s, page) => {
  s.screen("Dashboard, phone width");
  await s.wait(2.0);
  await s.scrollTo(520, 1.6);
  await s.wait(0.8);
  await s.scrollTo(0, 1.0);
  await s.click(button(page, "New payment"), "New payment", 1.8);
  await s.result("Bottom bar becomes the payment menu", 1.0);
  await s.click(tile(page, "Other bank"), "Other bank", 2.0);
  s.screen("To another bank");
  await s.click(page.locator(".dock").getByRole("link", { name: "Cards" }), "Cards", 2.0);
  await s.result("Cards at phone width", 2.0);
}, { device: "phone" }];

shots["W09a-theme-switch"] = [async (s, page) => {
  s.screen("Dashboard (light)");
  await s.wait(1.8);
  await s.click(page.getByRole("button", { name: "Theme" }), "Theme", 1.2);
  s.screen("Theme menu");
  await s.click(page.getByRole("button", { name: "Dark", exact: true }), "Dark", 0.2);
  await s.result("The portal is dark", 2.5);
  await s.click(rail(page, "Accounts"), "Accounts", 1.8);
  await s.click(rail(page, "Home"), "Home", 0.6);
  await s.result("Dashboard (dark)", 2.5);
}];

shots["W09b-notifications-security"] = [async (s, page) => {
  s.screen("Dashboard");
  await s.wait(1.2);
  await s.click(page.getByRole("button", { name: /^Notifications/ }), "Bell", 1.8);
  s.screen("Notifications");
  await s.click(page.getByRole("button", { name: /New sign-in/ }), "New sign-in alert", 2.0);
  s.screen("Alert detail");
  await s.click(page.getByRole("link", { name: "Review devices" }), "Review devices", 1.8);
  s.screen("Security: your devices");
  await s.click(page.getByRole("button", { name: /^Remove Galaxy/ }), "Remove Galaxy S24", 1.6);
  await s.click(button(page, "Remove device"), "Remove device", 0.5);
  await s.result("Device removed", 3.0);
}, { theme: "dark" }];

mkdirSync(OUT, { recursive: true });
browser = await chromium.launch();
try {
  const wanted = process.argv.slice(2);
  for (const [name, [script, options = {}]] of Object.entries(shots)) {
    if (wanted.length && !wanted.includes(name)) continue;
    try {
      await record(name, script, options);
    } catch (e) {
      console.error(`FAILED ${name}: ${e.message}`);
      process.exitCode = 1;
    }
  }
} finally {
  await browser.close();
}
