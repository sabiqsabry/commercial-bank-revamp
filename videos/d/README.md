# Video D: cinematic cut

`renders/D.mp4`: 80 s, 1920×1080, 60 fps. **Unofficial redesign concept, demo data only.**

Made with the method and compositing functions of
[cinetic](https://github.com/Leonxlnx/cinetic) (cinetic-studio, MIT), rendered by our own Python
compositor. It does not use HyperFrames, `scenes.json`, or cinetic's Remotion kit.

## Rebuild

Needs ffmpeg and Python 3 with a local environment (nothing is installed globally):

```sh
cd videos
python3 -m venv .cache/venv
.cache/venv/bin/pip install numpy opencv-python-headless pillow fonttools brotli
.cache/venv/bin/python d/music.py     # audio/out/d.wav
.cache/venv/bin/python d/render.py    # renders/D.mp4 (about 4 minutes on 15 cores)
.cache/venv/bin/python d/render.py --stills 3,30,75   # quick look at single frames
```

It reads clips from `footage/` and caches their frames in `.cache/d/` (override with `D_CACHE`).

## Files

| Path | What it is |
|---|---|
| `render.py` | Shots, camera moves, on-screen text, transitions |
| `music.py` | Original score and effects, synthesised from sine waves and noise |
| `vendor/cinetic_fx.py` | Unchanged copy of cinetic-studio `scripts/fx.py` (commit `ba59853`) |
| `vendor/cinetic-LICENSE.txt` | Its MIT licence |

Font: Inter (OFL), from `brand/fonts/`. The Commercial Bank logo and name are the bank's trademarks
(see `docs/research/brand-assets/SOURCE.txt`); get the bank's permission before showing this in public.
