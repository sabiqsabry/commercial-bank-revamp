// Writes the four HTML compositions from scenes.json. A clip that is not recorded yet shows a placeholder.
//   node scripts/build.mjs [--strict <a|b|c>]   --strict fails if a clip that video needs is missing or too short
import { copyFileSync, existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { root } from "./hf.mjs";

const read = (p) => readFileSync(root + p, "utf8");
const { videos } = JSON.parse(read("scenes.json"));
const tokens = JSON.parse(read("../shared/tokens.json"));
const at = process.argv.indexOf("--strict");
const strict = at > -1, only = process.argv[at + 1];

// Generated, git-ignored: token CSS, the logo (kept in one place in the repo) and a synthetic test clip.
mkdirSync(root + "brand/generated", { recursive: true });
mkdirSync(root + "footage", { recursive: true });
mkdirSync(root + "compositions", { recursive: true });
const kebab = (s) => s.replace(/[A-Z]/g, (c) => "-" + c.toLowerCase());
const vars = (t) => Object.entries(tokens.color[t]).map(([k, v]) => `--${kebab(k)}:${v};`).join("");
const radii = Object.entries(tokens.radius).map(([k, v]) => `--r-${k}:${v}px;`).join("");
writeFileSync(root + "brand/generated/tokens.css", `:root{${vars("light")}${radii}}\n.dark{${vars("dark")}}\n`);
copyFileSync(root + "../docs/research/brand-assets/commercial-bank-logo.svg", root + "brand/generated/logo.svg");
if (!existsSync(root + "footage/_smoke.mp4"))
  execFileSync("ffmpeg", ["-v", "error", "-y", "-f", "lavfi", "-i", "testsrc2=size=1206x2622:rate=30:duration=5",
    "-c:v", "libx264", "-pix_fmt", "yuv420p", "-g", "30", root + "footage/_smoke.mp4"]);

const esc = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/\n/g, "<br>");
const length = (file) => Number(execFileSync("ffprobe", ["-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", file]).toString());
const problems = [];
const needed = {};

function build(id, v) {
  let uid = 0;
  const media = (name, start, dur, inPoint, cls = "") => {
    if (name !== "_smoke") needed[name] = Math.max(needed[name] ?? 0, inPoint + dur);
    const path = `footage/${name}.mp4`;
    const real = existsSync(root + path);
    if (real && length(root + path) + 0.05 < inPoint + dur) problems.push(`${path} is shorter than ${inPoint + dur} s (video ${id})`);
    if (!real) {
      if (name !== "M99-light") problems.push(`${path} is missing (video ${id})`);
      return `<div class="pending ${cls}"><b>${name}.mp4</b><span>not recorded yet</span><span>${inPoint}–${inPoint + dur} s of the clip</span></div>`;
    }
    let taps = "";
    const tapFile = root + `footage/${name}.taps.json`;   // [{ "t": seconds, "x": 0..1, "y": 0..1 }]
    if (existsSync(tapFile))
      taps = JSON.parse(readFileSync(tapFile)).filter((p) => p.t >= inPoint && p.t < inPoint + dur)
        .map((p) => `<i class="tap" data-tap="${start + p.t - inPoint}" style="left:${p.x * 100}%;top:${p.y * 100}%"></i>`).join("");
    const video = `<video id="v${++uid}" src="${path}" muted playsinline data-start="${start}" data-duration="${dur}" data-media-start="${inPoint}"></video>`;
    return cls ? `<div class="layer ${cls}" data-reveal="${start + 1}">${video}${taps}</div>` : video + taps;
  };
  const phone = (x, y, h, inner) => {
    const w = Math.round((h - 24) * 1206 / 2622) + 24;
    return `<div class="phone" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px"><div class="screen">${inner}</div></div>`;
  };
  const web = (x, y, w, inner) =>
    `<div class="browser" style="left:${x}px;top:${y}px;width:${w}px"><div class="bar"><i></i><i></i><i></i></div><div class="screen" style="height:${Math.round(w * 9 / 16)}px">${inner}</div></div>`;
  const before = (name, x, y, h) => {
    const k = h / 874;
    return `<div class="abs" style="left:${x}px;top:${y}px;width:${Math.round(402 * k)}px;height:${h}px;border:2px solid var(--line);border-radius:36px;overflow:hidden"><div class="sk" style="transform:scale(${k})">${read(`before/${name}.html`)}</div></div>`;
  };
  const head = (s, at) => `<h2>${esc(s.title)}</h2>${s.chip ? `<div style="margin-top:28px" data-rise="${at}"><span class="chip">${esc(s.chip)}</span></div>` : ""}`;

  const render = {
    title: (s, at) => `<div class="centre">${s.logo ? `<img class="logo" src="brand/generated/logo.svg" alt="">` : ""}<h1 data-rise="${at}" style="max-width:1400px;${s.logo ? "" : "font-size:56px"}">${esc(s.title)}</h1>${s.sub ? `<p class="muted" data-rise="${at + 0.4}">${esc(s.sub)}</p>` : ""}</div>`,
    phone: (s, at, dur) => `<div class="abs" style="left:160px;top:380px;width:760px" data-rise="${at + 0.2}">${head(s, at + 0.4)}</div>${phone(1180, 60, 940, media(s.clip, at, dur, s.in ?? 0))}`,
    web: (s, at, dur) => `<div class="abs" style="left:240px;top:56px;width:1440px;text-align:center" data-rise="${at + 0.2}"><h2>${esc(s.title)}</h2>${s.chip ? `<div style="margin-top:12px"><span class="chip">${esc(s.chip)}</span></div>` : ""}</div>${web(304, 220, 1312, media(s.clip, at, dur, s.in ?? 0))}`,
    duo: (s, at, dur) => {
      const w = media(s.web, at, dur, s.webIn ?? 0) + (s.webDark ? media(s.webDark, at, dur, s.webIn ?? 0, "dark") : "");
      const p = media(s.phone, at, dur, s.phoneIn ?? 0) + (s.phoneDark ? media(s.phoneDark, at, dur, s.phoneIn ?? 0, "dark") : "");
      const t = tokens.color;
      const code = s.tokens ? `<div class="abs code" style="left:80px;top:892px;font-size:20px;padding:14px 24px">shared/tokens.json\n"light": { "primary": "${t.light.primary}", "bg": "${t.light.bg}" }   "dark": { "primary": "${t.dark.primary}", "bg": "${t.dark.bg}" }</div>` : "";
      return `<div class="abs" style="left:80px;top:56px;width:1300px">${head(s, at + 0.4)}</div>${web(80, 220, s.tokens ? 1080 : 1140, w)}${phone(1420, 120, 860, p)}${code}`;
    },
    split: (s, at, dur) => `<div class="abs" style="left:80px;top:48px;width:1760px;text-align:center" data-rise="${at + 0.2}"><h2>${esc(s.title)}</h2></div>
      <div class="abs" style="left:80px;top:150px;width:470px"><span class="chip">Today</span><p style="margin-top:24px" data-rise="${at + 0.5}">${esc(s.today)}</p></div>
      ${before(s.before, 560, 140, 830)}
      ${phone(1000, 128, 854, media(s.clip, at, dur, s.in ?? 0))}
      <div class="abs" style="left:1430px;top:150px;width:410px"><span class="chip">Concept</span><p style="margin-top:24px" data-rise="${at + 1}">${esc(s.concept)}</p></div>
      <div class="abs muted" style="left:80px;top:890px;width:450px;font-size:20px;line-height:1.4">Simplified recreation of the current app (v1.22.0), not a screenshot</div>`,
    diagram: (s, at) => {
      const n = (t, sub, cls = "") => `<div class="node ${cls}">${t}<small>${sub}</small></div>`;
      const arrow = `<div style="font-size:40px;color:var(--muted)">→</div>`;
      return `<div class="abs" style="left:160px;top:140px;width:1600px;text-align:center"><h2>${esc(s.title)}</h2></div>
        <div class="abs" style="left:100px;top:400px;width:1720px;display:flex;align-items:center;justify-content:center;gap:36px">
        <div data-rise="${at + 0.5}">${n("Screens", "Flutter app · React portal")}</div>${arrow}
        <div data-rise="${at + 1.5}">${n("Repository interface", "the only door to data")}</div>${arrow}
        <div style="display:flex;flex-direction:column;gap:28px"><div data-rise="${at + 2.5}">${n("Mock data", "used today")}</div><div data-rise="${at + 4}">${n("Bank systems", "later, not built", "dashed")}</div></div></div>`;
    },
    end: (s, at, dur) => {
      const devices = (s.devices ?? []).map(([kind, clip, inPoint], i) => {
        const inner = media(clip, at, dur, inPoint);
        if (kind === "web") return web(240, 380, 1000, inner);
        return phone((s.devices.length > 1 ? 1340 : 800), 370, 660, inner);
      }).join("");
      return devices ? `<div class="abs" style="left:160px;top:100px;width:1600px;text-align:center" data-rise="${at + 0.2}"><h1>${esc(s.title)}</h1><p class="muted" style="margin-top:20px">${esc(s.sub)}</p></div>${devices}`
        : `<div class="centre"><h1 data-rise="${at + 0.2}">${esc(s.title)}</h1><p class="muted" data-rise="${at + 0.6}">${esc(s.sub)}</p></div>`;
    },
  };

  const scenes = v.scenes.map((s, i) => {
    const end = v.scenes[i + 1]?.start ?? v.duration;
    let body = render[s.type](s, s.start, end - s.start);
    if (s.push) body = `<div class="abs" style="inset:0" data-push="${s.start},${end}">${body}</div>`;
    const cls = ["scene", s.navy ? "navy" : "", s.dark || v.dark ? "dark" : ""].join(" ");
    return `<div class="${cls}" data-from="${s.start}" data-to="${end}">${body}${s.illustrative ? `<div class="note">Illustrative values</div>` : ""}</div>`;
  }).join("\n");
  const wipes = v.wipe ? v.scenes.slice(1).filter((s, i) => s.title !== v.scenes[i].title).map((s) => `<div class="wipe" data-wipe="${s.start}"></div>`).join("") : "";

  writeFileSync(root + v.file, `<!doctype html>
<!-- Generated by scripts/build.mjs from scenes.json. Do not edit. -->
<html lang="en"><head><meta charset="utf-8"><title>${v.title}</title>
<meta name="viewport" content="width=1920, height=1080">
<link rel="stylesheet" href="brand/generated/tokens.css"><link rel="stylesheet" href="brand/brand.css"><link rel="stylesheet" href="before/before.css"></head>
<body>
<div id="root" data-composition-id="${id}" data-width="1920" data-height="1080" data-start="0" data-duration="${v.duration}" data-fps="${v.fps}">
${scenes}
${wipes}
<div class="label ${v.dark ? "dark" : ""}">Unofficial redesign concept · demo data</div>
<audio id="soundtrack" src="audio/out/${id}.wav" data-start="0" data-duration="${v.duration}" data-volume="1"></audio>
</div>
<script>window.__timelines = window.__timelines || {};</script>
<script src="brand/timeline.js"></script>
</body></html>
`);
}

for (const [id, v] of Object.entries(videos)) build(id, v);
const blocking = [...new Set(problems)].filter((p) => !only || p.includes(`(video ${only})`));
if (strict) blocking.forEach((p) => console.error(p));
console.log("Clips needed (minimum length, s):", Object.entries(needed).filter(([n]) => n !== "M99-light").sort().map(([n, d]) => `${n}=${d}`).join(" "));
console.log(`Built ${Object.keys(videos).length} compositions; ${new Set(problems).size} missing or short clips.`);
if (strict && blocking.length) process.exit(1);
