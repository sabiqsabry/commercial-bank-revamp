"""The closing pages: what changes for the customer, what could come next, and the sign-off."""
from functools import lru_cache

import numpy as np
from PIL import Image

import engine as E
import shots as S
from engine import W, H, fx

class Card(S.Shot):
    section = "close"
    dark = 1.0

class Changes(Card):
    LINES = ["What you have and what is due, as soon as you sign in.",
             "The fee and arrival time, before you send.",
             "Cards, limits and devices, changed by the customer.",
             "Phone, tablet and web. Light or dark."]
    name = "what changes"

    def __init__(self, dur=S.BEAT * 7):
        self.dur = dur

    def render(self, u, **_):
        u += 1.3   # open with the page already laid out: no empty frames after the wipe
        img = E.stage(1.0, 0.72, 0.4)
        img = S.kicker(img, 260, 214, 0, "For the customer", 1.0, u)
        img = E.put(img, E.text("What changes", 80, 650, (255, 255, 255), -0.026), 260, 270, u, 0.2)
        for i, line in enumerate(self.LINES):
            y = 440 + i * 118
            t = 0.5 + i * 0.45
            k = E.ease_out((u - t) / 0.7)
            if k <= 0: continue
            E.rrect(img, 260, y + 74, 1400 * k, 1, 0, (44, 72, 108), 0.9 if i < 3 else 0)
            E.slant(img, 262, y + 10, 26, 30, E.GREEN_D, k, lean=12)
            img = E.put(img, E.text(line, 50, 500, (236, 243, 250), -0.016), 330, y, u, t + 0.05, shift=(24, 0), sigma=5)
        return S.chip_label(img, 260, 1000, 1.0)

class Explore(Card):
    ITEMS = [("Try the journeys", "with a small group of your customers"),
             ("Connect the real services", "payments, cards and QR, with your teams"),
             ("Plan a phased rollout", "alongside what customers use today")]
    name = "explore together"

    def __init__(self, dur=S.BEAT * 7):
        self.dur = dur

    def render(self, u, **_):
        u += 1.5
        img = E.stage(1.0, 0.5, 0.55)
        img = E.put(img, E.text("What we could explore together", 60, 650, (255, 255, 255), -0.026), 960, 250, u, 0.15, align="c")
        for i, (head, sub) in enumerate(self.ITEMS):
            x = 130 + i * 560
            t = 0.7 + i * 0.35
            k = E.ease_out((u - t) / 0.8)
            if k <= 0: continue
            y = 450 + 40 * (1 - k)
            E.rrect(img, x, y, 540, 280, 24, (16, 46, 80), 0.85 * k)
            E.slant(img, x + 40, y + 42, 70 * k, 8, E.GREEN_D, k, lean=4)
            img = E.put(img, E.text(head, 38, 650, (255, 255, 255), -0.015), x + 40, y + 96, op=k)
            words, line, lines = sub.split(), "", []
            for w in words:
                trial = (line + " " + w).strip()
                if E.font(31, 450).getlength(trial) > 460: lines.append(line); line = w
                else: line = trial
            lines.append(line)
            for j, s in enumerate(lines):
                img = E.put(img, E.text(s, 31, 450, E.MUTED_D, 0), x + 40, y + 164 + j * 44, op=k)
        return S.chip_label(img, 130, 1000, 1.0)

@lru_cache(None)
def logo(width=440):
    im = Image.open(E.ROOT / "docs/research/brand-assets/commercial-bank-logo-1280.png").convert("RGBA")
    im = im.resize((width, round(width * im.height / im.width)), Image.LANCZOS)
    a = np.asarray(im).copy()
    k = a[..., 3:].astype(np.uint16)
    a[..., :3] = (a[..., :3].astype(np.uint16) * k + 127) // 255
    return a

class End(Card):
    name = "sign-off"
    logo_at = 0.15

    def __init__(self, dur=S.BEAT * 8):
        self.dur = dur

    def render(self, u, **_):
        img = E.stage(1.0, 0.5, 0.42)
        out = 1 - E.smooth((u - (self.dur - 0.6)) / 0.55)
        u += 1.3
        k = E.smooth((u - 0.2) / 0.5)
        if k > 0:
            patch = fx.rack(np.pad(logo(), ((20, 20), (20, 20), (0, 0))), (u - 0.2) / 0.7, shift=(0, 18), sigma=5)
            if k < 1: patch = np.rint(patch * k).astype(np.uint8)
            img = fx.over(img, patch, (960 - patch.shape[1] // 2, 190))
        c = (255, 255, 255)
        img = E.put(img, E.text("ComBank Refresh", 96, 660, c, -0.028), 960, 392, u, 0.55, align="c")
        img = E.put(img, E.text("A redesign concept for ComBank Digital", 34, 450, E.MUTED_D, 0), 960, 528, u, 0.9, align="c", shift=(0, 12), sigma=4)
        rule = E.ease_out((u - 1.2) / 0.9)
        if rule > 0:
            E.slant(img, 960 - 190 * rule, 622, 380 * rule, 5, E.GREEN_D, 1, lean=3)
        img = E.put(img, E.text("developed by novusian", 46, 600, c, 0), 960, 690, u, 1.5, align="c")
        img = E.put(img, E.text("Unofficial redesign concept  ·  demo data", 29, 560, c, 0), 960, 836, u, 2.0, align="c", shift=(0, 10), sigma=3)
        img = E.put(img, E.text("Not made, approved or endorsed by Commercial Bank of Ceylon PLC. The logo is the bank's trademark.", 23, 430, (150, 172, 198), 0),
                    960, 892, u, 2.2, align="c", shift=(0, 8), sigma=3)
        return (img * out).astype(np.uint8)
