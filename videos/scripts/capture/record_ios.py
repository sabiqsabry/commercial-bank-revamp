#!/usr/bin/env python3
"""Record the iOS clips into videos/footage/.

  record_ios.py <simulator-udid> [--clips I02-pay-bill,I04-send-amma] [--raw DIR]

Runs apps/mobile/integration_test/video_capture_test.dart, records each shot with
`simctl io recordVideo`, then cuts at the magenta marker, converts to constant
60 fps H.264 writes footage/meta/<clip>.json
and refreshes footage/manifest.json (see manifest.py). Set FLUTTER to use another flutter binary.
"""
import argparse, json, os, signal, subprocess, sys, tempfile, time
from pathlib import Path

VIDEOS = Path(__file__).resolve().parents[2]
MOBILE = VIDEOS.parent / "apps" / "mobile"
FOOTAGE = VIDEOS / "footage"


def marker_end(path):
    """Index (at 60 fps) of the first frame after the magenta marker."""
    data = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(path), "-vf", "fps=60,scale=9:9:flags=area", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
        check=True, capture_output=True).stdout
    size = 9 * 9 * 3
    seen = None
    for i in range(len(data) // size):
        r, g, b = data[i * size + 40 * 3: i * size + 40 * 3 + 3]
        if r > 200 and g < 80 and b > 200:
            seen = i
        elif seen is not None:
            return i
    raise RuntimeError(f"no marker in {path}")


def finish(name, raw, seconds, events):
    start = marker_end(raw)
    out = FOOTAGE / f"{name}.mp4"
    frames = round(seconds * 60)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-vf",
         f"fps=60,trim=start_frame={start},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={seconds}",
         "-frames:v", str(frames), "-an", "-c:v", "libx264", "-crf", "16", "-preset", "medium",
         "-pix_fmt", "yuv420p", "-g", "60", "-movflags", "+faststart", str(out)], check=True)
    (FOOTAGE / "meta").mkdir(exist_ok=True)
    (FOOTAGE / "meta" / f"{name}.json").write_text(json.dumps(
        {"status": "recorded", "duration": round(frames / 60, 3), "events": events}) + "\n")
    subprocess.run([sys.executable, str(Path(__file__).with_name("manifest.py"))], check=True)
    print(f"saved footage/{name}.mp4 ({seconds} s, {len(events)} events)", flush=True)


def event(line):
    kind, ms, x, y, x2, y2, label = line.split("REC:ev", 1)[1].strip().split(" ", 6)
    e = {"t": round(int(ms) / 1000, 3), "type": kind, "label": label}
    if kind in ("tap", "type", "drag"):
        e.update(x=round(float(x) * W), y=round(float(y) * H))
    if kind == "drag":
        e.update(x2=round(float(x2) * W), y2=round(float(y2) * H))
    return e


W, H = 1206, 2622
def main():
    p = argparse.ArgumentParser()
    p.add_argument("udid")
    p.add_argument("--clips", default="")
    p.add_argument("--raw", default=tempfile.mkdtemp(prefix="ios-raw-"))
    a = p.parse_args()
    raw_dir = Path(a.raw)
    raw_dir.mkdir(parents=True, exist_ok=True)
    FOOTAGE.mkdir(exist_ok=True)
    subprocess.run(["xcrun", "simctl", "status_bar", a.udid, "override", "--time", "9:41", "--dataNetwork", "wifi",
                    "--wifiBars", "3", "--cellularBars", "4", "--batteryState", "charged", "--batteryLevel", "100"], check=True)

    cmd = [os.environ.get("FLUTTER", "flutter"), "test", "integration_test/video_capture_test.dart", "-d", a.udid]
    if a.clips:
        cmd.append(f"--dart-define=CLIPS={a.clips}")
    test = subprocess.Popen(cmd, cwd=MOBILE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, bufsize=1)
    recorder, taps, raw = None, [], None
    for line in test.stdout:
        if recorder and ("REC:start" in line or line.rstrip().endswith("[E]")):  # a shot failed
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=60)
            recorder = None
        if "REC:start" in line:
            name = line.split("REC:start", 1)[1].split()[0]
            raw, taps = raw_dir / f"{name}.mov", []
            recorder = subprocess.Popen(["xcrun", "simctl", "io", a.udid, "recordVideo", "--codec=h264", "--force", str(raw)],
                                        stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        elif "REC:ev" in line:
            taps.append(event(line))
        elif "REC:stop" in line:
            name, seconds = line.split("REC:stop", 1)[1].split()[:2]
            time.sleep(0.5)
            recorder.send_signal(signal.SIGINT)
            recorder.wait(timeout=60)
            recorder = None
            try:
                finish(name, raw, float(seconds), taps)
            except Exception as e:  # keep recording the other shots
                print(f"FAILED {name}: {e}", flush=True)
        else:
            print(line, end="", flush=True)
    if recorder:
        recorder.send_signal(signal.SIGINT)
        recorder.wait(timeout=60)
    sys.exit(test.wait())


if __name__ == "__main__":
    main()
