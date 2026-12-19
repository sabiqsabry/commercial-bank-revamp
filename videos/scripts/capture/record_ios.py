#!/usr/bin/env python3
"""Record the iOS clips into videos/footage/.

  record_ios.py <simulator-udid> [--clips M02-light,M03-dark] [--raw DIR]

Runs apps/mobile/integration_test/video_capture_test.dart, records each shot with
`simctl io recordVideo`, then cuts at the magenta marker, converts to constant
60 fps H.264 and writes <clip>.taps.json. Set FLUTTER to use another flutter binary.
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


def finish(name, raw, seconds, taps):
    start = marker_end(raw)
    out = FOOTAGE / f"{name}.mp4"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-vf",
         f"fps=60,trim=start_frame={start},setpts=PTS-STARTPTS,tpad=stop_mode=clone:stop_duration={seconds}",
         "-frames:v", str(round(seconds * 60)), "-an", "-c:v", "libx264", "-crf", "16", "-preset", "slow",
         "-pix_fmt", "yuv420p", "-g", "60", "-movflags", "+faststart", str(out)], check=True)
    (FOOTAGE / f"{name}.taps.json").write_text(json.dumps(taps) + "\n")
    print(f"saved footage/{name}.mp4 ({seconds} s, {len(taps)} taps)", flush=True)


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
        elif "REC:tap" in line:
            x, y, ms = line.split("REC:tap", 1)[1].split()[:3]
            taps.append({"t": round(int(ms) / 1000, 3), "x": float(x), "y": float(y)})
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
