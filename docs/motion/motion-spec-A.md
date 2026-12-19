# Motion spec A: reference videos 1–4

## How to read this

**Sources** (first four files in `LC_ALL=C` order, folder `~/Downloads/videos for motion cues`):

| ID | File (shortened) | Size / fps / length | What it shows | Measurement quality |
|---|---|---|---|---|
| V1 | `…Dreamy side hustle… right no (1).mp4` | 720×720, 60 fps, 8.25 s | Dock that morphs into an action menu (dark, "glass") | Good. ±1 frame (17 ms); some duplicated frames |
| V2 | `…Dreamy side hustle… right no.mp4` | 720×720, 60 fps, 28.4 s | Wise splash and auto-playing onboarding | Very good for flat 2D motion |
| V3 | `…curly hair routine… you can (1).mp4` | 720×960, 30 fps, 6.4 s | Hand-held footage: tab bar becomes context bar and account switcher | **Timing only.** Camera moves and the thumb occludes, so no curve fits |
| V4 | `…curly hair routine… you can (2).mp4` | 720×1280, 30 fps, 11.2 s | Fitness dashboard: load, sheets, charts, paywall | Very good. ±1 frame (33 ms) |

**Labels used below**
- **[M] measured**: counted frames or tracked pixels.
- **[F] fitted**: curve or spring fitted to tracked values. RMSE is given as % of travel.
- **[E] estimated**: judged by eye. Tune in prototype.

Frame numbers are 1-based. Time in seconds = (frame − 1) / fps. Springs use mass = 1, so `stiffness` and `damping` go unchanged into Flutter `SpringDescription` and motion's `type: 'spring'`. Pixel values are video pixels; approximate points are given where the phone screen width gives a scale (393 pt assumed).

## Summary

| # | Interaction | Src | Duration | Curve | Banking use |
|---|---|---|---|---|---|
| 1 | Press-swell on action button | V1 | 133 ms | near-linear | Primary "+" |
| 2 | Dock ↔ action menu morph | V1 | ~580 ms settle | two springs | Quick actions |
| 3 | Menu tile press flash | V1 | 100 in / ~550 out | ease-out | Quick-action tiles, keypad |
| 4 | Liquid tab indicator | V1 | ≥ 250 ms | [E] spring | Bottom nav, segmented control |
| 5 | Splash pill reveal | V2 | ~1.0 s | staged | App launch / first run |
| 6 | Auto-advance page slide, step bar, CTA swap | V2 | 485 ms, every 4.0 s | `.42,.05,.57,1` | Onboarding |
| 7 | Ambient hero illustration loops | V2 | 0.7–1.5 s beats | ease-in-out | Onboarding, empty states |
| 8 | Contextual bottom-bar morph | V3 | 300–370 ms | [E] spring | Account / profile context bar |
| 9 | Anchored option popover and state swap | V3 | 200 in / 130 out | fade | Account or card status picker |
| 10 | Staggered dashboard entrance | V4 | ~700 ms | soft ease-out | Home / portal dashboard |
| 11 | Count-up figures | V4 | 600–700 ms (visible) | strong ease-out | Spend totals, summaries |
| 12 | Frosted bottom sheet, open and dismiss | V4 | ~470 / ~350 ms | spring 300 / 34 | Transaction detail, pay flows |
| 13 | Rolling-digit metric swap | V4 | ~130 ms roll | ease-out | Tiles that change meaning by context |
| 14 | Chart wipe-in | V4 | ~400 ms | ease-out | Balance and spending charts |
| 15 | Plan toggle with price roll | V4 | ~170–200 ms | ease | FD term, instalment plan, currency |

## Shared setup

**Flutter**

```dart
final reduce = MediaQuery.disableAnimationsOf(context);

SpringDescription spring(double k, double c) =>
    SpringDescription(mass: 1, stiffness: k, damping: c);

// controller = AnimationController.unbounded(vsync: this);
void springTo(AnimationController c, double to, SpringDescription s) =>
    c.animateWith(SpringSimulation(s, c.value, to, c.velocity));
```

**React** (`motion/react`)

```tsx
import { motion, AnimatePresence, MotionConfig, useReducedMotion } from "motion/react";

// App root: drops transform and layout animation for users who ask; opacity stays.
<MotionConfig reducedMotion="user">…</MotionConfig>
```

`reducedMotion="user"` does not cover blur, width/height, clip-path, number tickers or autoplay. Each needs an explicit `useReducedMotion()` branch.

---

## 1. Press-swell on the action button (V1)

- **Where:** open press f53–61 (0.87–1.00 s); close press f103–110 (1.70–1.82 s).
- **Trigger:** touch down. The morph (#2) starts at about f60, probably on release [E].
- **What moves [M]:** the circular button grows **79 → 102 px (scale 1.29)**, about 53 → 68 pt. Its fill brightens from luminance 22 to 134 out of 255 (roughly a 45% white overlay).
- **Duration [M]:** 8 frames = **133 ms**.
- **Easing [F]:** `cubic-bezier(.60,.12,.46,.51)`, RMSE 1.8%. It is close to linear.
- **Release [M]:** shrinks through rest size to 73 px (0.92) by about f72, then returns to 79 px by about f95.
- **Icon [E]:** "+" rotates 45° into "×" from about f62 to f72 (~170 ms).
- **Banking use:** primary "Pay / Transfer" button.
- **Flutter:** `GestureDetector` `onTapDown` animates scale to 1.29 over 133 ms; on `onTapUp` use `springTo(1.0, spring(240, 16))` [E] for the undershoot. Rotate the icon with `Transform.rotate(angle: t * pi / 4)`.
- **React:** `<motion.button whileTap={{ scale: 1.29 }} transition={{ type: "spring", stiffness: 500, damping: 25 }}>` [E]; icon `animate={{ rotate: open ? 45 : 0 }}`. On a desktop portal use about 1.06; 1.29 is a touch gesture.
- **Reduced motion:** no scale or rotation. Swap the fill colour and the icon immediately.

## 2. Dock ↔ action menu morph (V1)

- **Where:** opens f60–95 (0.98–1.57 s); closes f110–145 (1.82–2.40 s). It repeats several times up to f462.
- **Trigger:** tap "+" (open) or "×" (close).
- **What moves:** the four-tab dock *becomes* the menu panel (11 actions in a 4-column grid). The button stays outside as the close control.

**Geometry [M]**

| State | Width × height (px) | ≈ pt |
|---|---|---|
| Dock | 427 × 80 | 286 × 54 |
| Squash point | 231 × 211 | 155 × 142 |
| Menu overshoot | 457 × 375 | 307 × 252 |
| Menu rest | 431 × 363 | 289 × 244 |

The panel stays horizontally centred and its bottom edge stays near y = 597 (it dips to 612 mid-flight).

**Open timeline [M]** (t = 0 at f60)

| t (ms) | Event |
|---|---|
| 0–80 | Width pinches 427 → 286 and height rises 80 → 98. Dock icons blur and fade out |
| 80–100 | Snaps to the 231 × 211 rounded square, empty |
| 115–215 | Menu content blurs in: blur σ ≥16 px → 11 (f70) → 6.5 (f71) → 4 (f72) → 1 (f73); opacity 0.39 → 1 |
| 315 | Peak overshoot (f79) |
| ~580 | Settled (f95) |

**Springs [F]**
- Height 80 → 363: **stiffness 565, damping 39** (ζ 0.82, start offset 53 ms, RMSE 3.5%).
- Width 231 → 431, from the squash: **stiffness 238, damping 16.5** (ζ 0.53, RMSE 3.9%).

The mismatch is the point: height is nearly critically damped and width is bouncy, which gives the "liquid" feel.

**Close [M][F]**
- Height 363 → 80: f110–123, about **220 ms**. `cubic-bezier(.74,.82,.09,.96)` (RMSE 0.7%), or spring 640 / 40 (RMSE 3.5%).
- Width squashes to 232 (f116), rebounds to **454 (6% over)** at f129, and settles at 427 by f145. Spring **235 / 16** (ζ 0.52, RMSE 3.7%).
- Menu content blurs out in f111–113 (σ 4.5 → 10.5 → ≥16).

- **Stagger:** none. All tiles resolve together.
- **Banking use:** quick actions (Send, Pay bill, Top up, Scan QR, Card freeze). Keep destructive or money-moving actions behind a further confirmation.
- **Flutter:** one `Stack` with a single surface. Drive width and height from two unbounded controllers with `SpringSimulation`; on open, first tween width 427 → 231 (relative) over 80 ms, then spring. Paint with `ClipRRect` and a fixed radius (about 28 pt [E]). Cross-fade the two contents inside, each wrapped in `ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: s, sigmaY: s))`, `s` 10 pt → 0 [E]. Lay contents out at final size and use `FittedBox` or `Transform.scale` so text does not reflow. Cap blur and test on low-end Android.
- **React:** `<motion.div layout>` or explicit `animate={{ width, height }}` with `transition={{ width: { type: "spring", stiffness: 238, damping: 16.5 }, height: { type: "spring", stiffness: 565, damping: 39 } }}`; width keyframes `[dock, squash, menu]` for the pinch. Contents in `<AnimatePresence>` with `initial={{ opacity: 0, filter: "blur(10px)" }} animate={{ opacity: 1, filter: "blur(0px)" }}`, `duration: 0.1, delay: 0.115`. On web portal, use it as a popover menu with overshoot reduced (damping ≥ 30).
- **Accessibility:** move focus into the menu, close on Esc or back, label the button's expanded state.
- **Reduced motion:** no morph, squash or blur. The menu fades in over 150 ms at final size; the dock fades out.

## 3. Menu tile press flash (V1)

- **Where:** "Undo" f282–320 (4.68–5.32 s); "Duplicate" f296–325.
- **Trigger:** tap or drag across a tile. The highlight hands from one tile to the next, which suggests a drag [E].
- **What moves [M]:** tile width about 89 → 119 px (**scale ~1.3**, which includes the glow edge); fill luminance 40 → 218.
- **Duration [M]:** rise about **100 ms** (6 frames); fall about **550 ms** (to f320).
- **Easing [E]:** ease-out both ways.
- **Banking use:** quick-action tiles, PIN keypad feedback (**do not** flash individual PIN keys where shoulder-surfing matters).
- **Flutter:** `AnimationController(duration: 100ms, reverseDuration: 550ms)`, `Curves.easeOut`; scale 1.0–1.15 (gentler than the reference [E]) plus `Color.lerp`.
- **React:** `whileTap={{ scale: 1.15 }}`; on release `transition={{ duration: 0.55, ease: "easeOut" }}` for the background colour.
- **Reduced motion:** colour change only.

## 4. Liquid tab indicator (V1)

- **Where:** f1–16 (0.00–0.25 s). The clip **starts mid-motion**, so the total is at least 250 ms.
- **Trigger:** tab tap (Inbox → Home).
- **What moves:** the selection pill lifts into a lens taller than the bar (about 65 → 90 px against a 76 px bar [M, approximate]), slides about **108 px (72 pt)** [M], refracts the icons under it, then flattens into a faint pill.
- **Easing [E]:** decelerating; try spring 350 / 30.
- **Banking use:** bottom nav, account-type segmented control.
- **Flutter:** `AnimatedPositioned` or a sprung `Transform.translate` pill; add `scaleY` 1 → 1.3 → 1 while travelling. True refraction needs a fragment shader; skip it.
- **React:** shared `layoutId="tab-pill"`, `transition={{ type: "spring", stiffness: 350, damping: 30 }}`.
- **Reduced motion:** the pill jumps; 100 ms colour fade.

## 5. Splash pill reveal (V2)

- **Where:** f1–124 (0–2.05 s). Static logo until f46.
- **Trigger:** automatic after launch.

**Phases [M]**

| Frames | Time | Motion |
|---|---|---|
| 47–72 | 0.77–1.18 s | A dark capsule (~105 pt wide) rises from the bottom edge, decelerating to a stop. An image-filled circle with "↑" trails inside it and catches up by f71 |
| 72–93 | 1.18–1.53 s | Accelerates again and exits the top, covering the logo |
| 78–105 | 1.28–1.73 s | The column widens from 72 px to full screen (270 px), accelerating |
| 105–111 | 1.73–1.83 s | Full-bleed image holds |
| 112–123 | 1.85–2.03 s | Cross-fade to onboarding page 1 |

**Curves [F]**
- Rise 1 (≈400 ms): `cubic-bezier(.65,.94,1,.97)`, RMSE 0.3%. A gentle deceleration.
- Rise 2 (≈315 ms): `cubic-bezier(.52,.43,.63,.60)`, RMSE 0.1%. Nearly linear, slightly eased.
- Widen (≈405 ms): `cubic-bezier(.88,.58,.72,.24)`, RMSE 1.0%. Strong ease-in.
- Cross-fade (≈200 ms): effectively **linear** (opacity rises ~0.1 per frame).

- **Banking use:** first-run brand moment only. Never delay a returning user's path to their balance for this.
- **Flutter:** hand over from the native splash, then one controller (~1300 ms) with `Interval`s; `CustomClipper<Path>` for the capsule over an image. `TweenSequence` for the two rise phases.
- **React:** `motion.div` animating `clipPath: "inset(top right 0 left round 999px)"` with keyframes and `times`.
- **Reduced motion:** logo, then a 200 ms cross-fade.

## 6. Onboarding auto-advance: page slide, step bar, CTA swap (V2)

- **Where:** slides start at f366, 608, 846, 1086, 1326 (6.08, 10.12, 14.08, 18.08, 22.08 s).
- **Trigger [M]:** timer. Starts are 4.0 s apart (238–242 frames).
- **What moves [M]:** illustration and headline slide left **together**, a full screen width, with **no parallax or stagger**. The button stays fixed.
- **Duration [M]:** 29 frames = **~485 ms**.
- **Easing [F]:** **`cubic-bezier(.42,.05,.57,1)`, RMSE 0.1%**. In practice this is standard ease-in-out. This is the most reliable fit in this document.
- **Step bar [M]:** one thin line that **steps** by 1/6 of its width per page (about 34 → 73 → 112 → 151 → 189 → 227 px) during the slide, on the same timing. It does not fill continuously.
- **CTA swap [M]:** on the last slide (f1328–1356) "Get started" cross-fades into "Log in / Register / Sign in with Apple" over the same ~480 ms, in place. The "Check our rates" link fades as its pages change.
- **Banking use:** onboarding, feature tour, product carousel.
- **Flutter:** `PageController.animateToPage(i, duration: const Duration(milliseconds: 485), curve: const Cubic(.42,.05,.57,1))` on a 4 s `Timer`; `AnimatedFractionallySizedBox` for the bar; `AnimatedSwitcher` for the CTA.
- **React:** `animate={{ x: `${-index * 100}%` }} transition={{ duration: 0.485, ease: [0.42, 0.05, 0.57, 1] }}`; bar `animate={{ scaleX: (index + 1) / n }}` with `originX: 0`.
- **Accessibility (ours, not from the video):** stop autoplay on any touch, hover or focus, and offer pause and swipe. WCAG 2.2.2 requires a pause control for motion lasting over 5 s. 4 s is short for reading; use 6 s or more.
- **Reduced motion:** no autoplay. Manual paging with a 150 ms cross-fade.

## 7. Ambient hero illustration loops (V2)

Pre-rendered 3D art. These are beats to brief an illustrator with, not something to rebuild in code.

| Slide | Frames | Behaviour |
|---|---|---|
| Jars | f125–365 | Jars bob and tilt; coins drop in one after another [E] |
| Paper plane | f394–600 | Slow continuous rock and drift, a few degrees [E] |
| Bar stacks | f872–1080 | Heights retarget every **2.0 s** (f887, f1005) [M]; each change ~**800 ms** |
| Lock | f1120–1185 | On entry, unlatches and spins in 3D for ~1.0 s, then drifts slowly |
| Globe and coins | f1370–1700 | Coins stream out one by one over ~1.5 s, then orbit |

- **Bar easing [F]** (tallest bar, 144 → 89 px): `cubic-bezier(.39,.23,0,.95)` over ~880 ms (RMSE 0.7%), or spring **120 / 24** (ζ ≈ 1.1, no overshoot).
- **Banking use:** onboarding, empty states, savings-goal or security screens. The lock beat suits "biometrics enabled".
- **Flutter:** Rive or Lottie; bars as `TweenAnimationBuilder` with the cubic above.
- **React:** `@rive-app/react-canvas` or `lottie-react`; bars `motion.rect animate={{ height }}`.
- **Reduced motion:** show a static poster frame. Pause when off screen.

## 8. Contextual bottom-bar morph (V3)

All timings ±33 ms; geometry not measured.

| Step | Frames (s) | Change | Duration |
|---|---|---|---|
| A. Tabs → community bar | 9–20 (0.27–0.63) | "Members / Chats / Activity" becomes bell + community pill + avatar | ~370 ms |
| B. → account bar | 40–53 (1.30–1.73) | Press on avatar; community pill shrinks to a round avatar, user pill and status button split out | ~330 ms after ~100 ms press |
| C. → community bar | 144–154 (4.77–5.10) | Reverse of B | ~300 ms |
| D. → tab bar | 155–164 (5.13–5.43) | Tabs return; the two avatars collapse into one small cluster at the right | ~300 ms |

- **What moves:** each shape stretches, merges and splits like liquid (metaball). Labels and icons blur heavily mid-flight and sharpen at the end. The bell stays put in B, a fixed anchor.
- **Page behind:** cross-fades over about **150–200 ms** (opacity by frame, step C: 0, .33, .62, .78, .92) [M, approximate].
- **Easing [E]:** spring about 400 / 32 with slight overshoot.
- **Stagger [E]:** pieces arrive within 1–2 frames of each other, leading side first.
- **Banking use:** switch between personal, joint and business profiles from the bottom bar, keeping the current profile always visible. Show an unmistakable label after the switch so money is not sent from the wrong account.
- **Flutter:** `Stack` of `AnimatedPositioned` / sprung `Rect`s keyed per element, or `Hero`-like shared elements; blur with `ImageFiltered`. Metaball merging needs a blur + alpha-threshold shader; skip it and use plain shape morphs.
- **React:** `layout` + `layoutId` per element inside `<LayoutGroup>`, `AnimatePresence mode="popLayout"`, spring 400 / 32; `filter: blur(8px → 0)` on contents.
- **Reduced motion:** 150 ms cross-fade between bar states.

## 9. Anchored option popover and state swap (V3)

- **Where:** open f70–76 (2.30–2.50 s); select and close f98–103 (3.23–3.40 s).
- **Trigger:** tap the status button in the user pill; tap an option (Online, Idle, Do Not Disturb, Invisible).
- **Open [M]:** opacity by frame 0, .05, .33, .62, .87, 1 = about **200 ms**. No clear travel or scale (rows stayed within a couple of pixels, which is camera drift).
- **Close [M]:** opacity 1, .83, .45, .11, 0 = about **130 ms**.
- **State swap [M]:** the status button cross-fades to the chosen icon and colour, and the subtitle "Invisible" → "Idle", over ~130 ms, overlapping the close.
- **Stagger:** none.
- **Banking use:** card status (Active, Frozen, Online-only), balance privacy, default account.
- **Flutter:** `OverlayPortal` + `CompositedTransformFollower`; `FadeTransition` 200 ms in / 130 ms out; `AnimatedSwitcher` for icon and label.
- **React:** `AnimatePresence`, `initial={{opacity:0, scale:0.96}}` (the 0.96 is our addition), `transition={{duration:0.2}}`, `exit={{opacity:0, transition:{duration:0.13}}}`. Use an accessible menu primitive.
- **Reduced motion:** keep the fades; drop any scale.

## 10. Staggered dashboard entrance (V4)

- **Where:** f19–45 (0.60–1.47 s). Blank screen with tab bar before that.
- **Trigger:** first data render.
- **What moves [M]:** cards **fade in and rise about 24–28 px (≈ 20 pt)**. The tab bar never moves.
- **Stagger [M, approximate]:** top to bottom, about **1 frame (30–50 ms)** per section: hero card, stat row, activity grid, chart cards.
- **Opacity [F]:** spring **38 / 11** (ζ 0.88), or `cubic-bezier(.29,.45,.34,1)` over ~860 ms (RMSE 0.4%). About 90% by 500 ms after onset.
- **Rise [F]:** spring **25 / 7.6** (ζ 0.76), or `cubic-bezier(.42,.37,.36,.68)` over ~660 ms (RMSE 0.6%).
- **Banking use:** home dashboard and portal overview. Play **once per session**, not on every tab return.
- **Flutter:** one controller (~800 ms), per-section `Interval(i * .05, …, curve: Cubic(.29,.45,.34,1))`, `FadeTransition` + `Transform.translate(offset: Offset(0, 20 * (1 - t)))`.
- **React:** parent `variants` with `staggerChildren: 0.04`; child `hidden: {opacity: 0, y: 20}`, `show: {opacity: 1, y: 0, transition: {duration: 0.6, ease: [0.29,0.45,0.34,1]}}`.
- **Reduced motion:** single 150 ms fade, no rise or stagger.

## 11. Count-up figures (V4)

- **Where:** f19–42 (0.60–1.37 s); again in sheets (f85–105).
- **Trigger:** with the entrance.
- **Values [M]** (lbs tile, final 364.9k; frames 20–41): 124.0, 168.6, 203.1, 234.1, 260.3, 282.2, 300.4, 315.4, 327.5, 337.2, 344.8, 350.7, 355.2, 358.5, 360.8, 362.4, 363.5, 364.3, 364.6, 364.8, 364.8, 364.9.
- **Curve [F]:** `cubic-bezier(.27,1.09,.83,.97)` over **~610 ms** (RMSE 0.1%). About the same as ease-out-quint over 0.95 s (RMSE 0.3%), whose long tail is invisible after rounding.
- **All tiles and card values start and finish together.**
- **Banking use:** monthly spend, savings progress, rewards. **Do not** count up available balance, transfer amounts, fees or anything a person confirms: intermediate numbers read as real ones.
- **Flutter:** `TweenAnimationBuilder<double>(duration: 610ms, curve: Cubic(.27,1.09,.83,.97))`; `FontFeature.tabularFigures()`; round and format inside the builder. Clamp to the target, since y1 > 1 can overshoot by a hair.
- **React:** `animate(0, target, { duration: .61, ease: [.27,1.09,.83,.97], onUpdate: v => el.textContent = fmt(Math.min(v, target)) })`; `font-variant-numeric: tabular-nums`; give screen readers only the final value.
- **Reduced motion:** show the final value immediately.

## 12. Frosted bottom sheet: open and dismiss (V4)

- **Where:** open f78–93 (2.57–3.07 s), f158–173 (5.23–5.73 s), and paywall ~f250–264 (8.30–8.77 s). Dismiss f124–136 (4.10–4.50 s), and again about f200–230.
- **Trigger:** tap a stat card or an upgrade entry; dismiss by swipe or outside tap (no touch indicator, so [E]).

**Position [M]** (grab-handle y, open 1): 1262 (off screen), 1195, 1066, 937, 830, 755, 701, 669, 648, 635, 627, 622, 619, 618, 617, 616. Open 2 matches.

- **Open [F]:** **spring 300 / 34** (two runs: 284/32.3 and 322/35.7; ζ 0.96–0.99; RMSE 0.1–0.3%). Bezier form: `cubic-bezier(.31,.87,.29,1)`, ~470 ms.
- **Dismiss [F]:** spring **280 / 32** (ζ 0.95, RMSE 1.0%), or `cubic-bezier(.44,.99,.57,.92)`, ~340 ms (RMSE 0.6%).
- **Scrim [M]:** background luminance 238 → 184, so **black at about 23%**. It fades in with the travel (f79–86) and out on dismiss (f125–133).
- **Material [E]:** translucent white, about 80–85% opacity, over a backdrop blur of σ ≈ 8–10 px (6–7 pt). Corner radius ≈ 28 pt. The bottom tab bar is covered.
- **Content [E]:** begins fading in about 250 ms after the sheet starts (f86) and is full by about f95 (~300 ms fade, slightly blurred at first).
- **Banking use:** transaction detail, card controls, payee picker. Use an opaque or near-opaque surface where amounts are shown; busy content bleeding through hurts legibility.
- **Flutter:** `showModalBottomSheet` cannot take a spring directly. Write a `PopupRoute` or use `DraggableScrollableSheet` with a controller driven by `SpringSimulation`, passing fling velocity. `barrierColor: Colors.black.withValues(alpha: .23)`; `BackdropFilter(filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7))` inside a `ClipRRect`.
- **React:** `motion.div initial={{y:"100%"}} animate={{y:0}} exit={{y:"100%"}} transition={{type:"spring", stiffness:300, damping:34}}` with `drag="y"`, `dragConstraints={{top:0}}`; `backdrop-filter: blur(7px)`. In the portal use a right-hand drawer with the same spring. Trap focus and close on Esc.
- **Reduced motion:** no slide; sheet and scrim fade over 150 ms.

## 13. Rolling-digit metric swap (V4)

- **Where:** tiles behind the sheet, f83–105 (2.73–3.47 s); reverse f170–185.
- **Trigger:** sheet opening changes the tiles' context (workouts / sets / lbs → hours / reps / max lbs).
- **What moves:** glyphs roll vertically per digit with blur (~**130 ms**, f83–87) [E]; labels and icons cross-fade (f86–90); values then count up.
- **Count curve [F]** (max lbs → 380): `cubic-bezier(.28,1.01,.65,.98)`, **~670 ms**, RMSE 0.1%.
- **Banking use:** summary tiles that switch period or account. Always cross-fade the label too.
- **Flutter:** per-character `AnimatedSwitcher` with `SlideTransition` + fade inside `ClipRect`.
- **React:** per-digit `AnimatePresence mode="popLayout"`, `initial={{y:"60%",opacity:0,filter:"blur(4px)"}}`, `exit={{y:"-60%",opacity:0}}`, 130 ms.
- **Reduced motion:** swap text with a 100 ms fade.

## 14. Chart wipe-in (V4)

- **Where:** bar chart f88–96 (2.90–3.17 s); line chart ~f165–176 (5.47–5.83 s); dashboard sparklines f22–28.
- **Trigger:** container appears.
- **What moves [M]:** a **left-to-right clip reveal**. Bars are not grown from the baseline: partial bar widths are visible mid-wipe. Value labels fade in just after.
- **Duration and curve [F]:** line chart `cubic-bezier(.52,.88,.71,.90)`, **~370–400 ms** (RMSE 0.5%; the first 40% is hidden by the sheet fade, so the onset is approximate). Ease-out.
- **Banking use:** balance trend, spending by day, portfolio.
- **Flutter:** `ClipRect(child: Align(alignment: Alignment.centerLeft, widthFactor: t, child: chart))`, or trim with `PathMetric.extractPath` in a `CustomPainter`.
- **React:** `initial={{clipPath:"inset(0 100% 0 0)"}} animate={{clipPath:"inset(0 0% 0 0)"}} transition={{duration:.4, ease:"easeOut", delay:.15}}`.
- **Reduced motion:** chart appears complete.

## 15. Plan toggle with price roll (V4)

- **Where:** yearly → monthly f294–299 (9.77–9.93 s); back again about f310–331.
- **Trigger:** tap the other plan card.
- **What moves [M]:** selection border and check **cross-fade** between cards (they do not slide). In "$14.99/yr" → "$1.99/mo", only the changed digit rolls upward and out; "$1" and ".99" stay. The suffix, caption, CTA label and legal text cross-fade. The CTA container is still.
- **Duration [M]:** 5–6 frames = **170–200 ms**.
- **Easing [E]:** ease-in-out.
- **Banking use:** fixed-deposit term, instalment plan, loan tenure, currency toggle.
- **Flutter:** `AnimatedContainer` border (180 ms); keyed per-character `AnimatedSwitcher` (key by place value from the right, so unchanged digits stay).
- **React:** same keying with `AnimatePresence`; `transition={{duration:.18}}`; announce the new price with `aria-live="polite"`.
- **Reduced motion:** instant swap or 100 ms fade, no roll.

---

## Cross-cutting recommendations (our suggestions, not observations)

| Token | Value | From |
|---|---|---|
| `motion.sheet` | spring 300 / 34 | #12 |
| `motion.morph.height` | spring 565 / 39 | #2 |
| `motion.morph.width` | spring 238 / 17 (tone down to 300 / 28 for banking) | #2 |
| `motion.page` | 485 ms, `.42,.05,.57,1` | #6 |
| `motion.enter` | 600 ms, `.29,.45,.34,1`, stagger 40 ms, rise 20 pt | #10 |
| `motion.fade.in / out` | 200 / 130 ms | #9 |
| `motion.press` | 100–133 ms | #1, #3 |

- Keep bounce for navigation chrome. Amounts, confirmations and errors should not bounce.
- Never block input while an animation settles.
- Blur is the costliest effect here. Profile on a low-end Android device and provide a flat fallback.
- V1, V3 and V4 use iOS-style "glass" materials. They will not look or perform the same in Flutter or React without extra work.

## What was not measured

- Refraction and metaball shading (#4, #8): described only.
- Exact blur radius on sheets, corner radii and material opacity: by eye.
- V3 geometry and springs: camera motion makes pixel tracking unreliable.
- Touch-down moments are inferred; only V3 shows a finger.
- The start of the V1 tab switch is cut off.
- 3D illustration motion in V2 (#7) is pre-rendered and only roughly timed.
