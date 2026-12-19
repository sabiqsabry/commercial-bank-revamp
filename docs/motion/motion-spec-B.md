# Motion spec B: the last four reference videos (`LC_ALL=C` order)

## Sources

All in `~/Downloads/videos for motion cues/`. Every file starts with `From Klickpin.com- From beginner to obsessed … using simple ideas you can`; only the suffix differs.

| ID | Suffix | Size, fps, length | Content |
|----|--------|-------------------|---------|
| V1 | ` (3).mp4` | 720×510, 30, 6.33 s | Fitness widget and ring gauge |
| V2 | ` (4).mp4` | 1280×960, 30, 19.03 s | POS / payments app on a 3D phone mock-up |
| V3 | ` (5).mp4` | 720×720, 60 (UI mostly updates at 30), 33.35 s | Travel app onboarding |
| V4 | `.mp4` (no number) | 640×1136, 29.97, 5.27 s | Shoe shop: carousel and detail transition |

## How to read the numbers

- **Measured**: tracked in pixels across full-rate frames, then least-squares fitted. `rmse` is on 0 to 1 progress.
- **Counted**: start and end frames read by eye or from frame differences. Expect ±2 frames (±67 ms).
- **Estimated**: judged by eye, or a design recommendation. Treat as a starting point.
- Time is `(frame − 1) / fps`, frames numbered from 1.
- These are design showreels, not production apps. Several are slower than a banking UI should be. Each entry gives the reference value and, where it differs, a **Use** value (a recommendation, not a measurement).
- V2's camera moves and cuts, and the frosted-glass shape that passes the phone (13.0 to 14.2 s), are 3D scene effects. They are not specified here.

## Suggested shared tokens (recommendation derived from the measurements)

| Token | Value | From |
|-------|-------|------|
| `fade` | 200–300 ms linear | B8, B12, C3 (references run 400–600 ms) |
| `stagger` | 60 ms (references: 200–270 ms) | B2, C7 |
| `move` | 500 ms `cubic-bezier(0.33, 0.07, 0.24, 1)` | D1 |
| `push` | 500 ms `cubic-bezier(0.4, 0, 0.2, 1)` | B7 (reference about 750 ms) |
| `sheet` | spring k=350, c=38, m=1 | C9 |
| `hero` | spring k=128, c=23 (critical) or 500 ms `move` | C5, D2 |

Reduced-motion detection:
- Flutter: `final reduce = MediaQuery.disableAnimationsOf(context);`
- React (`motion/react`): `<MotionConfig reducedMotion="user">` at the root covers transforms and layout only. Path drawing, number rolls, canvas effects and timers need `useReducedMotion()` checks of their own.

---

# A. Progress and numbers (V1)

## A1. Ring gauge fill
- **Source:** V1, 0.00–5.70 s (frames 1–172).
- **What moves:** a gradient arc (yellow to orange-red, round caps) sweeps clockwise from about 10 % to 100 % over a dark track. No scale, opacity or blur change.
- **Trigger:** autoplay.
- **Duration:** about 6000 ms (measured).
- **Easing (measured):** `cubic-bezier(0.45, 0, 0.63, 0.94)`, D=5810 ms, rmse 0.0008. Plain `ease-in-out (0.42,0,0.58,1)` over 6000 ms also fits (rmse 0.005).
- **Use:** 800–1000 ms, same curve (estimated).
- **Banking:** savings goal, budget used, credit utilisation, loan repaid.
- **Flutter:** `TweenAnimationBuilder<double>` + `CustomPainter` with `drawArc`, `SweepGradient`, `StrokeCap.round`; curve `Cubic(0.45, 0, 0.63, 0.94)`. Wrap in `RepaintBoundary`.
- **React:** SVG `<motion.circle initial={{pathLength:0}} animate={{pathLength:value}} transition={{duration:0.9, ease:[0.45,0,0.63,0.94]}}/>`. SVG cannot run a gradient along an arc; use a linear gradient (which is what the reference looks like) or a conic-gradient mask.
- **Reduced motion:** draw the final arc immediately.

## A2. Linear progress bar with handle
- **Source:** V1, 0.00–6.0 s.
- **What moves:** fill width grows; a white vertical cap rides the leading edge (x 66→313 px).
- **Trigger:** autoplay, in parallel with A1.
- **Duration:** about 6050 ms (measured).
- **Easing (measured):** `cubic-bezier(0.04, 0.07, 0.59, 1)`, rmse 0.0008. Nearly linear at the start, decelerating at the end. It differs from the ring's curve.
- **Use:** 800 ms. For consistency, pick one curve for A1 and A2 (estimated).
- **Banking:** daily transfer limit used, card spend against limit, upload progress.
- **Flutter:** `FractionallySizedBox` inside a `TweenAnimationBuilder`, `Cubic(0.04, 0.07, 0.59, 1)`.
- **React:** animate `scaleX` on the fill (`originX: 0`) and translate the cap separately so the cap is not distorted.
- **Reduced motion:** final width, no animation.

## A3. Odometer digit roll
- **Source:** V1, 0.63–6.0 s. Percentage (10→100), step count, BPM, km/min/kcal.
- **What moves:** only changed digits. The old glyph exits upward while the new one rises from below, in a clipped line box. Pure translation: no fade, no blur.
- **Trigger:** value change.
- **Duration (measured):** 600 ms per step (18 frames). Steps run back to back, so the percentage is almost always moving. The `2` glyph travels 63 px for a 38 px cap height (about 1.65× cap height).
- **Easing (measured, incoming glyph):** `cubic-bezier(0, 0, 0.58, 1)` (ease-out), rmse 0.003.
- **Stagger (counted):** on 90→100 %, the following characters start a few frames after the leading one, a left-to-right wave. The exact offset was not measured; use about 40 ms (estimated).
- **Use:** 350 ms, one roll straight to the target. Do not tick through intermediate values.
- **Banking:** balance after refresh or transfer, amount entry, FX rate updates, reward points.
- **Flutter:** one `ClipRect` per digit holding a `Stack` of two `Text`s driven by `SlideTransition` (`Curves.easeOut`), with `FontFeature.tabularFigures()`. `animated_flip_counter` is an off-the-shelf option.
- **React:** `@number-flow/react`, or per-digit `<AnimatePresence mode="popLayout">` with `y: '100%' → '0%' → '-100%'`; `font-variant-numeric: tabular-nums`.
- **Reduced motion:** swap the text instantly. In both cases expose only the final value to screen readers.

## A4. Self-drawing sparkline loop
- **Source:** V1, 0.33–6.3 s (small line beside the step count).
- **What moves:** a stroke draws left to right, holds, then clears in one frame and restarts.
- **Trigger:** loop.
- **Timing (measured):** period exactly 2000 ms (60 frames): draw about 1200 ms, hold about 470 ms, blank about 330 ms.
- **Easing:** close to linear in x, about 2 px/frame (measured; no curve fitted).
- **Banking:** account trend thumbnail. Draw **once** on load in 700 ms (estimated); never loop a financial chart.
- **Flutter:** `PathMetric.extractPath(0, length * t)` in a `CustomPainter`.
- **React:** `<motion.path initial={{pathLength:0}} animate={{pathLength:1}} transition={{duration:0.7, ease:'linear'}}/>`.
- **Reduced motion:** static full line.

## A5. Looping activity glyph
- **Source:** V1, whole clip (walking/running figure in a circle).
- **What moves:** a character animation inside a fixed circular badge.
- **Timing (measured):** 800 ms loop (24 frames), with a 400 ms half-cycle.
- **Banking:** only as a small "in progress" mascot or processing indicator.
- **Implementation:** Lottie or Rive (`lottie` for Flutter, `lottie-react` for web).
- **Reduced motion:** show one still frame.

---

# B. Payments flow (V2)

Sizes are not given in px for V2: the screen is shown in perspective.

## B1. Splash logo zoom into app
- **Source:** V2, 0.60–1.00 s (frames 19–31).
- **What moves:** the white logo scales up until it overflows the screen, while the purple background cross-fades to white.
- **Trigger:** splash complete.
- **Duration:** scale about 400 ms; background fade about 167 ms (frames 26–31, linear). Both measured.
- **Scale (measured):** 1, 1.03, 1.15, 1.36, 1.68, 2.13, 2.76, 3.61 at frames 19–26. Accelerating ease-in; beyond 3.6× the logo is clipped and about 9× by the end (estimated). Suggested curve `cubic-bezier(0.55, 0, 1, 0.45)` (estimated, not fitted).
- **Banking:** cold start or post-biometric reveal. Keep under 500 ms and never delay the home screen for it.
- **Flutter:** `ScaleTransition` + `FadeTransition` in a custom splash route, `Curves.easeInCubic`.
- **React:** `motion.div` `animate={{scale:8, opacity:0}}` with `ease:[0.55,0,1,0.45]`.
- **Reduced motion:** 150 ms cross-fade.

## B2. Staggered home entrance
- **Source:** V2, 1.23–2.43 s (frames 38–74).
- **What moves:** account card, then action tiles, then transaction rows fade in. No translation or scale detected.
- **Trigger:** screen mount.
- **Duration (measured):** each element 600 ms, **linear** opacity (card and rows).
- **Stagger (measured):** 200 ms. Onsets at about frames 38, 44, 50, 56 (card, row 1, row 2, row 3). The centre "+" button jumps to about 45 % in 2 frames, then finishes linearly.
- **Use:** 250 ms fade, 60 ms stagger, at most 6 staggered items.
- **Banking:** dashboard first load, account list.
- **Flutter:** `flutter_animate`: `.animate(interval: 60.ms).fadeIn(duration: 250.ms)`.
- **React:** parent `variants` with `staggerChildren: 0.06`, child `opacity 0→1, ease:'linear'`.
- **Reduced motion:** no stagger; one 150 ms fade for the whole screen.

## B3. Card carousel scroll
- **Source:** V2, 2.97–4.17 s (frames 90–126).
- **What moves:** account cards slide sideways; neighbours peek at the edge. Everything below stays still.
- **Trigger:** swipe (scripted here).
- **Duration:** about 1200 ms (counted).
- **Easing:** slow start, steadily accelerating (measured displacement per 2 frames on one card: 3.2, 3.6, 4.0, 4.7, 5.4, 6.1, 7.3, 8.4, 10, 12.6 px). It runs straight into B4, so there is no settle to fit. **Take carousel physics from D1 instead.**
- **Banking:** card and account switcher.
- **Implementation / reduced motion:** see D1.

## B4. Horizontal screen push with content fade
- **Source:** V2, 4.17–4.90 s (frames 126–148).
- **What moves:** old screen content slides left and out; the new screen's content fades in (B5). The CTA arrives first, from the lower right.
- **Trigger:** tap on the centre action.
- **Duration:** about 650 ms (counted). Easing not fitted; it looks ease-in-out (estimated).
- **Use:** 350 ms `cubic-bezier(0.4, 0, 0.2, 1)`.
- **Banking:** entering transfer or bill-pay flows.
- **Flutter:** `PageRouteBuilder` with `SlideTransition` + `FadeTransition`, or `SharedAxisTransition(horizontal)` from `animations`.
- **React:** `<AnimatePresence mode="popLayout">`, exit `x:'-30%', opacity:0`.
- **Reduced motion:** cross-fade, no slide.

## B5. Staggered form/list fade-in
- **Source:** V2, 4.53–5.47 s (frames 137–165).
- **What moves:** item rows and their − / + controls fade in from top to bottom.
- **Duration (measured):** about 500–600 ms each, linear.
- **Stagger:** about 100–200 ms (measured onsets of the second and third control: frames 144 and 147; rows visibly trail by more). Moderate confidence because of camera drift.
- **Use / implementation / reduced motion:** as B2.

## B6. Stepper press, button enable, total update
- **Source:** V2, 5.97–7.13 s (frames 180–215).
- **What moves:**
  1. The pressed "+" drops to a pale tint with a grey touch circle, then recovers.
  2. The count changes 0→1.
  3. The CTA goes from grey-lavender to solid purple.
  4. "$0.00" fades out and the new totals fade in.
- **Trigger:** tap "+".
- **Durations (counted):** press dip about 100 ms in, slow recovery of up to 1 s; CTA colour change about 500 ms (frames 181–196); totals cross-fade about 600 ms (frames 196–215), starting after the button change.
- **Use:** press 80 ms in and 160 ms out; CTA colour 200 ms; totals 200 ms or an A3 roll. Update totals immediately, without the delay.
- **Banking:** amount or quantity steppers, enabling "Continue" once a form is valid.
- **Flutter:** `AnimatedContainer` for CTA colour, `AnimatedSwitcher` (keyed by value) for totals.
- **React:** `animate={{backgroundColor}}`, `whileTap={{opacity:0.4}}`, `AnimatePresence` for totals.
- **Reduced motion:** colour and opacity changes may stay (no movement); make them 100 ms or instant.

## B7. Vertical push to the payment step
- **Source:** V2, 8.70–9.47 s (frames 262–285).
- **What moves:** a full purple screen rises from the bottom and pushes the old white screen up and out as one strip.
- **Trigger:** tap "Proceed to payment".
- **Duration:** about 750 ms (measured).
- **Easing (measured):** `cubic-bezier(0.4, 0, 0.2, 1)`, D about 720–780 ms, rmse 0.005–0.01. The fit is camera-corrected and the end position assumed.
- **Use:** 500 ms, same curve.
- **Banking:** move from "review" to "authorise", a clear change of mode.
- **Flutter:** custom route sliding both pages (`Offset(0,1)→0` and `0→Offset(0,-1)`), `Curves.fastOutSlowIn`.
- **React:** two siblings in `AnimatePresence`, `y:'100%'→0` and `0→'-100%'`, `ease:[0.4,0,0.2,1]`.
- **Reduced motion:** 150 ms cross-fade.

## B8. Status card fade-in with line-drawn icon
- **Source:** V2, 9.07–10.0 s (frames 273–300).
- **What moves:** a white card fades in during the end of B7 (a slight upward offset, estimated); its icon outline then draws itself on.
- **Duration (counted):** card about 550 ms (frames 273–290), near linear; icon stroke about 750 ms (frames 277–300).
- **Use:** card 250 ms, stroke 500 ms.
- **Banking:** "card reader / NFC ready", "biometric ready", "device linked".
- **Flutter:** `FadeTransition`; icon in Rive/Lottie or `PathMetric` trim.
- **React:** `motion.path` `pathLength 0→1`.
- **Reduced motion:** card and complete icon appear with a 100 ms fade.

## B9. Card-to-keypad swap and amount entry
- **Source:** V2, 10.87–12.37 s (frames 327–372).
- **What moves:** the status card fades out; keypad, currency symbol and CTA fade in. On each key press a translucent circle grows behind the key and fades slowly, and the digit fades into the amount.
- **Durations (counted):** card out about 230 ms; keypad in about 130 ms; symbol about 270 ms; CTA about 300 ms (frames 339–348); each digit about 300 ms; key circle grows to roughly 2× in about 200 ms and lingers about 1 s.
- **Cadence:** keys pressed about 360 ms apart (scripted).
- **Use:** key circle 120 ms in and 250 ms out; digit 120 ms. Entry must never lag typing.
- **Banking:** transfer amount, PIN pad (for PIN show only dots, and consider no per-key highlight in public settings).
- **Flutter:** `InkResponse` for the circle, `AnimatedSwitcher` / `AnimatedSize` for the amount.
- **React:** `whileTap` plus a pseudo-element ripple; `AnimatePresence` per character with `layout`.
- **Reduced motion:** instant digit; static pressed state.

## B10. Success icon morph (ring → square → tick)
- **Source:** V2, 13.63–14.87 s (frames 410–447).
- **What moves:** "$165" and caption fade in; a double ring rotates while morphing into a rounded square; the inner circle then un-draws and re-forms as a tick.
- **Trigger:** payment accepted.
- **Durations (counted):** ring→square with rotation about 500 ms (frames 413–427); inner circle un-draw about 370 ms (427–438); tick formed about 270 ms (438–446). Total about 1.1 s.
- **Easing:** rotation visibly decelerates (estimated `easeOutCubic`).
- **Use:** 600 ms total.
- **Banking:** transfer or bill payment success. Show it only after the server confirms.
- **Implementation:** author once in Rive or Lottie and play in both apps. A hand-built version needs a border-radius tween plus path trim.
- **Reduced motion:** final tick square, static.

## B11. Confetti fall
- **Source:** V2, 13.83–16.6 s (frames 416–500).
- **What moves:** small flat shapes (yellow, coral, plum, white, lilac) fall and tumble from the top, passing over the amount.
- **Duration:** emission plus fall about 3 s (counted).
- **Speed:** roughly 0.25–0.35 screen heights per second (estimated).
- **Banking:** reserve for milestones (first transfer, goal reached). Not for routine bills, loan payments or anything sombre. Keep the amount legible.
- **Flutter:** `confetti` package. **React:** `canvas-confetti` with `disableForReducedMotion: true`.
- **Reduced motion:** none.

## B12. Success screen push-away and summary build
- **Source:** V2, 16.10–17.47 s (frames 484–525).
- **What moves:** the purple success screen slides up and off, revealing a receipt screen (purple header, white body). The receipt then builds: title, amount, tax card, line item, "Send receipt" label and three icon tiles; the primary CTA slides up from the bottom.
- **Trigger:** tap "Done".
- **Push (measured):** about 700–800 ms, `cubic-bezier(0.38, 0.15, 0.16, 0.76)`, rmse 0.002 (fitted D=677 ms with end assumed). `(0.4, 0, 0.2, 1)` is close.
- **Build (counted):** each fade about 200–300 ms; order title (496), amount (501), tax card (503), item (508), icon tiles (514, about 100 ms apart); CTA slide frames 502–507.
- **Use:** push 450 ms; build 200 ms each, 50 ms stagger.
- **Banking:** e-receipt with share by email / SMS / PDF.
- **Flutter:** `SlideTransition` route + `flutter_animate` sequence. **React:** `AnimatePresence` + `staggerChildren`.
- **Reduced motion:** single cross-fade to the finished receipt.

---

# C. Onboarding (V3)

Pixel values are video pixels; the phone screen is about 256 px wide (1 px ≈ 1.5 pt on a 390 pt screen).

## C1. Ambient ripple background
- **Source:** V3, 0–31.5 s (all screens).
- **What moves:** soft embossed concentric rings travel outward from the logo and follow it when it moves (C5). Bottom gradient and CTA stay still.
- **Timing (estimated from a space-time slice):** wavefronts move about 25–40 px/s (about 40–60 pt/s); ring spacing about 28 px (about 40 pt); period about 1 s.
- **Banking:** login or onboarding backdrop only. Never behind balances or forms.
- **Flutter:** `FragmentShader` (preferred) or `CustomPainter` rings on one repeating controller, in a `RepaintBoundary`; pause when off screen.
- **React:** a small WebGL/canvas shader, or CSS rings animating `transform: scale` and `opacity` only.
- **Reduced motion:** one static ring frame. Also stop it in battery saver.

## C2. Logo pop
- **Source:** V3, 0.00–0.40 s.
- **What moves:** logo tile scales from about 0.25 to 1 and fades in.
- **Duration / easing:** about 400 ms, ease-out, no visible overshoot (estimated by eye).
- **Banking:** brand moment on first launch.
- **Flutter:** `ScaleTransition` with `Curves.easeOutCubic`. **React:** `initial={{scale:.25, opacity:0}}`.
- **Reduced motion:** fade only.

## C3. Headline and icon swap
- **Source:** V3, 1.92–2.90 s (frames 116–175); repeats at about 5.0 s and 11.8 s.
- **What moves:** old headline fades out, new one fades in at the same place, with a brief empty beat. A slight soft wipe across the text is visible (estimated). The badge icon changes at the same time: wordmark → arrow with plane, whose trail line grows from 4 to 20 px.
- **Durations (measured, text ink coverage):** out about 400 ms linear, in about 500 ms linear; arrow trail about 450 ms, ease-out.
- **Use:** out 150 ms, in 250 ms.
- **Banking:** onboarding steps, rotating status text during processing.
- **Flutter:** `AnimatedSwitcher` with sequential `switchOutCurve`/`switchInCurve` intervals. **React:** `<AnimatePresence mode="wait">`.
- **Reduced motion:** 100 ms cross-fade; static icon.

## C4. Orbiting comets that converge with a flare
- **Source:** V3, 7.28–10.65 s (frames 438–640).
- **What moves:** three gradient comet arcs (blue, red, amber) orbit the badge, spin faster, shrink into the centre and leave a three-colour mark with a star-shaped lens flare.
- **Timing (measured from the blue head):** orbit radius 40 px; angular speed rises from about 140°/s to about 400°/s; radius collapses 40→16 px between frames 546 and 588 (about 700 ms). Flare about 900 ms (counted).
- **Banking:** a one-off "assistant is ready" reveal. Too showy for everyday tasks.
- **Implementation:** Rive or Lottie in both apps. Not worth hand-coding.
- **Reduced motion:** show the final mark.

## C5. Hero logo reposition
- **Source:** V3, up: 11.78–12.58 s (frames 708–756); back to centre: 26.42–27.38 s (frames 1586–1644).
- **What moves:** badge and ripple origin travel 164 px vertically (about 27 % of screen height). The headline fades out at the same time.
- **Easing (measured):**
  - Up: about 800 ms, `cubic-bezier(0.38, 0.10, 0.09, 0.77)` (rmse 0.012) or spring k=60, c=16, ζ≈1.0.
  - Down: about 1000 ms, `cubic-bezier(0.17, 0.11, 0.06, 0.88)` (rmse 0.011) or spring k=128, c=37, ζ≈1.6.
- **Use:** 500 ms.
- **Banking:** login logo moves up to make room for the form or assistant prompt.
- **Flutter:** `AnimatedAlign` / `SpringSimulation(SpringDescription(mass:1, stiffness:60, damping:16), …)`. **React:** `layout` with `{type:'spring', stiffness:60, damping:16}`.
- **Reduced motion:** cross-fade between the two layouts.

## C6. Typewriter search prompt
- **Source:** V3, 12.45–26 s ("Search anything", "Search visa", "Search itinerary").
- **What moves:** centred text types, holds with a blinking caret, deletes back to "Search ", then types the next word.
- **Timing (counted):** typing 4–12 frames per character, mean about 115 ms; deletion about 70–90 ms per character. The centred text re-centres as it grows.
- **Use:** left-align it to avoid jitter; type 60 ms, delete 30 ms.
- **Banking:** search placeholder teaching what can be asked ("Search transfers", "Search bills").
- **Flutter:** `Timer`/`AnimationController` over `substring`; `animated_text_kit` is an option. **React:** a `useEffect` timer or `animate()` over a character count.
- **Reduced motion:** static placeholder. Hide the animated text from screen readers and give the field a fixed label.

## C7. Floating preview cards, blur-in and blur-out
- **Source:** V3, in 14.02–15.32 s (frames 842–920); out 16.32–16.92 s (frames 980–1016).
- **What moves:** three tilted 3D cards appear around the prompt, going from blurred and transparent to sharp, with a small scale-up (left card width 42→57 px) and slow drift. They leave by blurring and fading together.
- **Durations (measured):** in: opacity about 400–500 ms per card, blur clearing continues to about 1000–1200 ms. Out: about 600 ms.
- **Stagger (measured):** about 265 ms (16 frames): bottom right, then left, then top. No stagger on exit.
- **Blur radius:** about 8–10 px at the start (estimated).
- **Banking:** feature highlights in onboarding (cards, loans, deposits).
- **Flutter:** `flutter_animate` `.fadeIn().blurXY(begin: 8, end: 0).scaleXY(begin: .8)`; tilt via `Transform` with perspective. Blur is costly: test on low-end Android, or use pre-blurred images.
- **React:** `initial={{opacity:0, filter:'blur(8px)', scale:.8}}`, `rotateY` with `perspective`.
- **Reduced motion:** static cards, 150 ms fade, no drift.

## C8. Flag swirl collapsing into one selection, then a result card
- **Source:** V3, 19.58–23.0 s (frames 1176–1380).
- **What moves:** round flags fly in along curved orbits with motion blur, queue into a chain, stack, and collapse into one flag (a dot). The dot then lifts and an itinerary card scales in below it.
- **Durations (counted):** swirl about 1300 ms (1176–1256); stack collapse about 800 ms (1256–1306); dot lift and card in about 350 ms (1354–1375).
- **Easing / scale:** not fitted; the card springs in from small, about 0.3→1 (estimated).
- **Banking:** currency picker intro in FX or remittance ("many currencies, pick one").
- **Implementation:** Lottie/Rive for the swirl. Card: Flutter `ScaleTransition` + spring; React `initial={{scale:.3, opacity:0}}`.
- **Reduced motion:** show the chosen flag and card with a fade.

## C9. Bottom sheet with scrim
- **Source:** V3, 31.52–31.90 s (frames 1892–1915).
- **What moves:** a frosted sheet with large top radius rises about 329 px (to about 55 % of screen height). The background darkens at the same time. Page content shows faintly, blurred, through the sheet.
- **Trigger:** tap "Continue".
- **Duration:** settles in about 400 ms (measured; 95 % at about 250 ms).
- **Easing (measured, best result in this set):** spring **k=351, c=37.7, m=1 (ζ=1.01)**, rmse 0.0012. Equivalent `cubic-bezier(0.29, 0.88, 0.29, 1)` over 470 ms (rmse 0.0009).
- **Scrim (measured luminance):** 238→177, about 26 % black (assuming a black overlay), over about 300 ms (frames 1892–1910).
- **Blur:** sheet backdrop blur about 20 px (estimated).
- **Banking:** sign-in, confirm transfer, card controls, filters. **Use as measured.**
- **Flutter:** `showModalBottomSheet` with a custom `AnimationController` driven by `SpringSimulation(SpringDescription(mass:1, stiffness:350, damping:38), 0, 1, 0)`; `BackdropFilter` for frost; `barrierColor: Colors.black26`.
- **React:** `vaul`, or `motion.div` `initial={{y:'100%'}} animate={{y:0}} transition={{type:'spring', stiffness:350, damping:38}}` with `drag="y"` to dismiss. Manage focus and Esc.
- **Reduced motion:** 150 ms fade of sheet and scrim, no travel.

---

# D. Browsing and detail (V4)

The phone screen is 350 px wide, so 1 px ≈ 1.1 pt.

## D1. Snapping card carousel with rotating hero art
- **Source:** V4, 0.70–1.17 s (frames 22–36) and 1.87–2.34 s (frames 57–71).
- **What moves:** cards (about 70 % of screen width, pitch about 316 px) slide one position, the next one peeking. The product image turns independently: it enters at about 70° from horizontal and settles at about 28°. Neighbour cards do not scale or fade.
- **Trigger:** swipe (scripted).
- **Duration (measured):** 500 ms.
- **Easing (measured):**
  - Swipe 1: `cubic-bezier(0.33, 0.07, 0.24, 1)`, rmse 0.0011. **Use this.** Spring alternative k=129, c=19.7 (rmse 0.007).
  - Swipe 2 is perfectly linear (rmse 0.0013), probably an authoring shortcut. Do not copy it.
- **Art rotation (estimated from frames):** about 40°, continuing about 100 ms after the card has stopped.
- **Banking:** bank-card or account carousel; the card art can tilt 8–12° as it arrives (a smaller angle is recommended).
- **Flutter:** `PageView(controller: PageController(viewportFraction: .85))`; drive `Transform.rotate` from `controller.page` so it follows the finger.
- **React:** `embla-carousel-react`, or `motion` `drag="x"` + `animate`; `useTransform(x, …)` for rotation.
- **Reduced motion:** keep finger-driven scrolling; remove the rotation; arrow and dot controls jump without animation.

## D2. Card expands into detail (container transform)
- **Source:** V4, 3.04–3.50 s (frames 92–106).
- **What moves:**
  - The coloured card grows into the header: the top edge reaches the screen top, the bottom edge eases into a large curve, the corner radius swells from about 8 to about 90 px before becoming that curve.
  - The product image is the shared element: it moves up about 90 px and flattens by about 25–30° (rotation estimated).
  - The list screen fades out while detail text, swatches, size chips and the CTA cross-fade in. The CTA also rises about 20 px (estimated). Back stays; search becomes a heart.
- **Trigger:** tap card.
- **Duration (measured):** 500 ms (15 frames). The top edge arrives after about 200 ms because it is clamped at the screen edge.
- **Easing (measured):** edges move at constant speed (top 32 px/frame, bottom 16–18 px/frame), so **linear**.
- **Use:** 450 ms `cubic-bezier(0.33, 0.07, 0.24, 1)`; fade the old content out in the first third to avoid the muddy double exposure visible in the reference.
- **Banking:** account card → account detail; bank card → card controls; product tile → loan or deposit details.
- **Flutter:** `Hero` on the card art plus a custom `flightShuttleBuilder`, or `OpenContainer` from `animations` (`transitionDuration: 450ms`). The curved bottom needs a `CustomClipper` whose control point is tweened.
- **React:** `layoutId` on card surface and art inside `LayoutGroup` + `AnimatePresence`; `animate={{borderRadius}}` or `clip-path`. View Transitions API is an alternative with a fade fallback.
- **Reduced motion:** 150 ms cross-fade, no shared-element travel.

## D3. Collapse back to list
- **Source:** V4, 4.54–5.01 s (frames 137–151).
- **What moves:** D2 reversed: header shrinks back into the same card slot, image rotates back, list fades in.
- **Trigger:** back.
- **Duration / easing (measured):** 500 ms, linear; a mirror image of D2.
- **Use:** 350 ms, same curve as D2 (exits shorter than entries).
- **Banking, implementation, reduced motion:** as D2. In Flutter use `reverseTransitionDuration`; keep the list scroll and carousel position so the card returns to its origin.

---

## Banking guidance (recommendations, not measurements)

- **Most useful:** C9 (sheet spring), D2/D3 (card → detail), D1 (card carousel), A3 (balance roll), B10 (success tick), B7 (step to authorise).
- **Use with restraint:** B11 confetti, C1 ripple, C4 comets, C7 floating cards. Onboarding or milestones only.
- Never make a user wait for an animation before they can act. Do not animate security warnings or errors decoratively.
- In the web portal, prefer fades, A1–A4 and C9-style drawers or dialogs. Full-screen pushes (B4, B7, B12) are mobile patterns.

## Limits of this analysis

- Triggers are inferred: the videos show scripted touches or autoplay.
- Perspective and camera motion make V2 distances unreliable; V2 timings are the dependable part.
- Compression and duplicated frames limit precision to about ±33 ms at best.
- Nothing here has been built or tested in Flutter or React. The implementation notes are proposals, and package choices and APIs should be checked against current versions.
