"""Original score and effects for video D, synthesised here from sine waves and noise (no samples).

    python d/music.py        # writes audio/out/d.wav (-15 LUFS, true peak -1.5 dB)

96 BPM, 32 bars = 80 s. Cuts in render.py sit on this grid (one beat = 0.625 s). Fixed seed.
"""
import json, subprocess, wave
from pathlib import Path
import numpy as np

from render import CUTS, DUR

VIDEOS = Path(__file__).resolve().parent.parent
OUT = VIDEOS / "audio" / "out"
SR = 48000
BEAT = 60 / 96
BAR = BEAT * 4
rng = np.random.default_rng(2619)
N = int(DUR * SR)

def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def t_(s): return np.arange(int(s * SR)) / SR

def add(buf, snd, at, gain=1.0, pan=0.0):
    i = int(at * SR)
    if i < 0: snd, i = snd[-i:], 0
    if i >= N: return
    s = snd[: N - i] * gain
    buf[i:i + len(s), 0] += s * np.sqrt((1 - pan) / 2)
    buf[i:i + len(s), 1] += s * np.sqrt((1 + pan) / 2)

def band(x, lo, hi):
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    spec *= 1 / (1 + (lo / np.maximum(f, 1))**4) / (1 + (f / hi)**4)
    return np.fft.irfft(spec, len(x))

def strings(note, sec, bright):
    t = t_(sec)
    out = np.zeros_like(t)
    for det in (-0.09, 0.0, 0.08):
        f = hz(note + det)
        vib = 1 + 0.0022 * np.sin(2 * np.pi * (4.6 + det) * t + rng.uniform(0, 6))
        ph = 2 * np.pi * np.cumsum(f * vib) / SR + rng.uniform(0, 6)
        for k in range(1, 9):
            if f * k > 9000: break
            out += np.sin(k * ph) / k * np.exp(-(k - 1) / bright)
    env = np.minimum(t / 1.1, 1) * np.clip((sec - t) / 1.3, 0, 1)
    return out * env / 3

def felt(note, sec=2.4):
    """A soft, felted piano: slightly stretched partials, upper ones die first."""
    t = t_(sec)
    f = hz(note)
    s = sum(a * np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) * np.exp(-t * (1.6 + 1.3 * k))
            for k, a in zip(range(1, 7), (1, .45, .22, .12, .06, .03)))
    s += 0.05 * band(rng.standard_normal(len(t)), 500, 2500) * np.exp(-t / 0.008)
    return s * np.minimum(t / 0.006, 1)

def boom(sec=2.6):
    t = t_(sec)
    f = 41 + 45 * np.exp(-t / 0.07)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.55)
    s += 0.25 * band(rng.standard_normal(len(t)), 40, 220) * np.exp(-t / 0.18)
    return s * np.minimum(t / 0.004, 1)

def drum(sec=0.7):
    t = t_(sec)
    f = 62 + 50 * np.exp(-t / 0.025)
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.16)
            + 0.18 * band(rng.standard_normal(len(t)), 120, 900) * np.exp(-t / 0.04)) * np.minimum(t / 0.003, 1)

def whoosh(sec=1.0, lo=250, hi=3800):
    t = t_(sec)
    x = band(rng.standard_normal(len(t)), lo, hi)
    env = np.sin(np.pi * np.clip(t / sec, 0, 1))**3
    return x / np.abs(x).max() * env

def riser(sec=2.4):
    t = t_(sec)
    x = band(rng.standard_normal(len(t)), 900, 7000)
    return x / np.abs(x).max() * (t / sec)**3 * np.clip((sec - t) / 0.06, 0, 1)

def reverb(x, sec=2.8):
    t = t_(sec)
    out = np.zeros_like(x)
    for ch in range(2):
        ir = band(rng.standard_normal(len(t)), 180, 5200) * np.exp(-t / 0.62)
        ir[: int(0.018 * SR)] = 0
        ir /= np.sqrt((ir**2).sum())
        n = 1 << int(np.ceil(np.log2(len(x) + len(ir))))
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch], n) * np.fft.rfft(ir, n), n)[: len(x)]
    return out

# D major, i.e. warm: Dmaj9 / Bm7 / Gmaj7 / Asus
CHORDS = [[38, 57, 61, 64, 66], [35, 54, 57, 62, 66], [31, 55, 59, 62, 66], [33, 52, 57, 62, 64]]

def score():
    music, wet = np.zeros((N, 2)), np.zeros((N, 2))
    # sections by bar: 0 intro, 2 pulse, 6 motion, 18 lift (web), 28 end
    for b in range(32):
        chord = CHORDS[(b // 2) % 4] if b < 28 else CHORDS[0]
        at = b * BAR
        level = 0.55 if b < 2 else 0.8 if b < 6 else 0.9 if b < 18 else 1.15 if b < 28 else 0.9
        if b % 2 == 0 or b >= 28:
            if b < 29 or b == 30:
                length = BAR * (2 if b < 28 else 4 if b == 28 else 2) + 1.3
                for k, n in enumerate(chord[1:]):
                    add(wet, strings(n, length, 1.7 if b < 18 else 2.5), at - 0.2, 0.040 * level, (-0.7, 0.35, -0.35, 0.7)[k])
                add(music, strings(chord[0], length, 1.2), at - 0.1, 0.085 * level)
        if 2 <= b < 28:
            motif = [chord[1], chord[3], chord[2], chord[4], chord[3], chord[2], chord[4], chord[3]]
            for e in range(8):
                if b < 6 and e % 2: continue
                accent = 1.0 if e in (0, 3, 6) else 0.62
                add(wet, felt(motif[e] + 12), at + e * BEAT / 2, 0.075 * accent * level, 0.28 * np.sin(e * 1.3))
            for k in (0, 2):
                add(music, felt(chord[0] + 12, 1.6), at + k * BEAT, 0.09)
        if 6 <= b < 28:
            for beat, g in ((0, 1.0), (1.5, 0.45), (2, 0.7), (3.5, 0.35 if b >= 18 else 0.0)):
                if g: add(music, drum(), at + beat * BEAT, 0.17 * g)
            for e in range(8):
                h = band(rng.standard_normal(int(0.07 * SR)), 6500, 13000) * np.exp(-t_(0.07) / 0.014)
                add(music, h, at + e * BEAT / 2, (0.040 if e % 2 else 0.018) * (1.3 if b >= 18 else 1), 0.35)
        if b >= 18 and b < 28 and b % 2 == 0:
            for k, n in enumerate((chord[3] + 24, chord[4] + 24)):
                add(wet, felt(n, 3.0), at + k * BEAT * 2, 0.05, 0.4 - 0.8 * k)
    # last phrase: three rising notes and a resolved chord
    for k, n in enumerate((69, 74, 78)):
        add(wet, felt(n, 3.5), 72.5 + 0.55 + k * BEAT, 0.14, -0.3 + 0.3 * k)
    for n in (50, 57, 62, 66, 76):
        add(wet, felt(n, 4.5), 75.0, 0.09)
    return music, wet

def effects():
    fx, wet = np.zeros((N, 2)), np.zeros((N, 2))
    for edge, (kind, dur) in CUTS.items():
        big = kind in ("slant", "seam")
        add(wet, whoosh(dur + 0.35, 220, 4800 if big else 2600), edge - (dur + 0.35) / 2, 0.10 if big else 0.07, -0.2)
    for at in (0.0, 15.0, 46.25, 72.5):
        add(wet, boom(), at, 0.40 if at else 0.30)
    for at in (15.0, 46.25, 72.5):
        add(wet, riser(), at - 2.4, 0.075)
    add(wet, whoosh(2.4, 150, 1800), 68.3, 0.14)
    # taps where the recorded app is tapped: (clip, shot start, clip time at start, rate)
    for name, start, first, rate, length in (("M04-dark", 21.25, 0.45, 1.12, 5), ("M03-dark", 15, 0.35, 1.0, 6.25)):
        path = VIDEOS / "footage" / f"{name}.taps.json"
        for tap in json.loads(path.read_text()) if path.exists() else []:
            u = (tap["t"] - first) / rate
            if 0.1 < u < length - 0.1:
                add(fx, felt(93, 0.25), start + u, 0.06)
    # the confirmation chime, when the tick is drawn
    for k, n in enumerate((81, 88)):
        add(wet, felt(n, 2.6), 32.3 + 0.16 * k, 0.20, 0.15)
    add(fx, felt(74, 0.8), 37.5, 0.10)  # card frozen
    return fx, wet

def main():
    OUT.mkdir(parents=True, exist_ok=True)
    music, mwet = score()
    fx, fwet = effects()
    mix = music + mwet * 0.85 + reverb(mwet) * 0.55 + fx + fwet * 0.8 + reverb(fwet) * 0.45
    for ch in range(2):
        mix[:, ch] = band(mix[:, ch], 28, 16000)
    fi, fo = int(0.05 * SR), int(2.2 * SR)
    mix[:fi] *= np.linspace(0, 1, fi)[:, None]
    mix[-fo:] *= np.linspace(1, 0, fo)[:, None]**2
    mix = np.tanh(mix / np.abs(mix).max() * 1.5) / np.tanh(1.5) * 0.8
    raw = OUT / "d-raw.wav"
    with wave.open(str(raw), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((mix * 32767).astype("<i2").tobytes())
    target = "loudnorm=I=-15:TP=-1.8:LRA=12"
    first = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(raw), "-af", target + ":print_format=json", "-f", "null", "-"],
                           capture_output=True, text=True, check=True).stderr
    m = json.loads(first[first.rindex("{"):first.rindex("}") + 1])
    second = (f"{target}:linear=true:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
              f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", second, "-ar", str(SR), str(OUT / "d.wav")], check=True)
    raw.unlink()
    print(OUT / "d.wav")

if __name__ == "__main__":
    main()
