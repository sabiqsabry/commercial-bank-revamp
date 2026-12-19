"""The edit: chapters in order, transitions between shots, output.

    python film/film.py                         # renders/combank-concept-film.mp4 (run film/music.py first)
    python film/film.py --stills 3,30,75        # PNG stills only
    python film/film.py --plan                  # print the shot list with timestamps
    python film/film.py --range 20,35 --out x.mp4 --jobs 8

Unofficial redesign concept, demo data.
"""
import argparse, subprocess, sys
from functools import lru_cache
from multiprocessing import Pool
from pathlib import Path

import cv2 as cv
import numpy as np

import engine as E
from engine import W, H, FPS, BEAT, fx
from shots import footer

CUT_LEN = {"slant": 0.9, "cut": 0.0, "none": 0.0}

@lru_cache(None)
def timeline():
    """[(start, shot, transition_in)] plus the total length."""
    import chapters
    items, t = [], 0.0
    for shot, kind in chapters.build():
        items.append((t, shot, kind))
        t += shot.dur
    # chapter spans, for the progress rail
    spans = {}
    for start, shot, _ in items:
        if shot.chapter is not None:
            a, b = spans.get(shot.chapter, (start, start))
            spans[shot.chapter] = (min(a, start), max(b, start + shot.dur))
    for start, shot, _ in items:
        if shot.chapter is not None:
            a, b = spans[shot.chapter]
            shot.c0, shot.clen = (start - a) / (b - a), b - a
    return items, t

def plan():
    """What the score needs to know."""
    import chapters
    items, end = timeline()
    taps, chimes, cuts, sections = [], [], [], []
    for start, shot, kind in items:
        if kind != "none": cuts.append((start, kind))
        taps += [start + t for t in shot.tap_times]
        chimes += [(start + t, k) for t, k in shot.chimes]
        sec = getattr(shot, "section", None)
        if sec and (not sections or sections[-1][1] != sec):
            sections.append((start, sec))
        if getattr(shot, "logo_at", None) is not None:
            logo = start + shot.logo_at
    return {"end": end, "taps": sorted(taps), "chimes": sorted(chimes), "cuts": cuts, "sections": sections, "logo": logo}

@lru_cache(None)
def slant_front():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    return fx.Front(xx + (H - yy) * 0.42)

@lru_cache(None)
def edge_ink():
    p = np.zeros((H, W, 3), np.uint8); p[:] = E.GREEN_D
    return p

def transition(a, b, p):
    """The wipe along the logo's slant, between chapters. Within a chapter the film simply cuts."""
    return slant_front().cut(a, b, E.ease_io(p), softness=.004, width=.006, ink=edge_ink())

def picture(t):
    """The frame without the footer, and the shot that owns it."""
    items, end = timeline()
    i = max(k for k, (s, _, _) in enumerate(items) if s <= t + 1e-9)
    for k in (i, i + 1):
        if 0 < k < len(items):
            edge, shot, kind = items[k]
            d = CUT_LEN[kind]
            if d and edge - d / 2 < t < edge + d / 2:
                a_start, a, _ = items[k - 1]
                p = (t - edge + d / 2) / d
                own = (shot, t - edge) if p >= 0.5 else (a, t - a_start)
                return transition(a.render(t - a_start), shot.render(t - edge), p), own
    start, shot, _ = items[i]
    return shot.render(t - start), (shot, t - start)

def render(t):
    img, (shot, u) = picture(t)
    img = np.ascontiguousarray(img)
    if shot.chapter is not None:
        u = E.clamp(u, 0, shot.dur)
        img = footer(img, shot.chapter, shot.c0 + u / shot.clen, shot.dark_at(u))
    return np.ascontiguousarray(img)

# ------------------------------------------------------------------ output

def clips_used():
    seen = []
    for _, shot, _ in timeline()[0]:
        for c in shot.clips():
            if c not in seen: seen.append(c)
    return seen

def encode_range(job):
    i, a, b, crf, work = job
    cv.setNumThreads(1)
    out = Path(work) / f"part{i:03d}.mp4"
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
                          "-i", "-", "-vf", "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p",
                          "-c:v", "libx264", "-preset", "slow", "-crf", str(crf), "-threads", "2",
                          "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", str(out)],
                         stdin=subprocess.PIPE)
    for n in range(a, b):
        p.stdin.write(render(n / FPS).tobytes())
    p.stdin.close()
    if p.wait(): raise RuntimeError("ffmpeg failed")
    print(f"part {i} done", flush=True)
    return out

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--stills")
    ap.add_argument("--stills-dir", default=str(E.CACHE / "stills"))
    ap.add_argument("--plan", action="store_true")
    ap.add_argument("--range")
    ap.add_argument("--out", default=str(E.VIDEOS / "renders" / "combank-concept-film.mp4"))
    ap.add_argument("--jobs", type=int, default=10)
    ap.add_argument("--crf", type=int, default=18)
    a = ap.parse_args()
    E.CACHE.mkdir(parents=True, exist_ok=True)
    E.font_path()
    items, end = timeline()
    if a.plan:
        for start, shot, kind in items:
            print(f"{int(start // 60)}:{start % 60:05.2f}  {shot.dur:5.2f}s  {kind:6s} {shot.name}")
        print(f"total {end:.2f}s")
        return
    for c in clips_used():
        E.extract_clip(c)
    if a.stills:
        out = Path(a.stills_dir); out.mkdir(parents=True, exist_ok=True)
        for s in a.stills.split(","):
            cv.imwrite(str(out / f"{float(s):07.2f}.png"), cv.cvtColor(render(float(s)), cv.COLOR_RGB2BGR))
        return
    audio = E.VIDEOS / "audio" / "out" / "film.wav"
    if not audio.exists(): sys.exit("Run film/music.py first")
    t0, t1 = (float(x) for x in a.range.split(",")) if a.range else (0.0, end)
    n0, n1, step = int(round(t0 * FPS)), int(round(t1 * FPS)), 300
    work = E.CACHE / "parts"; work.mkdir(exist_ok=True)
    jobs = [(i, s, min(s + step, n1), a.crf, str(work)) for i, s in enumerate(range(n0, n1, step))]
    with Pool(a.jobs) as pool:
        parts = pool.map(encode_range, jobs, chunksize=1)
    lst = work / "parts.txt"
    lst.write_text("".join(f"file '{p}'\n" for p in parts))
    Path(a.out).parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(lst), "-ss", str(t0), "-i", str(audio),
                    "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
                    "-shortest", "-movflags", "+faststart", a.out], check=True)
    for p in parts: p.unlink()
    print(a.out)

if __name__ == "__main__":
    main()
