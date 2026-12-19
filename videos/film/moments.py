"""The set pieces: the opening, the evening theme switch and one portal at three widths."""
import cv2 as cv
import numpy as np

import engine as E
import shots as S
from cards import logo
from ev import at
from engine import W, H, fx

class Opening(S.Shot):
    """Video D's opening: close on the balance, then back to the whole phone as the line arrives."""
    name = "opening"
    dark = 1.0
    HOME = ("I09a-theme-switch", 13.4)     # Home in dark, after the switch

    def __init__(self, dur=S.BEAT * 9, style="macro"):
        self.dur, self.style = dur, style

    def clips(self): return [self.HOME[0]]

    def render(self, u, **_):
        u = max(u, 0.0)
        img = E.stage(1.0, 0.7, 0.42)
        scr = E.frame(*self.HOME)
        dev = E.Device("phone", 1206, 2622)
        keys = [(0.0, (.5, .22, 990.0, 540.0, 1.50, -20, 5, -3), .1),
                (2.3, (.5, .22, 960.0, 540.0, 1.30, -11, 3, -1.5), 2.3),
                (4.6, (.5, .50, 1360.0, 527.0, .352, -16, 3, 1.0), 2.3),
                (self.dur, (.5, .50, 1356.0, 527.0, .360, -11, 2, 0.6), self.dur - 4.6)]
        layer = S.blurred_warp(dev.plate(scr), lambda t: S.move_state(keys, max(t, 0)), u)
        layer = E.sweep(layer, (u - 0.9) / 1.9)
        blur = 13 * (1 - E.ease_out(u / 1.4))
        if blur > 0.3: layer = cv.GaussianBlur(layer, (0, 0), blur)
        img = E.shadowed(img, layer, 0.55)
        x = 150
        k = E.smooth((u - 3.3) / 0.5)
        if k > 0:
            patch = fx.rack(np.pad(logo(330), ((20, 20), (20, 20), (0, 0))), (u - 3.3) / 0.7, shift=(0, 14), sigma=4)
            if k < 1: patch = np.rint(patch * k).astype(np.uint8)
            img = fx.over(img, patch, (x - 20, 228))
        for i, line in enumerate(("Everyday banking,", "made easier.")):
            img = E.put(img, E.text(line, 80, 660, (255, 255, 255), -0.03), x, 388 + i * 94, u, 3.55 + i * 0.14)
        img = E.put(img, E.text("A redesign concept for ComBank Digital", 29, 450, E.MUTED_D, 0), x, 612, u, 4.15, shift=(0, 12), sigma=4)
        img = E.put(img, E.text("One day with Nethmi, a customer we made up", 29, 450, E.MUTED_D, 0), x, 656, u, 4.35, shift=(0, 12), sigma=4)
        # open like a film: bars that lift as the camera pulls back
        bar = int(round(138 * (1 - E.ease_io((u - 2.2) / 1.5))))
        if bar > 0: img[:bar] = 0; img[-bar:] = 0
        img = S.chip_label(img, x, 1020, 1.0)    # over the bars: the label is never hidden
        return (img * E.smooth(u / 0.6)).astype(np.uint8)

class ThemeFlip(S.PhoneShot):
    """The customer chooses Dark; the app changes on screen and the film's ground changes with it,
    spreading from the finger."""

    def __init__(self):
        c = "I09a-theme-switch"
        more, appear = at(c, "More tab"), at(c, "Appearance and accessibility")
        dark, home = at(c, "Dark"), at(c, "Home tab")
        self.flip_clip = dark + 0.15
        super().__init__(
            c, [("h", 1.3, 1.3), ("p", 1.3, 2.2, 1.0), ("p", 3.8, 5.3, 1.0), ("p", 6.2, 8.6, 1.0), ("h", 9.2, 0.3), ("p", 9.2, 9.9, 1.0),
                ("p", 10.8, 13.8, 1.3)],
            chapter=5, kick="Evening", name="theme switch",
            caps=[(None, ["It is evening.", "Time for dark."], None),
                  (dark + .5, ["One tap, and the", "whole app follows."], None)],
            path=(["Home", "More", "Appearance", "Dark", "Home"],
                  [(None, 0), (more + .3, 1), (appear + .3, 2), (dark, 3), (home + .4, 4)]),
            cam=[(appear - .1, "mid", .56, .7), (dark - .1, "near", .34, .7), (dark + 1.9, "near", .36, .5),
                 (home - .1, "mid", .62, .6), (home + 1.8, "mid", .34, 1.0)])

    def dark_at(self, u):
        self.prepare()
        return E.smooth((u - self.tm.film(self.flip_clip) - 0.4) / 0.4)

    def render(self, u, dark=None, hud_u=None):
        self.prepare()
        u = E.clamp(u, 0, self.dur)
        t0 = self.tm.film(self.flip_clip)
        k = (u - t0) / 1.15
        if k <= 0: return super().render(u, dark=0.0)
        if k >= 1: return super().render(u, dark=1.0)
        day, night = super().render(u, dark=0.0), super().render(u, dark=1.0)
        e = [e for e in E.events(self.clip, "tap") if e["label"].startswith("Dark")][0]
        cx, cy = E.screen_point(self.dev, self.pose(t0), e["x"] / 1206, e["y"] / 2622)
        yy, xx = np.ogrid[0:H, 0:W]
        d = np.sqrt((xx - cx)**2 + (yy - cy)**2).astype(np.float32)
        r = E.ease_io(k) * 2100
        m = np.clip((r - d) / 90 + 0.5, 0, 1)[..., None]
        out = day * (1 - m) + night * m
        ring = (np.exp(-((d - r) / 5.0)**2) * 0.55 * (1 - k))[..., None]
        out = out * (1 - ring) + np.float32(E.SKY) * ring
        return (out + 0.5).astype(np.uint8)

class Widths(S.Shot):
    """The same portal at three widths, each opening the same New payment menu. Two beats, so every
    device is large and none covers another: laptop beside phone, then tablet beside phone."""
    chapter = 3
    TAP = 1.2   # film second at which both devices press New payment
    CLIPS = {"laptop": ("W07a-dashboard-transfer", 2.95, 1.2, 1.9), "tablet": ("W07d-tablet", 14.65, 1.2, 2.2),
             "phone": ("W07e-phone", 6.15, 1.2, 2.6)}

    def __init__(self, beat=0):
        self.beat = beat
        self.name = "three widths" if beat == 0 else "three widths, tablet"
        self.who = ("laptop", "phone") if beat == 0 else ("tablet", "phone")
        self.dur = S.to_beats(3.1)
        self.tms = [S.TimeMap([("p", self.CLIPS[w][1] - self.CLIPS[w][2], self.CLIPS[w][1] + self.CLIPS[w][3], 1.0)])
                    for w in self.who]
        self.tap_times = [self.TAP]

    def clips(self): return [self.CLIPS[w][0] for w in self.who]

    def render(self, u, **_):
        u = E.clamp(u, 0, self.dur)
        img = E.stage(0.0, 0.5, 0.55)
        m = E.manifest()
        drift = E.glide(u / self.dur)
        for w, tm in zip(self.who, self.tms):
            clip = self.CLIPS[w][0]
            if w == "laptop":
                dev = E.Device("web", 1920, 1080)
                pose = (.5, .5, 730.0, 608.0, .668 + .006 * drift, 3.0, 1.0, 0.0)
            elif w == "tablet":
                dev = E.Device("tablet", *m[clip]["size"])
                pose = (.5, .5, 995.0, 528.0, (950 + 8 * drift) / dev.h, 3.0, 1.0, 0.0)
            else:
                dev = E.Device("webphone", *m[clip]["size"])
                if self.beat == 0:
                    pose = (.5, .5, 1640.0, 608.0, (790 + 6 * drift) / dev.h, -7.0, 1.5, 0.3)
                else:
                    pose = (.5, .5, 1615.0, 528.0, (950 + 8 * drift) / dev.h, -7.0, 1.5, 0.3)
            img = E.shadowed(img, E.warp(dev.plate(E.frame(clip, tm.clip(u))), pose), 0.26)
        img = S.kicker(img, 90, 40 if self.beat == 0 else 300, 3, "Away from the desk", 0.0, 5.0)
        if self.beat == 0:
            return E.put(img, E.text("One portal: laptop and phone width.", 46, 640, E.INK, -0.024), 90, 84)
        for j, line in enumerate(("And at tablet", "width, the", "same menu.")):
            img = E.put(img, E.text(line, 62, 640, E.INK, -0.026), 90, 356 + j * 72)
        return img
