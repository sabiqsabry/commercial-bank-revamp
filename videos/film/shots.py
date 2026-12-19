"""Shot types: a phone or browser window showing real footage, a virtual camera that eases to
the control being used, and the text around it (never over the screen)."""
import math
from functools import lru_cache

import cv2 as cv
import numpy as np

import engine as E
from engine import W, H, FPS, BEAT, fx

PACE = 1.80   # one dial for the whole film
CHAPTERS = ["Morning", "Paying", "Cards", "At the desk", "Planning", "Evening"]

# ------------------------------------------------------------------ time

class TimeMap:
    """Film seconds -> clip seconds, from ('p', a, b, speed) and ('h', clip_t, secs) segments.
    Speed changes are eased, so ramps through typing and waiting do not jerk."""
    RATE = 120

    def __init__(self, segs, tail=0.0):
        ts, cs = [0.0], [segs[0][1]]
        jumps = []
        for seg in segs:
            if seg[0] == "p":
                _, a, b, sp = seg
                d = (b - a) / sp
            else:
                _, a, d = seg
                b = a
            if abs(a - cs[-1]) > 0.05:
                jumps.append(ts[-1])
                ts.append(ts[-1] + 1e-4); cs.append(a)
            ts.append(ts[-1] + d); cs.append(b)
        if tail > 0:
            ts.append(ts[-1] + tail); cs.append(cs[-1])
        self.dur = ts[-1]
        grid = np.arange(0, self.dur + 1 / self.RATE, 1 / self.RATE)
        val = np.interp(grid, ts, cs)
        k = 25  # about 0.2 s
        pieces, last = [], 0
        for j in [*[int(j * self.RATE) + 1 for j in jumps], len(val)]:
            seg = val[last:j]
            if len(seg) > 2:
                pad = np.pad(seg, k // 2, mode="reflect", reflect_type="odd")
                seg = np.convolve(pad, np.ones(k) / k, "valid")[:len(seg)]
            pieces.append(seg); last = j
        self.grid, self.val = grid, np.concatenate(pieces)[:len(grid)]
        self.raw_t, self.raw_c = ts, cs

    def clip(self, u):
        return float(np.interp(u, self.grid, self.val))

    def speed(self, u):
        return (self.clip(u + 0.04) - self.clip(u - 0.04)) / 0.08

    def later(self, c):
        """Like film(), but a skipped clip time gives the next moment the edit does show."""
        t = self.film(c)
        if t is None: t = next((t for t, v in zip(self.raw_t, self.raw_c) if v >= c), self.dur)
        return t

    def film(self, c):
        """First film time at which the clip reaches c (None if it is skipped)."""
        t, v = self.raw_t, self.raw_c
        if abs(v[0] - c) < 1e-3: return 0.0
        for i in range(1, len(t)):
            lo, hi = v[i - 1], v[i]
            if lo - 1e-6 <= c <= hi + 1e-6 and hi - lo > 1e-6 and t[i] - t[i - 1] > 2e-4:
                return t[i - 1] + (c - lo) / (hi - lo) * (t[i] - t[i - 1])
        return None

def hold_at(segs, c, secs):
    """Freeze the footage at clip time c (inside a played or held segment) for secs."""
    out, done = [], False
    for g in segs:
        if not done and g[0] == "h" and abs(g[1] - c) < 0.02:
            out.append(("h", g[1], g[2] + secs)); done = True
        elif not done and g[0] == "p" and g[1] - 1e-6 <= c <= g[2] + 1e-6:
            _, a, b, sp = g
            if c - a > 0.02: out.append(("p", a, c, sp))
            out.append(("h", c if c - a > 0.02 else a, secs))
            if b - c > 0.02: out.append(("p", c if c - a > 0.02 else a, b, sp))
            done = True
        else:
            out.append(g)
    return out

CALL_MIN = 2.1   # a lifted part stays long enough to read

def give_time(segs, calls, tail):
    for a, b, *_ in calls:
        if isinstance(a, tuple): continue
        tm = TimeMap(segs, tail)
        t0 = tm.film(a)
        if t0 is None: continue
        t1 = tm.dur if isinstance(b, tuple) else tm.later(b)
        need = CALL_MIN - (t1 - t0)
        if need <= 0.05: continue
        c = segs[-1][2] if segs[-1][0] == "p" else segs[-1][1]
        if isinstance(b, tuple): tail += need
        else:  # freeze at the last moment inside the window that the edit actually shows
            ends = [min(g[2] if g[0] == "p" else g[1], b - 0.08) for g in segs if g[1] <= b - 0.08]
            if ends and max(ends) >= a: segs = hold_at(segs, max(ends), need)
    return segs, tail

def to_beats(sec, beats=1):
    step = BEAT * beats
    return math.ceil(sec / step - 0.02) * step

# ------------------------------------------------------------------ text furniture

def ink(dark): return E.mixc(E.INK, (255, 255, 255), dark)
def muted(dark): return E.mixc(E.MUTED, E.MUTED_D, dark)
def accent(dark): return E.mixc(E.BLUE, E.SKY, dark)

def chip_label(img, x, y, dark):
    """The honesty label, on every frame."""
    p = E.text("Unofficial redesign concept  ·  demo data", 21, 540, muted(dark), 0.004)
    return E.put(img, p, x, y)

def kicker(img, x, y, num, label, dark, u, align="l"):
    """'02  PAYING A BILL' with a small slant mark."""
    col = accent(dark)
    p = E.text(label.upper(), 21, 650, col, 0.13)
    k = E.ease_out((u - 0.05) / 0.5)
    if k <= 0: return img
    E.slant(img, x, y + 5, 30 * k, 19, E.mixc(E.GREEN, E.GREEN_D, dark), k, lean=8)
    return E.put(img, p, x + 52, y, u, 0.1, shift=(14, 0), sigma=4)

def rail(img, x, y, chapter, progress, dark):
    """Where we are in Nethmi's day."""
    cx = x
    for i, name in enumerate(CHAPTERS):
        if i == chapter:
            w = 150
            E.slant(img, cx, y, w, 6, E.mixc((196, 208, 222), (38, 62, 92), dark), 1, lean=3)
            E.slant(img, cx, y, max(8, w * E.clamp(progress)), 6, E.mixc(E.GREEN, E.GREEN_D, dark), 1, lean=3)
            img = E.put(img, E.text(name, 21, 640, ink(dark), 0.01), cx, y - 36)
        else:
            w = 34
            col = E.mixc((132, 158, 186), (112, 142, 178), dark) if i < chapter else E.mixc((196, 208, 222), (38, 62, 92), dark)
            E.slant(img, cx, y, w, 6, col, 1, lean=3)
        cx += w + 10
    return img

def stepper(img, x, y, steps, pos, u, dark, t_in=0.45):
    """The way there, as a vertical path. pos is a float: the current step, eased between steps."""
    a = E.smooth((u - t_in) / 0.4)
    if a <= 0: return img
    gap = 54
    cur = int(round(pos))
    line = E.mixc((190, 204, 220), (42, 66, 96), dark)
    done = accent(dark)
    E.rrect(img, x + 8, y + 12, 2, gap * (len(steps) - 1), 1, line, a)
    if pos > 0:
        E.rrect(img, x + 8, y + 12, 2, max(1, gap * pos), 1, done, a)
    # the travelling marker
    for i in range(len(steps)):
        cy = y + 13 + gap * i
        reached = pos >= i - 0.5
        r = 6
        E.rrect(img, x + 9 - r, cy - r, r * 2, r * 2, r, done if reached else line, a)
        if not reached:
            E.rrect(img, x + 9 - 3, cy - 3, 6, 6, 3, E.mixc((244, 247, 250), (10, 28, 52), dark), a)
    my = y + 13 + gap * pos
    E.rrect(img, x + 9 - 15, my - 15, 30, 30, 15, done, 0.2 * a)
    E.rrect(img, x + 9 - 8, my - 8, 16, 16, 8, done, a)
    for i, s in enumerate(steps):
        on = i == cur
        col = ink(dark) if on else muted(dark)
        p = E.text(s, 27, 660 if on else 470, col, -0.005)
        op = a * (1.0 if on else (1.0 if i < cur else 0.72))
        img = E.put(img, p, x + 40, y + gap * i - 2, op=op)
    return img

def crumbs(img, right, y, steps, pos, u, dark, t_in=0.45, left=None, gapx=52):
    """The same path, laid out in a line (web chapters)."""
    a = E.smooth((u - t_in) / 0.4)
    if a <= 0: return img
    cur = int(round(pos))
    parts = [E.text(s, 23, 660 if i == cur else 470, ink(dark) if i == cur else muted(dark)) for i, s in enumerate(steps)]
    widths = [E.text_w(p) for p in parts]
    total = sum(widths) + gapx * (len(steps) - 1) + 36
    x = right - total + 18 if left is None else left + 18
    for i, p in enumerate(parts):
        if i == cur:
            E.rrect(img, x - 18, y - 9, widths[i] + 36, 46, 23, E.mixc((214, 232, 247), (22, 58, 94), dark), a)
        img = E.put(img, p, x, y, op=a * (1 if i <= cur else 0.62))
        x += widths[i]
        if i < len(parts) - 1:
            img = E.put(img, E.text("›", 30, 500, muted(dark)), x + gapx / 2, y - 6, align="c", op=a * 0.8)
            x += gapx
    return img

def path_pos(changes, u):
    """changes = [(film_time, step)] -> eased float position."""
    pos = changes[0][1] if changes else 0
    for t, i in changes:
        k = E.glide((u - t) / 0.45)
        pos = pos + (i - pos) * k
    return pos

def caption_block(img, x, y, cap, u, dark, t_in, t_out, size=62, align="l", sub_win=None):
    lines, sub = cap
    if t_in is None: u_in = lambda extra: None   # already on screen when the shot opens
    else: u_in = lambda extra: t_in + extra
    lh = int(size * 1.16)
    for i, s in enumerate(lines):
        p = E.text(s, size, 640, ink(dark), -0.026)
        img = E.put(img, p, x, y + i * lh, u, u_in(i * 0.1), t_out, align) if t_in is not None else \
            E.put(img, p, x, y + i * lh, u, -5.0, t_out, align)
    if sub and sub_win:
        for j, s in enumerate(sub.split("\n")):
            p = E.text(s, 26, 450, muted(dark), 0)
            img = E.put(img, p, x, y + len(lines) * lh + 20 + j * 38, u, sub_win[0], sub_win[1], align, shift=(0, 10), sigma=4)
    elif sub:
        for j, s in enumerate(sub.split("\n")):
            p = E.text(s, 26, 450, muted(dark), 0)
            img = E.put(img, p, x, y + len(lines) * lh + 20 + j * 38, u, -5.0 if t_in is None else t_in + 0.35 + j * 0.06,
                        t_out, align, shift=(0, 10), sigma=4)
    return img

# ------------------------------------------------------------------ camera

def move_state(keys, u):
    """keys = [(arrive_time, state tuple, move_seconds)]. Hold, then ease to the next state."""
    state = keys[0][1]
    for t, s, m in keys[1:]:
        start = t - m
        if u <= start: break
        k = E.glide((u - start) / m)
        state = tuple(E.lerp(a, b, k) for a, b in zip(state, s))
    return state

def blurred_warp(dev_plate, pose_fn, u):
    """Warp with motion blur when the camera is travelling."""
    pose = pose_fn(u)
    prev = pose_fn(u - 1 / FPS)
    _, a = E.project(1200, 2600, pose)
    _, b = E.project(1200, 2600, prev)
    d = float(np.abs(a - b).max())
    if d < 7:
        return E.warp(dev_plate, pose)
    n = min(10, 2 + int(d / 5))
    acc = None
    for i in range(n):
        layer = E.warp(dev_plate, pose_fn(u - (0.5 / FPS) * i / (n - 1))).astype(np.uint16)
        acc = layer if acc is None else acc + layer
    return ((acc + n // 2) // n).astype(np.uint8)

# ------------------------------------------------------------------ footage frames

def screen_frame(clip, tm, u):
    return E.frame(clip, tm.clip(u))

# ------------------------------------------------------------------ footer: drawn last, over nothing

def footer(img, chapter, progress, dark):
    """The progress label and the honesty label live in a strip below every device."""
    x, y = 60, 1052
    for i, name in enumerate(CHAPTERS):
        w = 120 if i == chapter else 30
        E.slant(img, x, y, w, 6, E.mixc((196, 208, 222), (38, 62, 92), dark), 1, lean=3)
        if i == chapter:
            E.slant(img, x, y, max(8, w * E.clamp(progress)), 6, E.mixc(E.GREEN, E.GREEN_D, dark), 1, lean=3)
        elif i < chapter:
            E.slant(img, x, y, w, 6, E.mixc((132, 158, 186), (112, 142, 178), dark), 1, lean=3)
        x += w + 9
    img = E.put(img, E.text(CHAPTERS[chapter], 21, 640, ink(dark), 0.01), x + 10, 1042)
    p = E.text("Unofficial redesign concept  ·  demo data", 21, 540, muted(dark), 0.004)
    return E.put(img, p, 1860, 1042, align="r")

# ------------------------------------------------------------------ callouts: a part of the screen, lifted large

@lru_cache(64)
def _soft(w, h, r):
    m = np.zeros((h + 120, w + 120), np.uint8)
    m[60:60 + h, 60:60 + w] = E.rrect_mask(w, h, r)
    return cv.GaussianBlur(m, (0, 0), 20)

def card_size(rect, maxw, maxh):
    rw, rh = rect[2] - rect[0], rect[3] - rect[1]
    k = min(maxw / rw, maxh / rh, 1.0)
    return int(round(rw * k)), int(round(rh * k))

def callout(img, frame, rect, box, label, k, dark, anchor=None, from_right=True, inside=False):
    """box = (x, y) of the card. The crop is taken from the frame on screen at this instant.
    inside: the label sits on the card, for cards that lie over a page."""
    if k <= 0.004: return img
    x0, y0, x1, y1 = rect
    bx, by = box[:2]
    w, h = box[2], box[3]
    ease = E.ease_out(k)
    op = E.smooth(k * 1.6)
    bx = bx + (18 if from_right else -18) * (1 - ease)
    crop = cv.resize(frame[y0:y1, x0:x1], (w, h), interpolation=cv.INTER_AREA if w <= x1 - x0 else cv.INTER_LANCZOS4)
    pad = 12
    top = 40 if inside else 0
    W2, H2 = w + pad * 2, h + pad * 2 + top
    bg = E.mixc((255, 255, 255), (30, 48, 72), dark)
    before = img.copy()
    E.fill(img, bx - pad - 60, by - pad - top - 40, _soft(W2, H2, 26), (0, 12, 30), 0.22 + 0.2 * dark)
    E.rrect(img, bx - pad, by - pad - top, W2, H2, 26, bg)
    m = E.rrect_mask(w, h, 16)[..., None].astype(np.float32) / 255
    ix, iy = int(round(bx)), int(round(by))
    reg = img[iy:iy + h, ix:ix + w]
    reg[:] = (reg * (1 - m) + crop * m + 0.5).astype(np.uint8)
    col = accent(dark)
    if anchor is not None:
        if from_right == "below":
            sx, sy = float(np.clip(anchor[0], bx + w * 0.55, bx + w - 30)), by - pad - top
        else:
            sx = bx + w + pad if from_right else bx - pad
            sy = float(np.clip(anchor[1], by + 24, by + h - 24))
        ex, ey = E.lerp(sx, anchor[0], ease), E.lerp(sy, anchor[1], ease)
        cv.line(img, (int(sx * 8), int(sy * 8)), (int(ex * 8), int(ey * 8)), col, 3, cv.LINE_AA, 3)
        cv.circle(img, (int(ex * 8), int(ey * 8)), 56, col, -1, cv.LINE_AA, 3)
    if op < 1: img = cv.addWeighted(img, op, before, 1 - op, 0)
    else: img = img.copy()
    if label:
        img = E.put(img, E.text(label.upper(), 21, 650, col, 0.12),
                    bx + 4 if inside else bx - pad, by - 40 if inside else by - pad - 38, op=op)
    return img

def outline(screen, rect, k):
    """Mark on the phone where the lifted part comes from."""
    if k <= 0: return screen
    x0, y0, x1, y1 = rect
    x0, y0 = max(x0, 6), max(y0, 6)
    x1, y1 = min(x1, screen.shape[1] - 6), min(y1, screen.shape[0] - 6)
    w, h, t = x1 - x0, y1 - y0, 7
    ring = E.rrect_mask(w, h, 36).copy()
    ring[t:-t, t:-t] = (ring[t:-t, t:-t].astype(np.int16) - E.rrect_mask(w - 2 * t, h - 2 * t, 36 - t)).clip(0, 255).astype(np.uint8)
    out = screen.copy()
    return E.fill(out, x0, y0, ring, E.SKY, E.smooth(k))

# ------------------------------------------------------------------ shots

class Shot:
    dur = 0.0
    chapter = None
    dark = 0.0
    tap_times = ()      # film seconds within the shot, for the sound of each tap
    chimes = ()         # (film seconds, kind)
    name = ""

    def clips(self): return []
    def dark_at(self, u): return self.dark

class PhoneShot(Shot):
    """One whole phone, always inside the frame, and a column of text beside it.

    side: "R" phone right, "L" phone left, "C" phone centre with callouts on the right.
    calls: (from_clip_t, to_clip_t, (x0, y0, x1, y1) in footage pixels, label).
    cam: (clip_t, "wide"|other, ...): only a few percent of push-in while something is being used.
    caps: (clip_t or None, [lines], sub). path: (steps, [(clip_t, index)]).
    """
    PHONE_X = {"R": 1430, "L": 500, "C": 960}
    TEXT_X = {"R": 110, "L": 880, "C": 100}
    CALL_X = {"R": 122, "L": 892, "C": 1290}
    CALL_W = {"R": 840, "L": 860, "C": 540}

    def __init__(self, clip, segs, *, chapter, kick, caps, path=None, cam=(), side="R",
                 dark=0.0, tail=0.0, calls=(), chimes=(), hide_taps=(), beats=1, name=None, kind="phone"):
        self.clip, self.chapter, self.kick, self.side, self.dark = clip, chapter, kick, side, dark
        self.kind = kind
        segs = [("p", g[1], g[2], g[3] * PACE) if g[0] == "p" else g for g in segs]
        segs, tail = give_time(segs, calls, tail)
        base = TimeMap(segs, tail)
        total = to_beats(base.dur, beats)
        self.tm = TimeMap(segs, tail + total - base.dur) if total > base.dur + 1e-3 else base
        self.dur = self.tm.dur
        self.name = name or clip
        self.cam_spec, self.caps_spec, self.path_spec = list(cam), caps, path
        self.call_spec = list(calls)
        self.chime_spec, self.hide = list(chimes), set(hide_taps)
        self._ready = False

    def clips(self): return [self.clip]

    def when(self, c):
        """Film time for a clip time; ('u', x) gives a film time directly, negative from the end."""
        if isinstance(c, tuple): return c[1] if c[1] >= 0 else self.dur + c[1]
        return self.tm.later(c)

    def prepare_text(self):
        self.caps = [(0.0 if c[0] is None else self.when(c[0]), c[1], c[2]) for c in self.caps_spec]
        self.sub_wins = [None if len(c) < 4 else (self.when(c[3][0]), None if c[3][1] is None else self.when(c[3][1]) - 0.15)
                         for c in self.caps_spec]
        self.calls = [(self.when(c[0]), self.when(c[1]), c[2], c[3]) for c in self.call_spec]
        self.places = [c[4] if len(c) > 4 else None for c in self.call_spec]
        self.chimes = [(self.when(c), k) for c, k in self.chime_spec]
        if self.path_spec:
            steps, changes = self.path_spec
            self.steps = steps
            self.changes = [(self.when(ct) if ct is not None else 0.0, i) for ct, i in changes]

    def prepare(self):
        if self._ready: return
        c = E.manifest()[self.clip]
        sw, sh = c["size"]
        self.dev = E.Device(self.kind, sw, sh)
        taps = []
        arrivals = [e["t"] for e in E.events(self.clip, "screen")]
        for e in E.events(self.clip, "tap", "drag"):
            fresh = any(abs(e["t"] - a) < 0.1 for a in arrivals)
            t = self.tm.film(e["t"] + (0.2 if fresh else 0.0))
            if t is None or t > self.dur - 0.05 or round(e["t"], 1) in self.hide: continue
            before = [a for a in arrivals if a < e["t"] - 0.1]
            ta = self.tm.film(max(before) + 0.2) if before else None
            lead = 0.14 if fresh else (0.5 if ta is None else E.clamp(t - ta, 0.14, 0.5))
            taps.append((t, e["x"] / sw, e["y"] / sh, lead))
            if e["type"] == "drag":
                t2 = self.tm.film(e["t"] + e.get("dur", 0.6))
                taps.append(((t2 or t + 0.6), e["x2"] / sw, e["y2"] / sh, 0.5))
        self.taps = sorted(taps)
        self.tap_times = [t[0] for t in self.taps]
        self.prepare_text()
        keys = [(0.0, self.cam_state("wide"), 0.1)]
        for k in self.cam_spec:
            ct, z = k[:2]
            keys.append((self.when(ct), self.cam_state(z), 1.2))
        self.keys = keys
        self._ready = True

    def cam_state(self, z):
        s, turn = (0.355, 1.0) if z == "wide" else (0.366, 0.45)
        sign = {"R": 1, "L": -1, "C": 0.35}[self.side]
        return (0.5, 0.5, float(self.PHONE_X[self.side]), 527.0, s, -sign * 11.0 * turn, 2.0 * turn, sign * 0.5 * turn)

    def pose(self, u):
        return move_state(self.keys, u)

    def call_level(self, i, u):
        t0, t1 = self.calls[i][:2]
        return min(E.clamp((u - t0) / 0.4), 1 - E.clamp((u - (t1 - 0.2)) / 0.2))

    def frame_at(self, u):
        return screen_frame(self.clip, self.tm, E.clamp(u, 0, self.dur))

    def device_layer(self, u):
        u = E.clamp(u, 0, self.dur)
        scr = self.frame_at(u)
        for i, (_, _, rect, _) in enumerate(self.calls):
            scr = outline(scr, rect, self.call_level(i, u))
        scr = E.touches(scr, u, self.taps, self.dev.sw / 402.0)
        return blurred_warp(self.dev.plate(scr), lambda t: self.pose(E.clamp(t, 0, self.dur)), u)

    def render(self, u, dark=None, hud_u=None):
        self.prepare()
        u = E.clamp(u, 0, self.dur)
        d = self.dark if dark is None else dark
        img = E.stage(d, self.PHONE_X[self.side] / W, 0.46)
        layer = self.device_layer(u)
        img = E.shadowed(img, layer, E.lerp(0.26, 0.55, d))
        return self.hud(img, u if hud_u is None else hud_u, d)

    def draw_calls(self, img, u, d):
        for i, (t0, t1, rect, label) in enumerate(self.calls):
            k = self.call_level(i, u)
            if k <= 0: continue
            w, h = card_size(rect, self.CALL_W[self.side], 450 if self.side != "C" else 520)
            pose = self.pose(u)
            right_of_phone = self.CALL_X[self.side] > self.PHONE_X[self.side]
            ex = rect[0] if not right_of_phone else rect[2]
            anchor = E.screen_point(self.dev, pose, E.clamp(ex / self.dev.sw, 0.004, 0.996), (rect[1] + rect[3]) / 2 / self.dev.sh)
            x = self.CALL_X[self.side]
            top, bottom = (500, 1000) if self.side != "C" else (110, 990)
            y = int(E.clamp(anchor[1] - h / 2, top, bottom - h))
            img = callout(img, self.frame_at(u), rect, (x, y, w, h), label, k, d, anchor, from_right=not right_of_phone)
        return img

    def hud(self, img, u, d):
        x = self.TEXT_X[self.side]
        centre = self.side == "C"
        img = kicker(img, x, 92, self.chapter, self.kick, d, 5.0)
        for i, (t, lines, sub) in enumerate(self.caps):
            t_out = self.caps[i + 1][0] - 0.2 if i + 1 < len(self.caps) else None
            img = caption_block(img, x, 140, (lines, sub), u, d, None if i == 0 else t + 0.02, t_out,
                                size=54 if centre else 62, sub_win=self.sub_wins[i])
        if self.path_spec:
            if centre:
                img = stepper(img, x, 520, self.steps, path_pos(self.changes, u), u, d, t_in=-1)
            else:
                img = crumbs(img, 0, 376, self.steps, path_pos(self.changes, u), u, d, t_in=-1, left=x, gapx=40)
        return self.draw_calls(img, u, d)

class WebShot(PhoneShot):
    """The whole browser window, large and centred under the heading, never cut. side "P": window left
    with a phone beside it. A callout sits over a part of the page that does not matter at that moment:
    its 5th field is the card's centre, in footage pixels."""
    PLACE = {"W": (960.0, 582.0, 0.788), "P": (735.0, 582.0, 0.690)}

    def __init__(self, clip, segs, companion=None, **kw):
        kw.setdefault("side", "W")
        super().__init__(clip, segs, **kw)
        self.companion = companion

    def clips(self): return [self.clip] + ([self.companion[0]] if self.companion else [])

    def prepare(self):
        if self._ready: return
        sw, sh = E.manifest()[self.clip]["size"]
        self.dev = E.Device("web", sw, sh, self.dark > 0.5)
        self.taps, self.tap_times = [], []
        for e in E.events(self.clip, "tap"):
            t = self.tm.film(e["t"])
            if t is not None and t < self.dur - 0.05: self.tap_times.append(t)
        self.prepare_text()
        keys = [(0.0, self.cam_state("wide"), 0.1)]
        for k in self.cam_spec:
            keys.append((self.when(k[0]), self.cam_state(k[1]), 1.4))
        self.keys = keys
        self._ready = True

    def cam_state(self, z):
        cx, cy, s = self.PLACE[self.side]
        return (0.5, 0.5, cx, cy, s, 1.6 if self.side == "P" else -1.2, 0.5, 0.0)

    def device_layer(self, u):
        u = E.clamp(u, 0, self.dur)
        scr = self.frame_at(u)
        for i, (_, _, rect, _) in enumerate(self.calls):
            scr = outline(scr, rect, self.call_level(i, u))
        return blurred_warp(self.dev.plate(scr), lambda t: self.pose(E.clamp(t, 0, self.dur)), u)

    def render(self, u, dark=None, hud_u=None):
        self.prepare()
        u = E.clamp(u, 0, self.dur)
        d = self.dark if dark is None else dark
        img = E.stage(d, 0.5, 0.5)
        layer = self.device_layer(u)
        img = E.shadowed(img, layer, E.lerp(0.22, 0.5, d))
        if self.companion:
            clip, t = self.companion
            f = E.frame(clip, t)
            ph = E.Device("phone", f.shape[1], f.shape[0])
            img = E.shadowed(img, E.warp(ph.plate(f), (0.5, 0.5, 1668.0, 590.0, 0.306, -9.0, 1.5, 0.4)), 0.55)
        return self.hud(img, u if hud_u is None else hud_u, d)

    def draw_calls(self, img, u, d):
        for i, (t0, t1, rect, label) in enumerate(self.calls):
            k = self.call_level(i, u)
            if k <= 0: continue
            fx_, fy_, zoom = self.places[i]
            w, h = int(round((rect[2] - rect[0]) * zoom)), int(round((rect[3] - rect[1]) * zoom))
            pose, sw, sh = self.pose(u), self.dev.sw, self.dev.sh
            cx, cy = E.screen_point(self.dev, pose, fx_ / sw, fy_ / sh)
            x, y = int(round(cx - w / 2)), int(round(cy - h / 2))
            mid_y = (rect[1] + rect[3]) / 2 / sh
            if fy_ > rect[3] and rect[0] < fx_ < rect[2]:
                side, anchor = "below", E.screen_point(self.dev, pose, fx_ / sw + 0.08, rect[3] / sh)
            elif fx_ < rect[0]:
                side, anchor = False, E.screen_point(self.dev, pose, rect[0] / sw, mid_y)
            else:
                side, anchor = True, E.screen_point(self.dev, pose, rect[2] / sw, mid_y)
            # from_right True: the line leaves the card's right edge; False: its left edge
            fr = side if side == "below" else (side is False)
            img = callout(img, self.frame_at(u), rect, (x, y, w, h), label, k, d, anchor, from_right=fr, inside=True)
        return img

    def hud(self, img, u, d):
        img = kicker(img, 90, 24, self.chapter, self.kick, d, 5.0)
        for i, (t, lines, sub) in enumerate(self.caps):
            t_out = self.caps[i + 1][0] - 0.2 if i + 1 < len(self.caps) else None
            t_in = -5.0 if i == 0 else t - 0.13
            img = E.put(img, E.text(" ".join(lines), 44, 640, ink(d), -0.024), 90, 62, u, t_in, t_out)
            if sub:
                img = E.put(img, E.text(sub.replace("\n", " "), 24, 450, muted(d), 0), 1830, 82, u, t_in + 0.2 * (i > 0), t_out,
                            "r", shift=(0, 8), sigma=3)
        if self.path_spec and self.side != "P":
            img = crumbs(img, 1850, 26, self.steps, path_pos(self.changes, u), u, d, t_in=-1, gapx=44)
        return self.draw_calls(img, u, d)

class Compare(Shot):
    """Two whole phones, before and after, with the lifted parts between them."""
    PHONES = (330.0, 1590.0)

    def __init__(self, items, *, chapter, kick, lines, sub=None, calls=(), dur, name, dark=0.0):
        """items: two of (clip, start_clip_t, end_clip_t, label). calls: two of (rect, label) or ()."""
        self.items, self.chapter, self.kick, self.lines, self.sub = items, chapter, kick, lines, sub
        self.calls, self.dur, self.name, self.dark = calls, to_beats(dur), name, dark

    def clips(self): return [i[0] for i in self.items]

    def render(self, u, **_):
        u = E.clamp(u, 0, self.dur)
        d = self.dark
        img = E.stage(d, 0.5, 0.46)
        frames, poses, devs = [], [], []
        for k, (clip, a, b, _) in enumerate(self.items):
            f = E.frame(clip, min(b, a + u * 1.2))
            dev = E.Device("phone", f.shape[1], f.shape[0])
            sign = -1 if k == 0 else 1
            s = 0.355 + 0.008 * E.glide(u / self.dur)
            pose = (0.5, 0.5, self.PHONES[k], 527.0, s, -sign * 8.0, 1.5, sign * 0.4)
            scr = f
            if self.calls: scr = outline(f, self.calls[k][0], E.clamp((u - 0.3 - k * 0.6) / 0.4))
            img = E.shadowed(img, E.warp(dev.plate(scr), pose), E.lerp(0.26, 0.55, d))
            frames.append(f); poses.append(pose); devs.append(dev)
        img = E.put(img, E.text(self.kick.upper(), 21, 650, accent(d), 0.13), 960, 74, align="c")
        for j, line in enumerate(self.lines):
            img = E.put(img, E.text(line, 50, 640, ink(d), -0.026), 960, 120 + j * 60, align="c")
        if self.sub:
            img = E.put(img, E.text(self.sub, 25, 450, muted(d), 0), 960, 120 + len(self.lines) * 60 + 14, align="c")
        if self.calls:
            for k, (rect, label) in enumerate(self.calls):
                w, h = card_size(rect, 560, 270)
                x, y = 960 - w // 2 + (-14 if k == 0 else 14), 392 + k * 338
                left = k == 0
                anchor = E.screen_point(devs[k], poses[k], (rect[2] if left else rect[0]) / devs[k].sw,
                                        (rect[1] + rect[3]) / 2 / devs[k].sh)
                img = callout(img, frames[k], rect, (x, y, w, h), label, E.clamp((u - 0.3 - k * 0.6) / 0.4), d,
                              anchor, from_right=not left)
        else:
            for k, it in enumerate(self.items):
                label = f"‹  {it[3]}" if k == 0 else f"{it[3]}  ›"
                img = E.put(img, E.text(label, 42, 640, ink(d), -0.02), 960, 470 + k * 150, align="c")
        return img
