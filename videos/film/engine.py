"""Shared drawing code for the film: easing, type, ground, devices in gentle 3D, footage and taps.

Unofficial redesign concept, demo data. Grown from video D's compositor. Transitions, focus
pulls and the light on success use cinetic-studio's fx (MIT), see vendor/.
"""
import json, math, os, shutil, subprocess, sys
from functools import lru_cache
from pathlib import Path

import cv2 as cv
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont

FILM = Path(__file__).resolve().parent
VIDEOS = FILM.parent
ROOT = VIDEOS.parent
sys.path.insert(0, str(FILM / "vendor"))
import cinetic_fx as fx  # noqa: E402

W, H, FPS = 1920, 1080, 60
BEAT = 60 / 96          # the score is 96 BPM; shot lengths land on beats
CACHE = Path(os.environ.get("FILM_CACHE", VIDEOS / ".cache" / "film"))
FOOT = VIDEOS / "footage"

NAVY = (6, 19, 38)
INK = (11, 31, 51)
MUTED = (84, 101, 119)
MUTED_D = (160, 186, 214)
BLUE = (0, 111, 186)
SKY = (77, 178, 240)
GREEN = (76, 183, 72)
GREEN_D = (111, 208, 107)

# ------------------------------------------------------------------ easing

def clamp(x, a=0.0, b=1.0): return max(a, min(b, x))
def lerp(a, b, t): return a + (b - a) * t
def mixc(a, b, t): return tuple(int(round(lerp(x, y, t))) for x, y in zip(a, b))
def smooth(x):
    x = clamp(x); return x * x * (3 - 2 * x)
def glide(x):
    """Quintic ease in and out: no jolt at either end of a camera move."""
    x = clamp(x); return x * x * x * (x * (x * 6 - 15) + 10)
def ease_io(x):
    x = clamp(x); return 4 * x**3 if x < .5 else 1 - (-2 * x + 2)**3 / 2
def ease_out(x):
    x = clamp(x); return 1 - (1 - x)**4

# ------------------------------------------------------------------ type

def font_path():
    out = CACHE / "inter.ttf"
    if not out.exists():
        CACHE.mkdir(parents=True, exist_ok=True)
        f = TTFont(VIDEOS / "brand" / "fonts" / "inter-latin-wght-normal.woff2")
        f.flavor = None
        tmp = out.with_suffix(f".{os.getpid()}")
        f.save(tmp); os.replace(tmp, out)
    return str(out)

@lru_cache(None)
def font(size, weight):
    f = ImageFont.truetype(font_path(), size)
    f.set_variation_by_axes([weight])
    return f

PAD = 40

@lru_cache(2048)
def text(s, size, weight=500, color=(255, 255, 255), spacing=-0.012):
    """Premultiplied RGBA patch of one line with PAD around it. Baseline box starts at (PAD, PAD)."""
    f = font(size, weight)
    track = spacing * size
    width = sum(f.getlength(c) for c in s) + track * (len(s) - 1)
    im = Image.new("L", (int(width) + PAD * 2 + 4, int(size * 1.4) + PAD * 2), 0)
    d = ImageDraw.Draw(im)
    x = PAD
    for i, c in enumerate(s):
        d.text((x, PAD), c, font=f, fill=255)
        nxt = s[i + 1] if i + 1 < len(s) else ""
        adv = f.getlength(c + nxt) - f.getlength(nxt) if nxt else f.getlength(c)
        x += adv + track
    a = np.asarray(im, np.float32) / 255
    rgba = np.empty(a.shape + (4,), np.uint8)
    for k in range(3): rgba[..., k] = np.rint(a * color[k]).astype(np.uint8)
    rgba[..., 3] = np.rint(a * 255).astype(np.uint8)
    return rgba

def text_w(patch): return patch.shape[1] - PAD * 2 - 4

def put(base, patch, x, y, u=None, t_in=None, t_out=None, align="l", shift=(0, 20), sigma=6, op=1.0):
    """Draw a text patch with its box's left/centre/right at x and top at y.
    It racks into focus at t_in and fades from t_out (u is the current time)."""
    if t_in is not None:
        if u < t_in: return base
        patch = fx.rack(patch, (u - t_in) / 0.6, shift=shift, sigma=sigma)
        op *= smooth((u - t_in) / 0.28)
    if t_out is not None: op *= 1 - smooth((u - t_out) / 0.28)
    if op <= 0.004: return base
    if op < 1: patch = np.rint(patch * op).astype(np.uint8)
    w = text_w(patch)
    ox = x - (w / 2 if align == "c" else w if align == "r" else 0)
    return fx.over(base, patch, (int(round(ox)) - PAD, int(round(y)) - PAD))

# ------------------------------------------------------------------ shapes

@lru_cache(512)
def rrect_mask(w, h, r, scale=3):
    im = Image.new("L", (w * scale, h * scale), 0)
    ImageDraw.Draw(im).rounded_rectangle([0, 0, w * scale - 1, h * scale - 1], r * scale, fill=255)
    return np.asarray(im.resize((w, h), Image.LANCZOS), np.uint8)

def fill(img, x, y, mask, color, op=1.0):
    """Paint `color` through `mask` at (x, y), clipped to the image."""
    h, w = mask.shape
    x, y = int(round(x)), int(round(y))
    x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, img.shape[1]), min(y + h, img.shape[0])
    if x0 >= x1 or y0 >= y1 or op <= 0: return img
    m = mask[y0 - y:y1 - y, x0 - x:x1 - x, None].astype(np.float32) * (op / 255)
    reg = img[y0:y1, x0:x1]
    reg[:] = (reg * (1 - m) + np.float32(color) * m + 0.5).astype(np.uint8)
    return img

def rrect(img, x, y, w, h, r, color, op=1.0):
    return fill(img, x, y, rrect_mask(max(1, int(round(w))), max(1, int(round(h))), int(r)), color, op)

@lru_cache(64)
def slant_mask(w, h, lean):
    im = Image.new("L", ((w + lean) * 4, h * 4), 0)
    ImageDraw.Draw(im).polygon([(lean * 4, 0), ((w + lean) * 4, 0), (w * 4, h * 4), (0, h * 4)], fill=255)
    return np.asarray(im.resize((w + lean, h), Image.LANCZOS), np.uint8)

def slant(img, x, y, w, h, color, op=1.0, lean=None):
    """A parallelogram leaning like the logo's edge."""
    lean = int(round(h * 0.42)) if lean is None else lean
    return fill(img, x, y, slant_mask(max(1, int(round(w))), h, lean), color, op)

# ------------------------------------------------------------------ ground

@lru_cache(None)
def grain():
    return np.random.default_rng(5).uniform(-1.1, 1.1, (H, W, 1)).astype(np.float32)

@lru_cache(8)
def stage_cached(dark, kx, ky):
    yy, xx = np.ogrid[0:H:8, 0:W:8]
    r2 = ((xx - kx * W) / (W * 0.44))**2 + ((yy - ky * H) / (H * 0.64))**2
    k = np.exp(-r2).astype(np.float32)[..., None]
    base, lit = np.float32((4, 12, 25)), np.float32((14, 48, 84))
    if dark < 1:
        lb, ll = np.float32((223, 232, 241)), np.float32((251, 253, 255))
        base, lit = lb + (base - lb) * dark, ll + (lit - ll) * dark
    small = base + (lit - base) * k
    img = cv.resize(small, (W, H), interpolation=cv.INTER_LINEAR) + grain()
    return np.clip(img, 0, 255).astype(np.uint8)

def stage(dark=1.0, kx=0.68, ky=0.44):
    return stage_cached(round(float(dark), 3), round(float(kx), 3), round(float(ky), 3)).copy()

# ------------------------------------------------------------------ footage

@lru_cache(None)
def manifest():
    p = FOOT / "manifest.json"
    return {c["id"]: c for c in json.loads(p.read_text())["clips"]} if p.exists() else {}

def events(clip_id, *types):
    ev = manifest().get(clip_id, {}).get("events", [])
    return [e for e in ev if not types or e["type"] in types]

def duration(clip_id):
    return float(manifest()[clip_id]["duration"])

def extract_clip(clip_id):
    c = manifest()[clip_id]
    src = FOOT / c["file"]
    out = CACHE / "frames" / clip_id
    stamp = out / "stamp.json"
    if not src.exists() and stamp.exists():   # recording removed since: the extracted frames still stand
        print(f"warning: {src.name} is missing; using cached frames", flush=True); return
    sig = [src.stat().st_size, src.stat().st_mtime]
    if stamp.exists() and json.loads(stamp.read_text()) == sig: return
    shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
    subprocess.run(["ffmpeg", "-v", "error", "-i", str(src), "-vf",
                    "scale=in_color_matrix=bt709:in_range=tv,fps=60", "-q:v", "2",
                    "-start_number", "0", str(out / "%05d.jpg")], check=True)
    stamp.write_text(json.dumps(sig))

@lru_cache(40)
def frame_file(path):
    return cv.cvtColor(cv.imread(path), cv.COLOR_BGR2RGB)

@lru_cache(None)
def frame_count(clip_id):
    return len(list((CACHE / "frames" / clip_id).glob("*.jpg")))

def frame(clip_id, sec):
    n = int(clamp(int(sec * FPS + 1e-4), 0, frame_count(clip_id) - 1))
    return frame_file(str(CACHE / "frames" / clip_id / f"{n:05d}.jpg"))

# ------------------------------------------------------------------ devices

class Device:
    """A screen in a plain body. `screen` is the footage size; the plate adds bezel or browser bar."""
    def __init__(self, kind, sw, sh, dark=False):
        self.kind, self.sw, self.sh, self.dark = kind, sw, sh, dark
        if kind == "phone":
            self.bz, self.top, self.r_body, self.r_scr = 26, 26, 190, 166
        elif kind == "tablet":
            self.bz, self.top, self.r_body, self.r_scr = 44, 44, 92, 52
        elif kind == "webphone":      # a phone browser: same body as the phone, no status bar in footage
            self.bz, self.top, self.r_body, self.r_scr = 26, 26, 170, 146
        else:                          # desktop browser window
            self.bz, self.top, self.r_body, self.r_scr = 0, 64, 22, 0
        self.w = sw + self.bz * 2
        self.h = sh + self.top + self.bz

    @property
    def shell(self):
        return _shell(self.kind, self.sw, self.sh, self.dark)

    def plate(self, screen):
        base, body, scr = self.shell
        p = base.copy()
        reg = p[self.top:self.top + self.sh, self.bz:self.bz + self.sw]
        if scr is None:
            reg[:] = screen
        else:
            a = scr[..., None].astype(np.uint16)
            reg[:] = ((screen.astype(np.uint16) * a + reg.astype(np.uint16) * (255 - a) + 127) // 255)
        return np.dstack([p, body])

    def v_of(self, y):
        """Screen fraction y to plate fraction v."""
        return (self.top + y * self.sh) / self.h

    def u_of(self, x):
        return (self.bz + x * self.sw) / self.w

@lru_cache(None)
def _shell(kind, sw, sh, dark):
    d = Device(kind, sw, sh, dark)
    if kind == "web":
        base = np.zeros((d.h, d.w, 3), np.uint8)
        base[:] = (26, 40, 58) if dark else (222, 229, 238)
        im = Image.fromarray(base); g = ImageDraw.Draw(im)
        for i in range(3):
            g.ellipse([28 + i * 34, 23, 46 + i * 34, 41], fill=(98, 116, 138) if dark else (160, 173, 190))
        return np.asarray(im).copy(), rrect_mask(d.w, d.h, d.r_body), None
    body = rrect_mask(d.w, d.h, d.r_body)
    scr = rrect_mask(sw, sh, d.r_scr)
    base = np.zeros((d.h, d.w, 3), np.uint8)
    base[:] = (16, 22, 32)
    inner = np.zeros_like(body)
    inner[5:-5, 5:-5] = rrect_mask(d.w - 10, d.h - 10, d.r_body - 5)
    rim = (body.astype(np.int16) - inner).clip(0, 255)[..., None] / 255.0
    base = (base * (1 - rim) + np.array((112, 132, 156)) * rim).astype(np.uint8)
    return base, body, scr

F = 2600.0

def project(pw, ph, pose):
    """pose = (u, v, px, py, s, yaw, pitch, roll): plate point (u,v) lands on output pixel (px,py)."""
    u, v, px, py, s, yaw, pitch, roll = pose
    cy_, cp, cr = math.radians(yaw), math.radians(pitch), math.radians(roll)
    ry = np.array([[math.cos(cy_), 0, math.sin(cy_)], [0, 1, 0], [-math.sin(cy_), 0, math.cos(cy_)]])
    rx = np.array([[1, 0, 0], [0, math.cos(cp), -math.sin(cp)], [0, math.sin(cp), math.cos(cp)]])
    rz = np.array([[math.cos(cr), -math.sin(cr), 0], [math.sin(cr), math.cos(cr), 0], [0, 0, 1]])
    R = rz @ rx @ ry
    focus = np.array([(u - .5) * pw, (v - .5) * ph, 0.0])
    pts = np.array([[0, 0], [pw, 0], [pw, ph], [0, ph]], float)
    out = []
    for x, y in pts:
        q = R @ ((np.array([x - pw / 2, y - ph / 2, 0.0]) - focus) * s)
        k = F / (F + q[2])
        out.append([px + q[0] * k, py + q[1] * k])
    return np.float32(pts), np.float32(out)

def screen_point(dev, pose, x, y):
    """Where screen fraction (x, y) lands on the output."""
    M = cv.getPerspectiveTransform(*project(dev.w, dev.h, pose))
    return cv.perspectiveTransform(np.float32([[[dev.bz + x * dev.sw, dev.top + y * dev.sh]]]), M)[0, 0]

def warp(plate, pose):
    """Project an RGBA plate onto a transparent 1920x1080 canvas, premultiplied, without aliasing."""
    s = pose[4]
    h, w = plate.shape[:2]
    a = plate[..., 3:].astype(np.uint16)
    pm = plate.copy(); pm[..., :3] = (plate[..., :3].astype(np.uint16) * a + 127) // 255
    if s < 0.8:
        f = max(min(1.0, s * 1.3), 0.08)
        if f < 0.999:
            pm = cv.resize(pm, (max(2, int(w * f)), max(2, int(h * f))), interpolation=cv.INTER_AREA)
    sh, sw = pm.shape[:2]
    src, dst = project(w, h, pose)
    M = cv.getPerspectiveTransform(np.float32(src * [sw / w, sh / h]), dst)
    return cv.warpPerspective(pm, M, (W, H), flags=cv.INTER_CUBIC if s > 0.9 else cv.INTER_LINEAR)

def shadowed(bg, layer, strength=0.45, blur=38, dy=34):
    a = layer[..., 3]
    small = cv.resize(a, (W // 4, H // 4), interpolation=cv.INTER_AREA)
    small = cv.GaussianBlur(small, (0, 0), blur / 4)
    sh = cv.resize(small, (W, H), interpolation=cv.INTER_LINEAR).astype(np.float32) / 255
    sh = np.roll(sh, dy, axis=0); sh[:dy] = 0
    bg = (bg * (1 - sh[..., None] * strength)).astype(np.uint8)
    return fx.over(bg, layer)

def sweep(layer, pos, strength=22, width=150):
    """A narrow slanted reflection crossing the glass, following the slant of the logo."""
    if not -0.3 < pos < 1.3: return layer
    yy, xx = np.ogrid[0:H:4, 0:W:4]
    d = (xx + yy * 0.42) - pos * (W + 460)
    band = np.exp(-(d / width)**2).astype(np.float32)
    band = cv.resize(band, (W, H)) * (layer[..., 3] / 255.0) * strength
    out = layer.copy()
    out[..., :3] = np.minimum(layer[..., :3] + band[..., None] * (1 - layer[..., :3] / 400.0), layer[..., 3:]).astype(np.uint8)
    return out

# ------------------------------------------------------------------ touch indicator

def draw_touch(screen, x, y, strength, press, ripples, unit):
    """Draw a fingertip on screen footage (in place). x, y in pixels; unit = one CSS/pt in pixels."""
    R = 19 * unit
    reach = int(R * 3.6)
    h, w = screen.shape[:2]
    x0, y0 = max(int(x) - reach, 0), max(int(y) - reach, 0)
    x1, y1 = min(int(x) + reach, w), min(int(y) + reach, h)
    if x0 >= x1 or y0 >= y1: return
    roi = screen[y0:y1, x0:x1]
    yy, xx = np.ogrid[y0:y1, x0:x1]
    d = np.sqrt((xx - x)**2 + (yy - y)**2).astype(np.float32)
    out = roi.astype(np.float32)

    def paint(mask, color, op):
        nonlocal out
        m = (mask * op)[..., None]
        out = out * (1 - m) + np.float32(color) * m

    for rp in ripples:  # rp in 0..1 since the press
        rr = R * (1.0 + 2.2 * ease_out(rp))
        ring = np.clip(1 - np.abs(d - rr) / (1.6 * unit), 0, 1)
        paint(ring, SKY, 0.9 * (1 - rp)**1.4)
        paint(np.clip(rr - d, 0, 1), SKY, 0.16 * (1 - rp)**2)
    if strength > 0:
        r = R * (1 - 0.2 * press)
        disc = np.clip(r - d + 0.5, 0, 1)
        halo = np.clip(1 - np.abs(d - r - 2.4 * unit) / (1.2 * unit), 0, 1)
        white = np.clip(1 - np.abs(d - r) / (1.4 * unit), 0, 1)
        paint(np.clip(1 - np.maximum(d - r, 0) / (7 * unit), 0, 1) * (1 - disc), (0, 20, 40), 0.20 * strength)
        paint(disc, (30, 144, 230), (0.34 + 0.22 * press) * strength)
        paint(halo, (0, 80, 150), 0.75 * strength)
        paint(white, (255, 255, 255), 0.95 * strength)
    roi[:] = np.clip(out + 0.5, 0, 255).astype(np.uint8)

def touches(screen, u, taps, unit):
    """taps = [(film_time, x, y)] with x, y as screen fractions, sorted. A finger that glides
    between nearby taps, presses, and leaves a ripple."""
    if not taps: return screen
    h, w = screen.shape[:2]
    ripples, pos, strength, press = [], None, 0.0, 0.0
    for i, (t, x, y, lead) in enumerate(taps):
        busy = i + 1 < len(taps) and taps[i + 1][0] - t < 0.3   # rapid typing: one ripple, not a pile
        if 0 <= u - t < 0.55 and not busy: ripples.append((x, y, (u - t) / 0.55))
        press = max(press, 1 - abs(u - t - 0.02) / 0.12)
        prev = taps[i - 1] if i else None
        chained = prev is not None and t - prev[0] < 1.3 and lead >= 0.45   # never glide across a screen change
        start = prev[0] + 0.2 if chained else t - lead
        if start <= u <= t + 0.05:
            if chained:
                k = glide((u - start) / max(0.12, t - 0.04 - start))
                pos, strength = (lerp(prev[1], x, k), lerp(prev[2], y, k)), 1.0
            else:
                k = glide((u - start) / (lead * 0.84))
                pos, strength = (x + 0.05 * (1 - k), y + 0.035 * (1 - k)), smooth((u - start) / (lead * 0.45))
        nxt = taps[i + 1] if i + 1 < len(taps) else None
        if t + 0.05 < u <= t + 0.2 and nxt and nxt[0] - t < 1.3:
            pos, strength = (x, y), 1.0
        elif t + 0.05 < u < t + 0.4 and not (nxt and nxt[0] - t < 1.3):
            pos, strength = (x, y), 1 - smooth((u - t - 0.14) / 0.24)
    press = max(0.0, press)
    if pos is None and not ripples: return screen
    screen = screen.copy()
    for x, y, rp in ripples:
        draw_touch(screen, x * w, y * h, 0, 0, [rp], unit)
    if pos is not None:
        draw_touch(screen, pos[0] * w, pos[1] * h, strength, press, [], unit)
    return screen
