"""Original score and interface sounds for the film, synthesised here (no samples). Fixed seed.

    python film/music.py       # writes audio/out/film.wav (-15 LUFS, true peak under -1.5 dB)

96 BPM. The section starts, taps and confirmations come from the edit (film.plan()).
"""
import json, subprocess, wave

import numpy as np

import engine as E

SR = 48000
BEAT = E.BEAT
BAR = BEAT * 4
rng = np.random.default_rng(1909)

def hz(n): return 440.0 * 2 ** ((n - 69) / 12)
def t_(s): return np.arange(int(s * SR)) / SR

def add(buf, snd, at, gain=1.0, pan=0.0):
    i = int(at * SR)
    if i < 0: snd, i = snd[-i:], 0
    if i >= len(buf): return
    s = snd[: len(buf) - i] * gain
    buf[i:i + len(s), 0] += s * np.sqrt((1 - pan) / 2)
    buf[i:i + len(s), 1] += s * np.sqrt((1 + pan) / 2)

def band(x, lo, hi):
    n = 1 << int(np.ceil(np.log2(len(x) + 1)))
    spec = np.fft.rfft(x, n)
    f = np.fft.rfftfreq(n, 1 / SR)
    spec *= 1 / (1 + (lo / np.maximum(f, 1))**4) / (1 + (f / hi)**4)
    return np.fft.irfft(spec, n)[:len(x)]

def pad(note, sec, bright, attack=1.3, release=1.6):
    """Three detuned voices with a few harmonics: warm strings."""
    t = t_(sec)
    out = np.zeros_like(t)
    for det in (-0.10, 0.01, 0.09):
        f = hz(note + det)
        vib = 1 + 0.0020 * np.sin(2 * np.pi * (4.4 + det) * t + rng.uniform(0, 6))
        ph = 2 * np.pi * np.cumsum(f * vib) / SR + rng.uniform(0, 6)
        for k in range(1, 9):
            if f * k > 8000: break
            out += np.sin(k * ph) / k * np.exp(-(k - 1) / bright)
    env = np.minimum(t / attack, 1) * np.clip((sec - t) / release, 0, 1)
    return out * env / 3

def felt(note, sec=2.4, soft=1.0):
    """A felted piano: slightly stretched partials, upper ones die first."""
    t = t_(sec)
    f = hz(note)
    s = sum(a * np.sin(2 * np.pi * f * k * (1 + 0.0004 * k * k) * t) * np.exp(-t * (1.5 + 1.25 * k))
            for k, a in zip(range(1, 7), (1, .42, .2, .10, .05, .025)))
    s += 0.04 * band(rng.standard_normal(len(t)), 500, 2400) * np.exp(-t / 0.008)
    return s * np.minimum(t / (0.006 * soft), 1) * np.clip((sec - t) / 0.2, 0, 1)

def pluck(note, sec=0.9):
    """A small glassy pluck (two-operator FM)."""
    t = t_(sec)
    f = hz(note)
    mod = np.sin(2 * np.pi * f * 3.0 * t) * np.exp(-t / 0.05) * 1.4
    return np.sin(2 * np.pi * f * t + mod) * np.exp(-t / 0.22) * np.minimum(t / 0.003, 1)

def bass(note, sec):
    t = t_(sec)
    f = hz(note)
    s = np.sin(2 * np.pi * f * t) + 0.28 * np.sin(4 * np.pi * f * t) * np.exp(-t / 0.3)
    return s * np.minimum(t / 0.012, 1) * np.clip((sec - t) / 0.09, 0, 1) * (0.55 + 0.45 * np.exp(-t / 0.4))

def kick():
    t = t_(0.5)
    f = 48 + 55 * np.exp(-t / 0.028)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.15) * np.minimum(t / 0.003, 1)

def rim():
    t = t_(0.18)
    x = band(rng.standard_normal(len(t)), 1400, 5200)
    return (x / np.abs(x).max() * np.exp(-t / 0.018) + 0.6 * np.sin(2 * np.pi * 820 * t) * np.exp(-t / 0.02))

def shaker(sec=0.09):
    t = t_(sec)
    x = band(rng.standard_normal(len(t)), 6000, 12000)
    return x / np.abs(x).max() * np.minimum(t / 0.012, 1) * np.exp(-t / 0.022)

def boom(sec=2.6):
    t = t_(sec)
    f = 40 + 42 * np.exp(-t / 0.07)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.55)
    s += 0.2 * band(rng.standard_normal(len(t)), 40, 200) * np.exp(-t / 0.18)
    return s * np.minimum(t / 0.004, 1)

def whoosh(sec=1.0, lo=250, hi=3800):
    t = t_(sec)
    x = band(rng.standard_normal(len(t)), lo, hi)
    return x / np.abs(x).max() * np.sin(np.pi * np.clip(t / sec, 0, 1))**3

def riser(sec=2.4):
    t = t_(sec)
    x = band(rng.standard_normal(len(t)), 900, 6500)
    return x / np.abs(x).max() * (t / sec)**3 * np.clip((sec - t) / 0.06, 0, 1)

def tick():
    """A soft wooden tap, for a finger on glass."""
    t = t_(0.09)
    x = band(rng.standard_normal(len(t)), 1800, 6000)
    return (0.5 * x / np.abs(x).max() * np.exp(-t / 0.004)
            + np.sin(2 * np.pi * 1180 * t) * np.exp(-t / 0.014)) * np.minimum(t / 0.001, 1)

def reverb(x, sec=3.0):
    t = t_(sec)
    out = np.zeros_like(x)
    for ch in range(2):
        ir = band(rng.standard_normal(len(t)), 190, 5000) * np.exp(-t / 0.66)
        ir[: int(0.02 * SR)] = 0
        ir /= np.sqrt((ir**2).sum())
        n = 1 << int(np.ceil(np.log2(len(x) + len(ir))))
        out[:, ch] = np.fft.irfft(np.fft.rfft(x[:, ch], n) * np.fft.rfft(ir, n), n)[: len(x)]
    return out

# ------------------------------------------------------------------ arrangement
# chord = [bass, four voices]. D major: warm by day, B minor side of it by evening.
D9, Bm7, G9, A4, Em9, Fsm, G6, Asus = (
    [38, 57, 61, 64, 66], [35, 54, 57, 61, 62], [31, 55, 59, 62, 66], [33, 52, 57, 62, 64],
    [40, 55, 59, 62, 66], [42, 57, 61, 64, 69], [31, 55, 59, 62, 64], [33, 57, 62, 64, 69])

SECTIONS = {  # progression (2 bars each), level, layers
    "open":     ([D9, D9, G9, A4], 0.55, ()),
    "morning":  ([D9, Bm7, G9, A4], 0.75, ("arp",)),
    "paying":   ([D9, Fsm, G9, A4], 0.85, ("arp", "bass", "shake")),
    "cards":    ([Bm7, G9, D9, A4], 0.90, ("arp", "bass", "shake", "kick", "pluck")),
    "desk":     ([G9, A4, Fsm, Bm7], 1.05, ("arp", "bass", "shake", "kick", "rim", "lead", "pluck")),
    "planning": ([Em9, G9, D9, Asus], 0.85, ("arp", "bass", "shake", "lead")),
    "evening":  ([Bm7, G6, Em9, Asus], 0.80, ("slow", "bass")),
    "close":    ([G9, A4, D9, D9], 0.90, ("slow",)),
}
MOTIF = [(0, 4), (1.5, 3), (2, 2), (3.5, 3), (4, 4), (5.5, 2), (6, 1), (7, 2)]  # (beat, voice) over two bars

def score(n, sections, end):
    music, wet = np.zeros((n, 2)), np.zeros((n, 2))
    drums = np.zeros((n, 2))
    for si, (start, name) in enumerate(sections):
        stop = sections[si + 1][0] if si + 1 < len(sections) else end
        prog, level, layers = SECTIONS[name]
        bars = int(np.ceil((stop - start) / BAR - 0.05))
        for b in range(bars):
            at = start + b * BAR
            if at >= stop - 0.3: break
            chord = prog[(b // 2) % len(prog)]
            span = min(BAR * 2, stop - at)
            if b % 2 == 0:
                for k, note in enumerate(chord[1:]):
                    add(wet, pad(note, span + 1.4, 1.6 if name in ("open", "morning", "evening") else 2.2),
                        at - 0.25, 0.036 * level, (-0.7, 0.35, -0.35, 0.7)[k])
                add(music, pad(chord[0], span + 1.2, 1.1), at - 0.1, 0.070 * level)
                if "lead" in layers:
                    for beat, v in MOTIF[::2]:
                        if at + beat * BEAT < stop - 0.2:
                            add(wet, felt(chord[v] + 24, 2.2), at + beat * BEAT, 0.040 * level, 0.35 - 0.2 * v)
                if "slow" in layers:
                    for beat, v in ((0, 2), (2.5, 3), (4, 4), (6.5, 2)):
                        if at + beat * BEAT < stop - 0.2:
                            add(wet, felt(chord[v] + 12, 3.6, 2.0), at + beat * BEAT, 0.085 * level, 0.25 - 0.1 * v)
                if name == "open":
                    for beat, v in ((0, 4), (3, 2), (5, 3)):
                        add(wet, felt(chord[v] + 12, 3.2), at + beat * BEAT, 0.09, 0.2)
            for e in range(8):
                when = at + e * BEAT / 2
                if when >= stop - 0.15: break
                if "arp" in layers:
                    order = (1, 3, 2, 4, 3, 2, 4, 3)
                    if name != "morning" or e % 2 == 0:
                        add(wet, felt(chord[order[e]] + 12, 1.6), when,
                            0.060 * level * (1.0 if e in (0, 3, 6) else 0.6), 0.28 * np.sin(e * 1.3))
                if "pluck" in layers and e in (3, 7):
                    add(wet, pluck(chord[2 if e == 3 else 4] + 24), when, 0.030 * level, -0.45 if e == 3 else 0.45)
                if "shake" in layers:
                    add(drums, shaker(), when, (0.030 if e % 2 else 0.012) * level, 0.3)
                if "bass" in layers and (e in (0, 5) if name != "evening" else e == 0):
                    add(music, bass(chord[0] + (12 if chord[0] < 34 else 0), BEAT * (2.3 if e == 0 else 1.2)),
                        when, 0.10 * level * (1 if e == 0 else 0.6))
                if "kick" in layers and e in (0, 4):
                    add(drums, kick(), when, 0.17 if e == 0 else 0.11)
                if "rim" in layers and e in (2, 6):
                    add(drums, rim(), when, 0.028, -0.15)
    return music, wet, drums

def effects(n, plan):
    fxb, wet = np.zeros((n, 2)), np.zeros((n, 2))
    for at, kind in plan["cuts"]:
        if kind == "slant":
            add(wet, whoosh(1.25, 220, 4200), at - 0.65, 0.085, -0.2)
            add(wet, boom(), at, 0.20)
        else:
            add(wet, whoosh(0.7, 300, 2200), at - 0.35, 0.028, 0.15)
    for start, _ in plan["sections"][1:]:
        add(wet, riser(), start - 2.4, 0.045)
    last = -1
    for at in plan["taps"]:
        if at - last < 0.09: continue
        add(fxb, tick(), at, 0.085 if at - last > 0.5 else 0.055, float(rng.uniform(-0.15, 0.15)))
        last = at
    for at, kind in plan["chimes"]:
        if kind == "success":
            for k, note in enumerate((81, 86, 90)):
                add(wet, felt(note, 2.4), at + 0.11 * k, 0.12 - 0.02 * k, -0.2 + 0.2 * k)
        elif kind == "stop":          # caught, not failed: one low, round note
            for k, note in enumerate((62, 57)):
                add(wet, felt(note, 1.6, 3), at + 0.16 * k, 0.13)
        elif kind == "freeze":
            add(wet, pluck(86, 1.6), at, 0.09, 0.2); add(wet, pluck(81, 1.8), at + 0.09, 0.08, -0.2)
        elif kind == "evening":       # the lights go down
            add(wet, whoosh(2.2, 150, 1600), at - 0.5, 0.10)
            for k, note in enumerate((90, 86, 81, 78, 74)):
                add(wet, pluck(note, 2.0), at + 0.13 * k, 0.055, 0.5 - 0.25 * k)
    end = plan["end"]
    for k, note in enumerate((69, 74, 78, 81)):
        add(wet, felt(note, 4.0), plan["logo"] + 0.35 + k * BEAT, 0.11, -0.3 + 0.2 * k)
    add(wet, boom(), plan["logo"], 0.26)
    for note in (50, 57, 62, 66, 76):
        add(wet, felt(note, 4.8), plan["logo"] + BAR, 0.075)
    return fxb, wet

def main():
    import film
    plan = film.plan()
    end = plan["end"]
    n = int(end * SR)
    out = E.VIDEOS / "audio" / "out"
    out.mkdir(parents=True, exist_ok=True)
    music, mwet, drums = score(n, plan["sections"], end)
    fxb, fwet = effects(n, plan)
    mix = music + mwet * 0.8 + reverb(mwet) * 0.55 + drums + reverb(drums) * 0.12 + fxb + fwet * 0.8 + reverb(fwet) * 0.45
    for ch in range(2):
        mix[:, ch] = band(mix[:, ch], 30, 15000)
    fi, fo = int(0.05 * SR), int(2.4 * SR)
    mix[:fi] *= np.linspace(0, 1, fi)[:, None]
    mix[-fo:] *= np.linspace(1, 0, fo)[:, None]**2
    mix = np.tanh(mix / np.abs(mix).max() * 1.6) / np.tanh(1.6) * 0.8
    raw = out / "film-raw.wav"
    with wave.open(str(raw), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((mix * 32767).astype("<i2").tobytes())
    target = "loudnorm=I=-15:TP=-2.0:LRA=12"
    first = subprocess.run(["ffmpeg", "-hide_banner", "-i", str(raw), "-af", target + ":print_format=json", "-f", "null", "-"],
                           capture_output=True, text=True, check=True).stderr
    m = json.loads(first[first.rindex("{"):first.rindex("}") + 1])
    second = (f"{target}:linear=true:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
              f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", second, "-ar", str(SR), str(out / "film.wav")], check=True)
    raw.unlink()
    print(out / "film.wav")

if __name__ == "__main__":
    main()
