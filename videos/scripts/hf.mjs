// Runs the locally installed HyperFrames CLI with telemetry, update checks and auto-install off.
import { spawnSync } from "node:child_process";
import { fileURLToPath } from "node:url";

const ALLOWED = new Set(["render", "lint", "check", "snapshot", "preview", "doctor", "docs", "browser", "info", "compositions"]);
export const root = fileURLToPath(new URL("..", import.meta.url));
export function hf(args) {
  if (!ALLOWED.has(args[0])) throw new Error(`"${args[0]}" is not allowed here (no sign-in, share, cloud or AI commands).`);
  const env = { ...process.env, DO_NOT_TRACK: "1", HYPERFRAMES_NO_TELEMETRY: "1", HYPERFRAMES_NO_UPDATE_CHECK: "1",
    HYPERFRAMES_NO_AUTO_INSTALL: "1", HYPERFRAMES_NO_OPTIONAL_INSTALL: "1", HYPERFRAMES_SKIP_SKILLS: "1" };
  const bin = `${root}node_modules/hyperframes/bin/hyperframes.mjs`;
  return spawnSync(process.execPath, [bin, ...args], { cwd: root, env, stdio: "inherit" }).status ?? 1;
}
if (process.argv[1] === fileURLToPath(import.meta.url)) process.exit(hf(process.argv.slice(2)));
