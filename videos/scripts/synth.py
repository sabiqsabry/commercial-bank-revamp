"""Original music beds and sound effects, synthesised from scratch (no samples, no downloads).

    python3 scripts/synth.py            # everything
    python3 scripts/synth.py a smoke    # only these soundtracks

Writes to audio/out/: sfx/*.wav, bed-<id>.wav (-16 LUFS) and <id>.wav (bed ducked under the cues).
Fixed seeds, so the same code gives the same sound. Scene start times come from scenes.json.
"""
import json, subprocess, sys, wave
from pathlib import Path
import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "audio" / "out"
SR = 48000
VIDEOS = json.loads((ROOT / "scenes.json").read_text())["videos"]

# One bed per concept: tempo, seed, chords (MIDI), pluck density, percussion level.
BEDS = {
    "a": dict(bpm=96, seed=96, chords=[[50,57,62,66],[47,54,59,62],[43,50,55,59],[45,52,57,61]], pluck=0.6, perc=0.5),
    "b": dict(bpm=80, seed=80, chords=[[48,55,60,64],[45,52,57,60],[41,48,53,57],[43,50,55,59]], pluck=0.35, perc=0.15),
    "c": dict(bpm=110, seed=110, chords=[[45,52,57,60],[41,48,53,57],[48,55,60,64],[43,50,55,59]], pluck=0.75, perc=0.7),
}
BEDS["smoke"] = dict(BEDS["a"], seed=7)

def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def t_(sec): return np.arange(int(sec * SR)) / SR

def tone(f, sec, decay, harmonics=(1.0, 0.3, 0.1), attack=0.004):
    t = t_(sec)
    s = sum(a * np.sin(2 * np.pi * f * (i + 1) * t) for i, a in enumerate(harmonics))
    return s * np.minimum(t / attack, 1) * np.exp(-t / decay)

def noise(rng, sec, lo, hi):
    n = int(sec * SR)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    spec[(f < lo) | (f > hi)] = 0
    s = np.fft.irfft(spec, n)
    return s / (np.abs(s).max() + 1e-9)

def add(buf, snd, at, gain=1.0, pan=0.0):
    i = int(at * SR)
    if i >= len(buf): return
    s = snd[: len(buf) - i] * gain
    buf[i:i + len(s), 0] += s * np.sqrt((1 - pan) / 2)
    buf[i:i + len(s), 1] += s * np.sqrt((1 + pan) / 2)

def bed(cfg, sec):
    rng = np.random.default_rng(cfg["seed"])
    beat = 60 / cfg["bpm"]
    bar = beat * 4
    buf = np.zeros((int(sec * SR), 2))
    for b in range(int(sec / bar) + 1):
        chord = cfg["chords"][(b // 2) % 4]
        t = t_(bar + 1.2)
        env = np.clip(np.minimum(t / 0.9, (bar + 1.2 - t) / 1.2), 0, 1)
        for side, detune in ((-0.6, 0.997), (0.6, 1.003)):           # soft pad
            pad = sum(np.sin(2*np.pi*hz(n)*detune*t) + 0.18*np.sin(4*np.pi*hz(n)*detune*t) for n in chord)
            add(buf, pad * env, b * bar, 0.035, side)
        add(buf, tone(hz(chord[0] - 12), bar, 1.4, (1.0, 0.2), 0.03), b * bar, 0.16)   # bass
        for e in range(8):                                            # plucked notes
            if rng.random() < cfg["pluck"]:
                n = chord[rng.integers(1, 4)] + 12 * int(rng.integers(1, 3) if rng.random() < 0.25 else 1)
                add(buf, tone(hz(n), 1.2, 0.28), b*bar + e*beat/2, 0.07, float(rng.uniform(-0.5, 0.5)))
        if b >= 2:                                                    # light percussion after intro
            for k in range(4):
                if k in (0, 2):
                    tt = t_(0.25)
                    kick = np.sin(2*np.pi*(50*tt + 40*0.03*(1 - np.exp(-tt/0.03)))) * np.exp(-tt/0.09)
                    add(buf, kick, b*bar + k*beat, 0.22 * cfg["perc"])
                hat = noise(rng, 0.06, 6000, 14000) * np.exp(-t_(0.06) / 0.012)
                add(buf, hat, b*bar + (k + 0.5)*beat, 0.07 * cfg["perc"], 0.3)
    fi, fo = int(1.5 * SR), int(3 * SR)
    buf[:fi] *= np.linspace(0, 1, fi)[:, None]
    buf[-fo:] *= np.linspace(1, 0, fo)[:, None]
    return buf / np.abs(buf).max() * 0.7

def sfx():
    rng = np.random.default_rng(1)
    def sweep(sec, lo, hi):
        parts = 8
        n = int(sec * SR)
        out = np.zeros(n)
        for i in range(parts):
            f = lo * (hi / lo) ** (i / (parts - 1))
            w = np.exp(-0.5 * ((np.arange(n) / n - (i + 0.5) / parts) / 0.08) ** 2)
            out += noise(rng, sec, f * 0.7, f * 1.4)[:n] * w
        return out * np.sin(np.linspace(0, np.pi, n)) ** 2 * 0.5
    chime = np.zeros(int(1.1 * SR))
    for at, n in ((0.0, 81), (0.13, 88)):
        s = tone(hz(n), 1.1 - at, 0.35, (1.0, 0.2, 0.05))
        chime[int(at*SR):int(at*SR) + len(s)] += s * 0.6
    return {
        "tap": tone(1300, 0.07, 0.012, (1.0, 0.4), 0.001) * 0.6,
        "sheet": sweep(0.35, 300, 1800),
        "swipe": sweep(0.22, 900, 4000),
        "confirm": tone(hz(76), 0.3, 0.07) * 0.7,
        "success": chime,
        "transition": sweep(0.6, 250, 3500),
    }

def write(path, a):
    a = np.clip(a, -1, 1)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2 if a.ndim == 2 else 1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((a * 32767).astype("<i2").tobytes())

def loudnorm(src, dst):
    base = "loudnorm=I=-16:TP=-1.5:LRA=11"
    log = subprocess.run(["ffmpeg", "-hide_banner", "-i", src, "-af", base + ":print_format=json", "-f", "null", "-"],
                         capture_output=True, text=True, check=True).stderr
    m = json.JSONDecoder().raw_decode(log[log.rindex("{"):])[0]
    flt = (f"{base}:linear=true:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
           f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", src, "-af", flt, "-ar", str(SR), "-c:a", "pcm_s16le", dst], check=True)

def main():
    (OUT / "sfx").mkdir(parents=True, exist_ok=True)
    fx = sfx()
    for name, s in fx.items():
        write(OUT / "sfx" / f"{name}.wav", s)
    for vid in sys.argv[1:] or list(VIDEOS):
        v = VIDEOS[vid]
        music = bed(BEDS[vid], v["duration"])
        raw = OUT / f"_{vid}.wav"
        write(raw, music)
        loudnorm(str(raw), str(OUT / f"bed-{vid}.wav"))
        # cues: a transition at every scene start, plus any listed in the scene
        cues = [(s["start"] - 0.25, "transition") for s in v["scenes"][1:]]
        cues += [(s["start"] + at, name) for s in v["scenes"] for at, name in s.get("cues", [])]
        fxbuf, duck = np.zeros_like(music), np.ones(len(music))
        for at, name in cues:
            add(fxbuf, fx[name], max(at, 0), 0.45)
            a, b = max(int((at - 0.05) * SR), 0), min(int((at + len(fx[name]) / SR) * SR), len(duck))
            duck[a:b] = 0.6
        k = int(0.08 * SR)
        duck = np.convolve(np.pad(duck, k, mode="edge"), np.ones(k) / k, mode="same")[k:-k]
        write(raw, music * duck[:, None] + fxbuf)
        loudnorm(str(raw), str(OUT / f"{vid}.wav"))
        raw.unlink()
        print(f"audio/out/{vid}.wav ({v['duration']} s)")

main()
