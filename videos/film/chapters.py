"""Nethmi's day, chapter by chapter. Times inside a shot are clip seconds; the camera, the
captions and the path all follow the footage, so they stay true when the pace changes."""
import engine as E
from ev import ready
from cards import Changes, Explore, End
from shots import PhoneShot, WebShot, Compare, BEAT
from moments import Opening, ThemeFlip, Widths

def section(shot, name):
    shot.section = name
    return shot

# ------------------------------------------------------------------ morning

def build():
    import story_phone as P
    import story_web as Wb
    seq = [(section(Opening(), "open"), "none")]

    def add(factory, clips, sec, kind):
        if factory and all(ready(c) for c in clips):
            shot = factory()
            shot.section = sec
            seq.append((shot, kind))
        else:
            print("waiting for", clips)

    add(getattr(P, "signin_home", None), ["I01-signin-home"], "morning", "slant")
    add(P.pay_bill, ["I02-pay-bill"], "paying", "cut")
    add(P.paid_compare, ["I02-pay-bill"], "paying", "cut")
    add(P.find_payment, ["I03-find-payment"], "paying", "cut")
    add(getattr(P, "send_amma", None), ["I04-send-amma"], "paying", "cut")
    add(P.not_enough, ["I05a-not-enough"], "paying", "cut")
    add(P.unknown_result, ["I05b-unknown-result"], "paying", "cut")
    add(P.freeze_limit, ["I06a-card-freeze-limit"], "cards", "slant")
    add(P.pay_card, ["I06b-pay-card"], "cards", "cut")
    add(getattr(P, "scan_qr", None), ["I06c-scan-qr"], "cards", "cut")
    add(Wb.transfer, ["W07a-dashboard-transfer"], "desk", "slant")
    add(Wb.search, ["W07b-search-filter"], "desk", "cut")
    add(Wb.statement, ["W07c-statement"], "desk", "cut")
    add(Widths, ["W07d-tablet", "W07e-phone", "W07a-dashboard-transfer"], "desk", "cut")
    add(lambda: Widths(1), ["W07d-tablet", "W07e-phone"], "desk", "cut")
    add(P.insights, ["I08a-insights"], "planning", "slant")
    add(P.open_fd, ["I08b-open-fd"], "planning", "cut")
    add(P.loan, ["I08c-loan-schedule"], "planning", "cut")
    add(ThemeFlip, ["I09a-theme-switch"], "evening", "slant")
    add(Wb.theme, ["W09a-theme-switch"], "evening", "cut")
    add(P.notifications, ["I09b-notifications"], "evening", "cut")
    add(P.security, ["I09c-security"], "evening", "cut")
    add(P.larger_text, ["I09d-large-text-simple"], "evening", "cut")
    add(P.simple_compare, ["I09d-large-text-simple"], "evening", "cut")
    seq += [(section(Changes(), "close"), "slant"), (section(Explore(), "close"), "cut"), (section(End(), "close"), "cut")]
    return seq
