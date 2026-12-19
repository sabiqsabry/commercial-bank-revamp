"""Helpers for writing shots in clip time."""
import engine as E

def at(clip, label, nth=0):
    """Clip time of a manifest event, by the start of its label."""
    hits = [e["t"] for e in E.events(clip) if e.get("label", "").startswith(label)]
    if not hits: raise KeyError(f"{clip}: no event {label!r}")
    return hits[nth]

def ready(clip):
    return E.manifest().get(clip, {}).get("status") == "recorded"

def p(a, b, speed=1.0): return ("p", a, b, speed)
def h(c, secs): return ("h", c, secs)

