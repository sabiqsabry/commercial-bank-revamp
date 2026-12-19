"""Video D, "Every detail": a cinematic cut of the ComBank Refresh concept (UNOFFICIAL, demo data).

    python d/render.py                     # full render to renders/D.mp4 (run d/music.py first)
    python d/render.py --stills 1.0,8.9    # PNG stills only, for checking

Python compositor (NumPy, OpenCV, Pillow). Transitions, focus pulls and the light on the
success tick use the compositing functions from cinetic-studio (MIT), see vendor/.
"""
import argparse, json, math, os, shutil, subprocess, sys
from functools import lru_cache
from multiprocessing import Pool
from pathlib import Path

import cv2 as cv
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from fontTools.ttLib import TTFont

D = Path(__file__).resolve().parent
VIDEOS = D.parent
ROOT = VIDEOS.parent
sys.path.insert(0, str(D / "vendor"))
import cinetic_fx as fx  # noqa: E402

W, H, FPS, DUR = 1920, 1080, 60, 80.0
CACHE = Path(os.environ.get("D_CACHE", VIDEOS / ".cache" / "d"))
FOOT = VIDEOS / "footage"

NAVY = (6, 19, 38)
INK = (11, 31, 51)
PALE = (244, 247, 250)
PRIMARY = (77, 178, 240)
ACCENT = (111, 208, 107)

# ---------------------------------------------------------------- helpers

def clamp(x, a=0.0, b=1.0): return max(a, min(b, x))
def smooth(x):
    x = clamp(x); return x * x * (3 - 2 * x)
def ease_io(x):
    x = clamp(x); return 4 * x**3 if x < .5 else 1 - (-2 * x + 2)**3 / 2
def ease_out(x):
    x = clamp(x); return 1 - (1 - x)**4
def lerp(a, b, t): return a + (b - a) * t

def keys(t, *kf):
    """kf = (time, value) pairs, value a float or tuple; eased between neighbours."""
    if t <= kf[0][0]: return kf[0][1]
    for (t0, v0), (t1, v1) in zip(kf, kf[1:]):
        if t <= t1:
            u = ease_io((t - t0) / (t1 - t0))
            if isinstance(v0, tuple): return tuple(lerp(a, b, u) for a, b in zip(v0, v1))
            return lerp(v0, v1, u)
    return kf[-1][1]

# ---------------------------------------------------------------- fonts and type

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

@lru_cache(None)
def text(s, size, weight=500, color=(255, 255, 255), spacing=-0.012):
    """Premultiplied RGBA patch of one line, with room around it for focus pulls."""
    f = font(size, weight)
    track = spacing * size
    width = sum(f.getlength(c) for c in s) + track * (len(s) - 1)
    pad = 40
    im = Image.new("L", (int(width) + pad * 2, int(size * 1.4) + pad * 2), 0)
    d = ImageDraw.Draw(im)
    x = pad
    for i, c in enumerate(s):
        # kerned advance: width of the pair minus width of the second glyph
        d.text((x, pad), c, font=f, fill=255)
        nxt = s[i + 1] if i + 1 < len(s) else ""
        adv = f.getlength(c + nxt) - f.getlength(nxt) if nxt else f.getlength(c)
        x += adv + track
    a = np.asarray(im, np.float32) / 255
    rgba = np.empty(a.shape + (4,), np.uint8)
    for k in range(3): rgba[..., k] = np.rint(a * color[k]).astype(np.uint8)
    rgba[..., 3] = np.rint(a * 255).astype(np.uint8)
    return rgba

def put(base, patch, cx, cy, t_in=None, t_out=None, t=0.0, shift=(0, 22), sigma=7):
    """Centre a patch. It racks into focus at t_in and fades away at t_out."""
    if t_in is not None:
        if t < t_in: return base
        patch = fx.rack(patch, (t - t_in) / 0.55, shift=shift, sigma=sigma)
    op = smooth((t - t_in) / 0.25) if t_in is not None else 1.0
    if t_out is not None: op *= 1 - smooth((t - t_out) / 0.3)
    if op <= 0: return base
    if op < 1: patch = np.rint(patch * op).astype(np.uint8)
    return fx.over(base, patch, (int(round(cx - patch.shape[1] / 2)), int(round(cy - patch.shape[0] / 2))))

def title(img, t, lines, cx, cy, size=64, color=(255, 255, 255), t_in=0.3, t_out=None, sub=None, subcolor=None):
    lh = int(size * 1.18)
    y = cy - lh * (len(lines) - 1) / 2
    for i, s in enumerate(lines):
        img = put(img, text(s, size, 600, color, -0.022), cx, y + i * lh, t_in + i * 0.12, t_out, t)
    if sub:
        sc = subcolor or color
        img = put(img, text(sub, 28, 450, sc, 0), cx, y + len(lines) * lh - 6, t_in + 0.45, t_out, t, shift=(0, 12), sigma=4)
    return img

# ---------------------------------------------------------------- footage

USED = {  # clip: (first second, last second) actually read
    "M01-light": (0, 10), "M02-light": (0, 13), "M02-dark": (0, 13), "M03-dark": (0, 8),
    "M04-dark": (0, 8), "M05-dark": (0, 13), "M06-light": (1.5, 9), "M07-light": (0, 7),
    "M10-dark": (0, 6), "M11-dark": (0, 6), "W02-light": (0, 10), "W02-dark": (0, 10), "W04-light": (2, 9),
}

def extract():
    for name, (a, b) in USED.items():
        src = FOOT / f"{name}.mp4"
        out = CACHE / "frames" / name
        stamp = out / "stamp.json"
        sig = [src.stat().st_size, src.stat().st_mtime, a, b]
        if stamp.exists() and json.loads(stamp.read_text()) == sig: continue
        shutil.rmtree(out, ignore_errors=True); out.mkdir(parents=True)
        subprocess.run(["ffmpeg", "-v", "error", "-ss", str(a), "-to", str(b), "-i", str(src),
                        "-vf", "scale=in_color_matrix=bt709:in_range=tv,fps=60", "-q:v", "2",
                        "-start_number", str(int(round(a * FPS))), str(out / "%05d.jpg")], check=True)
        stamp.write_text(json.dumps(sig))

@lru_cache(24)
def frame_file(path):
    return cv.cvtColor(cv.imread(path), cv.COLOR_BGR2RGB)

@lru_cache(None)
def frame_range(name):
    ns = sorted(int(p.stem) for p in (CACHE / "frames" / name).glob("*.jpg"))
    return ns[0], ns[-1]

def clip(name, sec):
    lo, hi = frame_range(name)
    n = int(clamp(int(sec * FPS + 1e-6), lo, hi))
    return frame_file(str(CACHE / "frames" / name / f"{n:05d}.jpg"))

# ---------------------------------------------------------------- devices in 3D

def rrect_mask(w, h, r, scale=2):
    im = Image.new("L", (w * scale, h * scale), 0)
    ImageDraw.Draw(im).rounded_rectangle([0, 0, w * scale - 1, h * scale - 1], r * scale, fill=255)
    return np.asarray(im.resize((w, h), Image.LANCZOS), np.uint8)

PW, PH, BZ = 1206, 2622, 26
PLATE_W, PLATE_H = PW + BZ * 2, PH + BZ * 2

@lru_cache(None)
def phone_shell():
    body = rrect_mask(PLATE_W, PLATE_H, 190)
    scr = rrect_mask(PW, PH, 166)
    base = np.zeros((PLATE_H, PLATE_W, 3), np.uint8)
    base[:] = (16, 22, 32)
    # thin metal rim
    inner = np.zeros_like(body)
    inner[5:-5, 5:-5] = rrect_mask(PLATE_W - 10, PLATE_H - 10, 185)
    rim = (body.astype(np.int16) - inner).clip(0, 255)[..., None] / 255.0
    base = (base * (1 - rim) + np.array((112, 132, 156)) * rim).astype(np.uint8)
    return base, body, scr

def phone_plate(screen):
    base, body, scr = phone_shell()
    p = base.copy()
    reg = p[BZ:BZ + PH, BZ:BZ + PW]
    a = scr[..., None].astype(np.uint16)
    reg[:] = ((screen.astype(np.uint16) * a + reg.astype(np.uint16) * (255 - a) + 127) // 255)
    return np.dstack([p, body])

BAR = 64

@lru_cache(None)
def web_shell(dark):
    w, h = 1920, 1080 + BAR
    base = np.zeros((h, w, 3), np.uint8)
    base[:] = (26, 40, 58) if dark else (226, 232, 240)
    im = Image.fromarray(base); d = ImageDraw.Draw(im)
    for i in range(3):
        d.ellipse([28 + i * 34, 23, 46 + i * 34, 41], fill=(98, 116, 138) if dark else (168, 180, 196))
    return np.asarray(im).copy(), rrect_mask(w, h, 22)

def web_plate(screen, dark):
    base, mask = web_shell(dark)
    p = base.copy(); p[BAR:] = screen
    return np.dstack([p, mask])

F = 2600.0

def project(pw, ph, pose):
    """pose = (u, v, px, py, s, yaw, pitch, roll): plate point (u,v in 0..1) lands on output pixel (px,py)."""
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

def warp(plate, pose):
    """Project an RGBA plate onto a transparent 1920x1080 canvas, premultiplied, without aliasing."""
    s = pose[4]
    h, w = plate.shape[:2]
    a = plate[..., 3:].astype(np.uint16)
    pm = plate.copy(); pm[..., :3] = (plate[..., :3].astype(np.uint16) * a + 127) // 255
    if s < 0.8:  # prefilter before strong minification
        f = max(s * 1.25, 0.08)
        pm = cv.resize(pm, (max(2, int(w * f)), max(2, int(h * f))), interpolation=cv.INTER_AREA)
    sh, sw = pm.shape[:2]
    src, dst = project(w, h, pose)
    M = cv.getPerspectiveTransform(np.float32(src * [sw / w, sh / h]), dst)
    return cv.warpPerspective(pm, M, (W, H), flags=cv.INTER_CUBIC if s > 1 else cv.INTER_LINEAR), dst

def shadowed(bg, layer, strength=0.55, blur=38, dy=34):
    a = layer[..., 3]
    small = cv.resize(a, (W // 4, H // 4), interpolation=cv.INTER_AREA)
    small = cv.GaussianBlur(small, (0, 0), blur / 4)
    sh = cv.resize(small, (W, H), interpolation=cv.INTER_LINEAR).astype(np.float32) / 255
    sh = np.roll(sh, dy, axis=0); sh[:dy] = 0
    bg = (bg * (1 - sh[..., None] * strength)).astype(np.uint8)
    return fx.over(bg, layer)

def sweep(layer, pos, strength=26, width=150):
    """A narrow slanted reflection crossing the glass, following the slant of the logo."""
    if not -0.3 < pos < 1.3: return layer
    yy, xx = np.ogrid[0:H:4, 0:W:4]
    d = (xx + yy * 0.42) - pos * (W + 460)
    band = np.exp(-(d / width)**2).astype(np.float32)
    band = cv.resize(band, (W, H)) * (layer[..., 3] / 255.0) * strength
    out = layer.copy()
    out[..., :3] = np.minimum(layer[..., :3] + band[..., None] * (1 - layer[..., :3] / 400.0), layer[..., 3:]).astype(np.uint8)
    return out

def phone(bg, name, sec, pose, sw=None, blur=0.0, shadow=0.55):
    layer, _ = warp(phone_plate(clip(name, sec)), pose)
    if sw is not None: layer = sweep(layer, sw)
    if blur > 0.3: layer = cv.GaussianBlur(layer, (0, 0), blur)
    return shadowed(bg, layer, shadow) if shadow else fx.over(bg, layer)

def window(bg, name, sec, pose, dark, sw=None, shadow=0.5):
    layer, _ = warp(web_plate(clip(name, sec), dark), pose)
    if sw is not None: layer = sweep(layer, sw, 16, 190)
    return shadowed(bg, layer, shadow)

# ---------------------------------------------------------------- stage

@lru_cache(None)
def grain():
    return np.random.default_rng(5).uniform(-1.1, 1.1, (H, W, 1)).astype(np.float32)

def stage(t, dark=True, kx=0.68, ky=0.42):
    """One soft key light on a navy or paper ground, drifting very slowly."""
    yy, xx = np.ogrid[0:H:8, 0:W:8]
    x0 = (kx + 0.025 * math.sin(t * 0.21)) * W
    y0 = (ky + 0.02 * math.cos(t * 0.17)) * H
    r2 = ((xx - x0) / (W * 0.42))**2 + ((yy - y0) / (H * 0.62))**2
    k = np.exp(-r2).astype(np.float32)[..., None]
    base, lit = (np.float32((4, 12, 25)), np.float32((13, 46, 82))) if dark else (np.float32((222, 231, 240)), np.float32((251, 253, 255)))
    small = base + (lit - base) * k
    img = cv.resize(small, (W, H), interpolation=cv.INTER_LINEAR) + grain()
    return np.clip(img, 0, 255).astype(np.uint8)

def letterbox(img, amount):
    bar = int(round(138 * amount))
    if bar > 0:
        img[:bar] = 0; img[-bar:] = 0
    return img

LX = 500  # the one place to read, left of the device

# ---------------------------------------------------------------- scenes (t = seconds from video start)

def s_open(t):
    img = stage(t, True, 0.7, 0.4)
    sec = 1.0 + t * 1.0
    # macro on the balance, then pull back to the whole device
    pose = keys(t,
                (0.0, (.5, .252, 990, 540, 1.62, -20, 5, -3)),
                (2.3, (.5, .252, 960, 540, 1.36, -11, 3, -1.5)),
                (4.4, (.5, .50, 1345, 548, .345, -22, 4, 1.5)),
                (6.25, (.5, .50, 1335, 545, .358, -15, 3, 1)))
    img = phone(img, "M02-dark", sec, pose, sw=(t - 0.9) / 1.9, blur=14 * (1 - ease_out(t / 1.5)))
    img = title(img, t, ["Know where", "you stand."], LX + 20, 520, 78, t_in=3.6,
                sub="A redesign concept for ComBank Digital", subcolor=(160, 186, 214))
    img = letterbox(img, 1 - ease_io((t - 2.3) / 1.6))
    return (img * smooth(t / 0.7)).astype(np.uint8)

def s_arrive(t):  # 6.25 - 11.25  splash capsule and onboarding
    u = t - 6.25
    img = stage(t, False, 0.66, 0.45)
    pose = keys(u, (0, (.5, .48, 1330, 540, .50, 0, 0, 0)),
                (1.4, (.5, .50, 1320, 548, .352, 17, 3, -1)),
                (5.4, (.5, .50, 1310, 545, .368, 9, 2, 0)))
    img = phone(img, "M01-light", 0.25 + u * 1.05, pose, sw=(u - 0.8) / 2.2, shadow=0.28)
    return title(img, u, ["A calmer", "way in."], LX, 540, 74, INK, t_in=0.9)

def s_signin(t):  # 11.25 - 15
    u = t - 11.25
    img = stage(t, False, 0.64, 0.5)
    pose = keys(u, (0, (.5, .56, 1280, 560, .56, -9, 2, 0)),
                (1.3, (.5, .56, 1290, 550, .53, -13, 2, 0)),
                (3.0, (.5, .50, 1330, 545, .36, -16, 3, 1)),
                (4.2, (.5, .50, 1330, 545, .368, -12, 3, 1)))
    img = phone(img, "M01-light", 6.1 + u, pose, shadow=0.28)
    return title(img, u, ["Sign in,", "then you are home."], LX, 520, 64, INK, t_in=0.35,
                 sub="Face ID is simulated in this prototype", subcolor=(91, 107, 124))

def s_dock(t):  # 15 - 21.25
    u = t - 15
    img = stage(t, True, 0.66, 0.6)
    pose = keys(u, (0, (.5, .50, 1330, 545, .37, -14, 2, 0)),
                (1.3, (.5, .775, 1400, 640, .84, -18, 14, -2)),
                (4.6, (.5, .79, 1400, 640, .88, 10, 12, 2)),
                (6.4, (.5, .60, 1320, 570, .55, 16, 5, 1)))
    img = phone(img, "M03-dark", 0.35 + u * 1.0, pose, sw=(u - 2.2) / 2.0)
    return title(img, u, ["Everyday actions,", "one tap away."], LX - 50, 500, 66, t_in=0.55)

def s_amount(t):  # 21.25 - 26.25
    u = t - 21.25
    img = stage(t, True, 0.7, 0.5)
    pose = keys(u, (0, (.5, .50, 1320, 560, .52, 20, 4, 1)),
                (1.2, (.5, .66, 1310, 560, .66, 12, 8, 0)),
                (3.1, (.5, .66, 1310, 555, .69, 3, 8, 0)),
                (4.2, (.5, .50, 1320, 545, .37, -12, 3, 0)),
                (5.4, (.5, .50, 1320, 545, .38, -8, 2, 0)))
    img = phone(img, "M04-dark", 0.45 + u * 1.12, pose)
    return title(img, u, ["Send money", "without the maze."], LX - 10, 540, 66, t_in=0.4)

def s_review(t):  # 26.25 - 31.25
    u = t - 26.25
    img = stage(t, True, 0.66, 0.45)
    pose = keys(u, (0, (.5, .37, 1390, 540, .78, -15, 4, -1)),
                (2.3, (.5, .44, 1390, 540, .84, -6, 2, 0)),
                (3.4, (.5, .42, 1320, 540, .50, 11, 3, 0)),
                (5.3, (.5, .40, 1320, 540, .54, 7, 3, 0)))
    sec = keys(u, (0, 0.4), (2.6, 2.4)) if u < 2.6 else 2.4 + (u - 2.6) * 1.0
    img = phone(img, "M05-dark", sec, pose, sw=(u - 0.3) / 2.2)
    return title(img, u, ["See the fee", "before you send."], LX - 40, 540, 68, t_in=0.35,
                 sub="Illustrative fees", subcolor=(160, 186, 214))

def s_sent(t):  # 31.25 - 36.25
    u = t - 31.25
    img = stage(t, True, 0.7, 0.35)
    pose = keys(u, (0, (.5, .22, 1310, 470, .80, 9, -3, 0)),
                (2.0, (.5, .26, 1310, 500, .70, 2, 0, 0)),
                (3.8, (.5, .50, 1320, 545, .37, -15, 3, 1)),
                (5.4, (.5, .50, 1320, 545, .38, -11, 3, 1)))
    sec = 5.55 + u * 1.0   # the tick is drawn at about 6.6 s of the clip
    img = phone(img, "M05-dark", sec, pose)
    if 0.95 < u < 2.5:  # light where the confirmation lands, on the tick itself
        M = cv.getPerspectiveTransform(*project(PLATE_W, PLATE_H, pose))
        c = cv.perspectiveTransform(np.float32([[[PLATE_W * .5, BZ + PH * .153]]]), M)[0, 0]
        m = np.zeros((H, W), np.float32)
        cv.circle(m, (int(c[0]), int(c[1])), int(95 * pose[4]), 1.0, -1, cv.LINE_AA)
        g = smooth((u - 0.95) / 0.2) * (1 - smooth((u - 1.35) / 1.0))
        img = fx.spill(img, m, ACCENT, radius=150, gain=0.55 * g) if g > 0.01 else img
    return title(img, u, ["Sent, once it", "is confirmed."], LX, 520, 68, t_in=0.8,
                 sub="Illustrative. Demo data, no real payment", subcolor=(160, 186, 214))

def s_card(t):  # 36.25 - 41.25
    u = t - 36.25
    img = stage(t, False, 0.66, 0.35)
    pose = keys(u, (0, (.5, .275, 1430, 520, .98, -24, 10, -4)),
                (2.6, (.5, .275, 1420, 520, .86, -8, 6, -1)),
                (4.2, (.5, .47, 1320, 540, .40, 13, 3, 1)),
                (5.4, (.5, .47, 1320, 540, .41, 9, 3, 1)))
    img = phone(img, "M07-light", 0.55 + u * 1.15, pose, sw=(u - 2.0) / 2.0, shadow=0.3)
    return title(img, u, ["Freeze a card", "yourself."], LX - 50, 540, 70, INK, t_in=0.35,
                 sub="Illustrative", subcolor=(91, 107, 124))

def s_find(t):  # 41.25 - 46.25
    u = t - 41.25
    img = stage(t, False, 0.62, 0.5)
    pose = keys(u, (0, (.5, .34, 1300, 500, .66, 14, 4, 1)),
                (2.4, (.5, .38, 1300, 510, .70, 4, 3, 0)),
                (4.0, (.5, .50, 1320, 545, .38, -13, 3, -1)),
                (5.4, (.5, .50, 1320, 545, .39, -9, 3, -1)))
    img = phone(img, "M06-light", 3.0 + u * 0.82, pose, shadow=0.3)
    return title(img, u, ["Find a payment", "by name."], LX - 20, 540, 68, INK, t_in=0.35)

def s_web(t):  # 46.25 - 51.25
    u = t - 46.25
    img = stage(t, True, 0.5, 0.45)
    pose = keys(u, (0, (.30, .30, 760, 500, 1.20, 22, 8, -3)),
                (1.9, (.5, .5, 960, 630, .76, 12, 8, -1)),
                (5.4, (.5, .5, 960, 625, .80, -8, 6, 1)))
    img = window(img, "W02-dark", 0.7 + u * 1.15, pose, True, sw=(u - 1.4) / 2.2)
    return title(img, u, ["The same care on the web."], 960, 120, 60, t_in=1.2)

def s_webpay(t):  # 51.25 - 55.625
    u = t - 51.25
    img = stage(t, False, 0.5, 0.45)
    pose = keys(u, (0, (.54, .36, 960, 560, 1.02, -10, 4, 0)),
                (1.8, (.54, .40, 960, 570, .98, -4, 3, 0)),
                (3.2, (.5, .5, 960, 625, .70, 7, 6, 0)),
                (4.8, (.5, .5, 960, 620, .715, 4, 5, 0)))
    img = window(img, "W04-light", 4.0 + u * 1.05, pose, False, shadow=0.28)
    if u > 2.4:
        img = title(img, u, ["Review, authorise, done."], 960, 116, 60, INK, t_in=2.55,
                    sub="Illustrative", subcolor=(91, 107, 124))
    return img

def s_theme(t):  # 55.625 - 60
    u = t - 55.625
    mix = ease_io((u - 1.5) / 1.3)
    plates = []
    for dark in (False, True):
        mode = "dark" if dark else "light"
        img = stage(t, dark, 0.6, 0.5)
        drift = u / 4.4
        img = window(img, f"W02-{mode}", 2.0 + u, (.5, .5, 760 + 30 * drift, 590, .60 + .02 * drift, 15 - 5 * drift, 4, 0), dark, shadow=0.45 if dark else 0.25)
        img = phone(img, f"M02-{mode}", 1.2 + u, (.5, .5, 1505 - 20 * drift, 610, .322 + .008 * drift, -17 + 6 * drift, 3, 1), shadow=0.55 if dark else 0.3)
        plates.append(img)
    img = fx.bands(plates[0], plates[1], mix, cuts=list(range(135, H, 135)),
                   order=[0, .5, .2, .8, .35, 1, .6, .9], lag=.45, blur=60, direction=[1, -1] * 4)
    col = (255, 255, 255) if u > 2.15 else INK
    return title(img, u, ["Light and dark, each designed."], 960, 130, 60, col, t_in=0.35) if not 1.75 < u < 2.55 else img

def s_insights(t):  # 60 - 63.75
    u = t - 60
    img = stage(t, True, 0.68, 0.55)
    pose = keys(u, (0, (.5, .62, 1300, 560, .74, -18, 12, -3)),
                (2.6, (.5, .55, 1300, 540, .62, -4, 7, -1)),
                (4.2, (.5, .50, 1320, 545, .39, 12, 3, 0)))
    img = phone(img, "M10-dark", 1.0 + u * 1.2, pose, sw=(u - 0.7) / 2.0)
    return title(img, u, ["See where", "it goes."], LX, 540, 74, t_in=0.3)

def s_larger(t):  # 63.75 - 68.125
    u = t - 63.75
    img = stage(t, True, 0.66, 0.45)
    pose = keys(u, (0, (.5, .46, 1310, 540, .60, 16, 4, 1)),
                (1.6, (.5, .48, 1310, 540, .56, 9, 3, 0)),
                (3.0, (.5, .50, 1320, 545, .385, -10, 3, 0)),
                (4.6, (.5, .50, 1320, 545, .395, -7, 3, 0)))
    img = phone(img, "M11-dark", 0.4 + u * 1.1, pose)
    return title(img, u, ["Larger text,", "when you want it."], LX - 10, 540, 68, t_in=0.35)

WALL = [("M02-light", 2.0), ("M05-dark", 9.0), ("M07-light", 0.5), ("M10-dark", 2.0), ("M06-light", 3.2),
        ("M03-dark", 2.0), ("M11-dark", 4.0), ("M04-dark", 6.0), ("M01-light", 7.0), ("M02-dark", 2.0)]

@lru_cache(None)
def card(i):
    name, sec = WALL[i % len(WALL)]
    p = phone_plate(clip(name, sec))
    p = cv.resize(p, (246, 535), interpolation=cv.INTER_AREA)
    a = p[..., 3:].astype(np.uint16)
    p[..., :3] = (p[..., :3].astype(np.uint16) * a + 127) // 255
    return np.ascontiguousarray(p)

def s_wall(t):  # 68.125 - 72.5  many screens pass, one line holds still
    u = t - 68.125
    img = stage(t, True, 0.5, 0.5)
    # accelerate, then brake
    travel = 260 * u + 900 * smooth(u / 3.2)
    for row, (yy, speed, sc, d, blur) in enumerate([(170, .55, .74, -1, 3.0), (910, .75, .86, 1, 1.6), (540, 1.0, 1.0, -1, 0.0)]):
        if row == 2: break
        for k in range(14):
            x = ((k * 300 + d * travel * speed) % 4200) - 1140
            vel = (260 + 900 * 6 * clamp(u / 3.2) * (1 - clamp(u / 3.2)) / 3.2) * speed * d / FPS
            img = fx.stamp(img, card((k + row * 4) % len(WALL)), (x, yy), scale=sc, angle=-5, opacity=.92, travel=(vel, 0), sigma=blur * .5)
    shade = np.ones((H, 1, 1), np.float32)
    y = np.arange(H, dtype=np.float32)
    shade[:, 0, 0] = 1 - 0.86 * np.exp(-((y - 540) / 150)**4)
    img = (img * shade).astype(np.uint8)
    return title(img, u, ["One concept, phone and web."], 960, 540, 66, t_in=0.5)

@lru_cache(None)
def logo():
    im = Image.open(ROOT / "docs/research/brand-assets/commercial-bank-logo-1280.png").convert("RGBA")
    im = im.resize((440, round(440 * im.height / im.width)), Image.LANCZOS)
    a = np.asarray(im).copy()
    k = a[..., 3:].astype(np.uint16)
    a[..., :3] = (a[..., :3].astype(np.uint16) * k + 127) // 255
    return a

def s_end(t):  # 72.5 - 80
    u = t - 72.5
    img = stage(72.5 + min(u, 4.0), True, 0.5, 0.42)
    img = put(img, logo(), 960, 250, 0.25, None, u, shift=(0, 18), sigma=5)
    img = put(img, text("ComBank Refresh", 96, 650, (255, 255, 255), -0.025), 960, 450, 0.55, None, u)
    img = put(img, text("A calm, clear, exact redesign concept", 34, 450, (160, 186, 214), 0), 960, 548, 0.9, None, u, shift=(0, 12), sigma=4)
    rule = ease_out((u - 1.2) / 0.9)
    if rule > 0:
        x0, x1 = int(960 - 210 * rule), int(960 + 210 * rule)
        img[640:643, x0:x1] = ACCENT
    img = put(img, text("Developed by NOVUSIAN", 46, 600, (255, 255, 255), 0), 960, 735, 1.5, None, u)
    img = put(img, text("Unofficial redesign concept · demo data", 30, 550, (255, 255, 255), 0), 960, 862, 2.0, None, u, shift=(0, 10), sigma=3)
    img = put(img, text("Not made, approved or endorsed by Commercial Bank of Ceylon PLC. Logo is the bank's trademark.", 24, 430, (150, 172, 198), 0),
              960, 912, 2.2, None, u, shift=(0, 8), sigma=3)
    return (img * (1 - smooth((u - 7.0) / 0.5))).astype(np.uint8)

# ---------------------------------------------------------------- edit and transitions

SCENES = [(0, s_open), (6.25, s_arrive), (11.25, s_signin), (15, s_dock), (21.25, s_amount), (26.25, s_review),
          (31.25, s_sent), (36.25, s_card), (41.25, s_find), (46.25, s_web), (51.25, s_webpay),
          (55.625, s_theme), (60, s_insights), (63.75, s_larger), (68.125, s_wall), (72.5, s_end)]

# boundary -> (kind, duration). Boundaries fall on beats of the 96 BPM score (0.625 s).
CUTS = {6.25: ("slant", .9), 11.25: ("push", .5), 15: ("slant", .8), 21.25: ("push", .55), 26.25: ("bands", .65),
        31.25: ("focus", .5), 36.25: ("slant", .8), 41.25: ("push", .55), 46.25: ("seam", .8), 51.25: ("bands", .7),
        55.625: ("coarse", .55), 60: ("slant", .8), 63.75: ("push", .55), 68.125: ("coarse", .55), 72.5: ("seam", .9)}

@lru_cache(None)
def slant_front():
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    return fx.Front(xx + (H - yy) * 0.42)

@lru_cache(None)
def edge_ink():
    p = np.zeros((H, W, 3), np.uint8); p[:] = ACCENT
    return p

def transition(kind, a, b, p):
    if kind == "slant":
        return slant_front().cut(a, b, ease_io(p), softness=.004, width=.006, ink=edge_ink())
    if kind == "push":
        return fx.bands(a, b, ease_io(p), cuts=[], lag=0, blur=90, direction=-1)
    if kind == "bands":
        return fx.bands(a, b, p, cuts=[216, 432, 648, 864], order=[.5, .15, 0, .3, .7], lag=.35, blur=80, direction=[-1, 1, -1, 1, -1])
    if kind == "seam":
        return fx.split(a, b, ease_io(p), axis="y", pivot=.5, bend=.2, roll=.3)
    if kind == "coarse":
        return fx.coarse_cut(a, b, p, cell=48)
    if kind == "focus":
        s = 16 * math.sin(math.pi * p)
        src = a if p < .5 else b
        return cv.GaussianBlur(src, (0, 0), s) if s > .3 else src
    raise ValueError(kind)

def scene_at(t):
    idx = max(i for i, (s, _) in enumerate(SCENES) if s <= t + 1e-9)
    return idx

def chip(img):
    """The unofficial-concept label, in one fixed corner of every frame."""
    patch = text("Unofficial redesign concept · demo data", 20, 550, (255, 255, 255), 0)
    tw = patch.shape[1] - 80
    x1, y0 = W - 36, H - 64
    x0 = x1 - tw - 36
    reg = img[y0:y0 + 40, x0:x1]
    m = rrect_mask(x1 - x0, 40, 20).astype(np.float32)[..., None] / 255 * 0.78
    reg[:] = (reg * (1 - m) + np.float32((9, 24, 44)) * m).astype(np.uint8)
    return fx.over(img, patch, (x0 + 18 - 40, y0 + 7 - 40))

def render(t):
    for edge, (kind, dur) in CUTS.items():
        start = edge - dur / 2
        if start < t < start + dur:
            i = next(i for i, (s, _) in enumerate(SCENES) if s == edge)
            img = transition(kind, SCENES[i - 1][1](t), SCENES[i][1](t), (t - start) / dur)
            break
    else:
        img = SCENES[scene_at(t)][1](t)
    img = np.ascontiguousarray(img)
    return img if t >= 74.5 else chip(img)  # the end card carries the label in large type

# ---------------------------------------------------------------- output

def encode_range(job):
    i, a, b, crf = job
    cv.setNumThreads(1)
    out = CACHE / f"part{i:03d}.mp4"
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
    ap.add_argument("--out", default=str(VIDEOS / "renders" / "D.mp4"))
    ap.add_argument("--stills-dir", default=str(CACHE / "stills"))
    ap.add_argument("--jobs", type=int, default=8)
    ap.add_argument("--crf", type=int, default=18)
    a = ap.parse_args()
    CACHE.mkdir(parents=True, exist_ok=True)
    font_path(); extract()
    if a.stills:
        out = Path(a.stills_dir); out.mkdir(parents=True, exist_ok=True)
        for s in a.stills.split(","):
            cv.imwrite(str(out / f"{float(s):07.3f}.png"), cv.cvtColor(render(float(s)), cv.COLOR_RGB2BGR))
        return
    audio = VIDEOS / "audio" / "out" / "d.wav"
    if not audio.exists(): sys.exit("Run d/music.py first")
    n = int(DUR * FPS); step = 240
    jobs = [(i, s, min(s + step, n), a.crf) for i, s in enumerate(range(0, n, step))]
    with Pool(a.jobs) as pool:
        parts = pool.map(encode_range, jobs, chunksize=1)
    lst = CACHE / "parts.txt"
    lst.write_text("".join(f"file '{p}'\n" for p in parts))
    Path(a.out).parent.mkdir(exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-safe", "0", "-i", str(lst), "-i", str(audio),
                    "-map", "0:v", "-map", "1:a", "-c:v", "copy", "-c:a", "aac", "-b:a", "256k", "-ar", "48000",
                    "-shortest", "-movflags", "+faststart", a.out], check=True)
    for p in parts: p.unlink()
    print(a.out)

if __name__ == "__main__":
    main()
