# Demo videos

Three demo videos for the ComBank Refresh concept. **Unofficial redesign concept, demo data only.**
Plan: [docs/video/plan.md](../docs/video/plan.md). No app footage is recorded yet, so videos show
placeholders where clips will go.

## What you need

- Node.js 22.19 or newer
- ffmpeg and ffprobe
- Python 3 with numpy

No account and no sign-in. HyperFrames is installed only inside this folder.

## Setup

```sh
cd videos
npm ci           # installs the pinned HyperFrames into videos/node_modules
npm run setup    # builds the compositions and makes the music and sounds
npm run smoke    # 10 second test video: renders/smoke.mp4
```

The first render downloads a headless Chrome into `~/.cache/hyperframes` (outside this folder).

## Render

```sh
npm run render -- a              # renders/a-product-film.mp4   (75 s, 60 fps)
npm run render -- b              # renders/b-five-moments.mp4   (120 s, 30 fps)
npm run render -- c              # renders/c-in-the-details.mp4 (100 s, 60 fps)
npm run render -- a --draft      # faster, lower quality
npm run render -- a --strict     # stop if a clip is missing or too short (use for final videos)
```

Every render ends with a loudness pass: about -16 LUFS, true peak -1.5 dB.

## Files

| Path | What it is |
|---|---|
| `scenes.json` | Timings, on-screen text, clips and sound cues. **Edit this to change a video.** |
| `scripts/build.mjs` | Turns `scenes.json` into the HTML compositions (generated, not committed) |
| `scripts/synth.py` | Makes the music beds and sound effects in `audio/out/` |
| `scripts/render.mjs` | Builds, renders and sets loudness |
| `scripts/hf.mjs` | Runs HyperFrames with telemetry and updates off; blocks sign-in, share and cloud commands |
| `brand/` | Shared styles, animation helpers and the Inter font |
| `before/` | Grey-box drawings of the current app |
| `footage/` | Your recordings (git-ignored) |

Do not run `npx hyperframes` directly. Use the npm scripts, so telemetry stays off.

## Footage

Put clips in `footage/` with these names. Use H.264 MP4, constant 60 fps. iOS clips are 1206×2622.
Web clips are 16:9, 1920×1080 or larger. A longer clip is fine; only the start is used.
`npm run build` prints this list from `scenes.json`, which is the source of truth.

| Clip | Minimum seconds | Used in |
|---|---|---|
| `M01-light` | 8 | A |
| `M02-light` | 20 | A, B, C |
| `M02-dark` | 10 | A, C |
| `M03-light` | 6 | A |
| `M03-dark` | 6 | C |
| `M03-slow-dark` | 8 | C |
| `M04-light` | 8 | A, B |
| `M04-dark` | 6 | C |
| `M04-slow-dark` | 8 | C |
| `M05-light` | 10 | A, B |
| `M05-dark` | 12 | C |
| `M06-light` | 16 | B |
| `M07-light` | 7 | A, B |
| `M10-dark` | 4 | A |
| `M11-light` | 12 | B |
| `M11-dark` | 4 | C |
| `M12-light` | 8 | B |
| `M12-dark` | 5 | C |
| `W01-light` | 5 | B |
| `W02-light` | 10 | A, C |
| `W02-dark` | 10 | A, C |
| `W03-light` | 3 | A |
| `W03-dark` | 2 | C |
| `W03-slow-dark` | 4 | C |
| `W04-light` | 7 | A, B |
| `W09-dark` | 4 | C |
| `W11-dark` | 5 | C |
| `W12-web-dark` | 4 | C (reduced motion, web) |
| `W12-ios-dark` | 4 | C (reduced motion, iOS) |

- `-slow-` clips: record with animations slowed 4 times (Flutter `timeDilation = 4`, browser animation
  speed 25%). The video plays them at normal speed, so slow motion stays smooth.
- Light and dark pairs (`M02`, `W02`) must use the same script, so the wipe between them lines up.
- Touch dots (optional): add `footage/<clip>.taps.json`, for example `[{"t": 1.2, "x": 0.5, "y": 0.8}]`.
  `t` is seconds into the clip; `x` and `y` run from 0 to 1.
- Never put screenshots or recordings of the real app in this folder.

## Still to do before a final render

- Record the footage, then render with `--strict`.
- Video C: add spring values and a code excerpt, copied from the released app source.
- Cuts follow the plan's times. They are not yet snapped to the music beat.
- Watch each video frame by frame: no real data, no debug banners, all labels present.

## Licences and credits

| Item | Licence |
|---|---|
| [HyperFrames](https://github.com/heygen-com/hyperframes) 0.10.51 | Apache-2.0 (installed by npm, not copied here; it has its own third-party parts) |
| Inter font, `brand/fonts/` | SIL Open Font License 1.1, see `brand/fonts/OFL.txt` |
| Music and sound effects | Made by `scripts/synth.py` for this project. No samples or downloaded tracks |
| Drawings in `before/` | Made for this project. Fictional content |
| Commercial Bank logo | **Trademark of Commercial Bank of Ceylon PLC.** Not covered by any licence here. Copied at build time from `docs/research/brand-assets/` (see `SOURCE.txt`). Do not redraw, recolour or reuse it |

No GSAP, stock footage, stock music or system voices are used. This project is not made or approved by
the bank. Get the bank's permission before showing these videos in public.
