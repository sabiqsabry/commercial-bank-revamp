// npm run render -- <smoke|a|b|c> [--strict] [--draft]
import { spawnSync } from "node:child_process";
import { mkdirSync, rmSync } from "node:fs";
import { hf, root } from "./hf.mjs";

const IDS = { smoke: ["index.html", "smoke"], a: ["compositions/a-product-film.html", "a-product-film"],
  b: ["compositions/b-five-moments.html", "b-five-moments"], c: ["compositions/c-in-the-details.html", "c-in-the-details"] };
const [id, ...flags] = process.argv.slice(2);
if (!IDS[id]) { console.error("Use: npm run render -- <smoke|a|b|c> [--strict] [--draft]"); process.exit(1); }
const run = (cmd, args) => {
  const r = spawnSync(cmd, args, { cwd: root, encoding: "utf8" });
  if (r.status !== 0) { console.error(r.stderr); process.exit(1); }
  return { out: r.stdout, log: r.stderr };
};
const strict = flags.includes("--strict") ? ["--strict", id] : [];
process.stdout.write(run(process.execPath, ["scripts/build.mjs", ...strict]).out);
run("python3", ["scripts/synth.py", id]);

const [composition, name] = IDS[id];
mkdirSync(`${root}renders`, { recursive: true });
const raw = `renders/${name}.raw.mp4`, out = `renders/${name}.mp4`;
if (hf(["render", ".", "-c", composition, "-o", raw, "--video-frame-format", "png",
  "--quality", flags.includes("--draft") ? "draft" : "high"]) !== 0) process.exit(1);

// Two-pass loudness on the finished file: -16 LUFS, true peak -1.5 dB. Video is copied, not re-encoded.
const target = "loudnorm=I=-16:TP=-1.5:LRA=11";
const { log } = run("ffmpeg", ["-hide_banner", "-i", raw, "-af", `${target}:print_format=json`, "-f", "null", "-"]);
const m = JSON.parse(log.slice(log.lastIndexOf("{"), log.lastIndexOf("}") + 1));
run("ffmpeg", ["-y", "-i", raw, "-c:v", "copy", "-af",
  `${target}:linear=true:measured_I=${m.input_i}:measured_TP=${m.input_tp}:measured_LRA=${m.input_lra}:measured_thresh=${m.input_thresh}:offset=${m.target_offset}`,
  "-c:a", "aac", "-b:a", "192k", "-ar", "48000", "-movflags", "+faststart", out]);
rmSync(root + raw);
console.log(`Done: videos/${out}`);
