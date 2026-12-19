# Enhancements: refinement pass (web and mobile)

Reviewed 19 Dec 2026. Refinement only: same layout, colour, type and signature motion.

**How this was checked.** Four repos were read from shallow clones; the source of both apps was read; a sample of the first-build screenshots was viewed. **Nothing was built or run**, so feel, frame rate and screen-reader behaviour are untested.
- **[code]** follows from the source.
- **[verify]** is inferred from how Flutter or `motion` behaves. Reproduce it before changing anything.

Paths are relative to `apps/web/src` or `apps/mobile/lib`. Precedence stays: brand > accessibility > `docs/motion/*` > guardrails > taste. Where an outside rule ("UI under 300 ms") conflicts with the client's reference motion (dock morph, entrance, sheet, count-up, success mark, confetti), the reference wins unless a row below says otherwise and why.

## 1. What each repo offers

| Repo (commit) | Offers | We take | We reject, and why |
|---|---|---|---|
| [emilkowalski/skills](https://github.com/emilkowalski/skills) (`82d613b`), MIT | Motion and interaction rules: frequency, easing, durations, press, origin, interruption, gestures, choreography, performance, mobile web | Most of this audit: no animation on keyboard-repeated actions; press feedback on pointer-down (scale 0.97, 100–160 ms); strong ease-out; faster exits; one entrance per container; never block input during an exit; hover gated to fine pointers; release velocity into springs | Suggested libraries (Base UI, Vaul, Sonner): new dependencies for things we have. Translucent materials and blur: guardrails reject them. Strict 300 ms cap on the client's reference motion |
| [Yuezhiui/canvas-design](https://github.com/Yuezhiui/canvas-design) (`c71756e`), MIT | Creative direction process: discovery, art direction, image prompts, platform checklists, review against intent | Its review habits: list what must be preserved first; check the key flow with failure and empty states; report unverified targets as unverified | Discovery, new concepts, image generation: the direction is settled and the client likes it. It has nothing specific on easing or gestures |
| [greensock/gsap-skills](https://github.com/greensock/gsap-skills) (`aed9cfd`), MIT (skills only) | How to use GSAP: tweens, timelines, ScrollTrigger, Flip, React cleanup, performance | Transform and opacity only; clean up off-screen animation; one place that handles reduced motion | **GSAP the library.** `motion` and View Transitions already cover the web; it cannot run in Flutter, so it would split the two apps; its licence is not open source and can be revoked (see [third-party.md](../research/third-party.md)). No ScrollTrigger or scroll effects in a banking portal |
| [cloudai-x/threejs-skills](https://github.com/cloudai-x/threejs-skills) (`0e18186`), MIT | three.js r186 guidance: scenes, shaders, loaders, post-processing, performance | Nothing beyond "measure first" | **All of it.** No banking task here is made clearer or faster by 3D. It would add a large WebGL dependency, GPU and battery cost and an accessibility burden. A 3D card would not help anyone freeze, pay or check a balance |

## 2. Priorities

- **P0**: broken or misleading behaviour. Fix before showing the client again.
- **P1**: visible feel, perceived speed, known gaps.
- **P2**: consistency and hygiene.
- **P3**: optional polish.

## 3. Web

### P0

| # | Where | Problem | Change to |
|---|---|---|---|
| W1 | `design/overlays.tsx:75-79` | **[code]** Phone bottom sheets cannot be swiped shut. `dragListener={false}` is set and nothing calls `useDragControls`, so the drag never starts, although a grab handle is shown | Add `dragControls`; start it on `pointerdown` of `.grab` and `.sheet-head` (already `touch-action: none`). Dismiss at offset > 110 px or velocity > 600 px/s (existing values) |
| W2 | `design/overlays.tsx:42-73` | **[code]** The `<dialog>` stays modal for the whole exit, so the page ignores clicks and focus returns late | When the exit starts (`useIsPresent()` false): `close()` then non-modal `show()` with `pointer-events: none` and a z-index, and restore focus at once. **[verify]** with fast close-then-click and reopen-while-closing |
| W3 | `features/cards/Cards.tsx:73-81` | **[verify]** A drag under 50 px can leave the carousel off-centre: the `animate` target is unchanged, so nothing pulls it back. Distance only, so a quick flick is ignored | Always animate back to the slot on release. Change card when offset > 50 px **or** velocity > 400 px/s. Suppress the card `onClick` after a drag |
| W4 | `features/auth/Onboarding.tsx:95-103` | **[verify]** `dragConstraints {left:0,right:0}` on a track positioned with `x: -100%`; dragging slide 2 or 3 may jump | Drag an inner wrapper that rests at 0, or use measured pixel offsets. Test on slides 2 and 3 |
| W5 | `features/pay/PaymentFlow.tsx:100-121` | **[code]** On "We can't confirm this yet" the stepper highlights **Receipt** and fills the bar, which reads as success | When `unknown`, keep the current step at Authorise (bar 0.75) and add no success styling |

### P1

| # | Where | Problem | Change to |
|---|---|---|---|
| W6 | `app/App.tsx:1-16`, `vite.config.ts` | **[code]** One 601,346-byte JS file; `chunkSizeWarningLimit: 700` hides the warning | `React.lazy` for Accounts, Pay (Transfer, Payments, PayPages), Cards, Deposits, Insights, Notifications, Settings. Keep shell, SignIn and Home eager. `<Suspense>` inside `<main>` so the shell never blanks, plus an error boundary with retry. Preload a chunk on `pointerdown`/focus of its link and on idle. Restore the limit to 500; target initial JS under 400 kB and measure |
| W7 | `features/accounts/Accounts.tsx:17-32` | **[code]** The expand transition waits a fixed `setTimeout(done, 40)`. After W6 it can capture the loading fallback | Preload the chunk before `startViewTransition`, and resolve when the destination has mounted (a layout effect), not after a timer. Skip the transition if not ready within 100 ms. Do this with W6 |
| W8 | `app/NewPayment.tsx:23,56-57`, `app/Shell.tsx:259` | **[code]** The `n` shortcut and keyboard opening run the full morph: tiles blur in after 115 ms, focus moves at 130 ms | Keyboard-initiated (`n`, or click with `event.detail === 0`): show the panel at final size, no delay, focus immediately. Pointer keeps the morph. Same for Escape |
| W9 | `features/cards/Cards.tsx:65-68` | **[code]** Arrow keys run the 500 ms slide and tilt | Duration 0 for key-initiated changes; keep 500 ms for pointer |
| W10 | `design/components.css:29,99,104,147,204`, `design/base.css` | **[code]** Only `.btn`, `.quick button` and `.menu-tile` have a pressed state. Icon buttons, chips, segmented, list rows, menu items, choices and card actions show nothing on tap. No `-webkit-tap-highlight-color`, `touch-action: manipulation` or hover gating | Buttons, chips, icon buttons: `:active { transform: scale(.97) }`, `transition: transform 120ms cubic-bezier(.23,1,.32,1)`. Rows: `:active` background `--c-surface-alt`, no scale. Wrap every `:hover` in `@media (hover:hover) and (pointer:fine)` (hover sticks on touch, for `.quick` with a 550 ms fade). Set the two mobile properties globally |
| W11 | `features/shared/hooks.ts:13`, `features/home/Home.tsx:27` | **[code]** A 350 ms skeleton is shown for data already in memory, then a 600 ms staggered entrance | Show the skeleton only while the repository is actually pending (delay 0 here). Keep the `Skeleton` component for a real backend |
| W12 | `design/anim.tsx:15-20`, `Home.tsx:54` | **[code]** The balance starts at opacity 0 and settles over 0.6 s | Balance hero renders at once. Others: 420 ms, 16 px rise, 40 ms steps, cap at index 5. A small change to reference A10: confirm with the client |
| W13 | `design/overlays.tsx:87-95` | **[code]** Sheet content is blank for 120 ms, then fades for 300 ms, inside a panel that is already animating | Remove the inner delay and fade: one entrance per container |
| W14 | `design/overlays.tsx:73` | **[code]** Confirmation dialogs enter in 200 ms but leave on the drawer's spring | Dialog exit: 130 ms, ease-out, opacity and scale .97. Drawers and phone sheets keep spring 280/32 |
| W15 | `features/pay/form.tsx:71`, `design/fields.tsx:45-51,97` | **[code]** Typing animates: Total rolls on each keystroke (350 ms), the amount echo re-animates characters when commas shift, OTP digits pop from scale .6 | No animation while typing: plain text for Total and echo (keep `Roll` for month switching). OTP: opacity only, 80 ms, or none |
| W16 | `features/pay/PaymentFlow.tsx:150,201` | **[code]** Authorise rises 140 px over 500 ms; the last receipt row settles at about 1 s | Authorise: 24 px and opacity, 300 ms. Receipt rows: 30 ms steps, start 100 ms, all done by 500 ms |
| W17 | `app/NewPayment.tsx:108-118` | **[code]** The desktop "morph" animates `width`/`height` (layout each frame) from a 164 × 44 box *below* the button, so it reads as a second object | Final-size panel, reveal with `clip-path: inset()` from the top-right at button size to `inset(0)`, 250 ms `cubic-bezier(.23,1,.32,1)`, close 160 ms. Put the shadow on a wrapper (`filter: drop-shadow`) so it is not clipped. Check side by side with the current spring before keeping |

### P2

| # | Where | Problem | Change to |
|---|---|---|---|
| W18 | `app/Shell.tsx:45,182` | **[code]** The rail and bar lens stretches again on every path change, including inside the same section | Key the stretch on the active section, not `path` |
| W19 | `app/Shell.tsx:210`, `features/home/Home.tsx:77` | **[code]** `whileTap` without the `useCalm` check used elsewhere | Gate both. Keep the 1.29 swell on the "+" (reference A1) |
| W20 | `design/pages.css:46` | **[code]** The dock animates `bottom` | Animate `translate` (0 → −74 px), same 250 ms curve |
| W21 | `design/anim.tsx:99,118` | Ring 900 ms and bar 800 ms replay on every card switch | 600 ms for both, on both platforms |
| W22 | `design/base.css` | Easing curves are repeated as literals | Motion tokens (section 5) |

### P3

- **Card expansion.** The web portal has no card tile that leads to a card page: at desktop width the detail already sits beside the card, so **do not add a route**. If the client wants the gesture, on phone widths let a tap on the centred card open a sheet headed by the same card face, using a View Transition (400 ms, same curve as accounts). Do after W7.
- Account expand from Home's account rows too (`Home.tsx` Accounts panel), and the reverse transition on "back to Accounts".
- Carousel neighbour tilt ±8° shows as a dark sliver at the edge in the screenshots; try ±4°.

## 4. Mobile

### P0

| # | Where | Problem | Change to |
|---|---|---|---|
| M1 | `data/mock_repository.dart:275-310`, `features/pay/review.dart:154-200` | **[code]** `OutcomeUnknownException` is caught but **never thrown**, so the unknown-result screen has never been exercised | Match web: note "timeout" posts the money, records the receipt under `requestId`, then throws. Add a widget test. Document it in Help |
| M2 | `features/pay/review.dart:175-200` | **[code]** On the unknown screen, Back returns to Review with an active "Send" button, inviting the retry the screen warns against. The title still says "Confirm it is you" | On unknown, replace the whole flow with a result page (title "We can't confirm this yet") whose only exits are History and Home |
| M3 | `design/sheet.dart:45-126` | **[verify]** The sheet is translated by the height of the **full-screen** route child, not the sheet. A short sheet stays off-screen for much of its 470 ms entrance (feels delayed), and drag dismissal needs about 35% of screen height | Translate and measure the sheet itself. Dismiss at > 40% of sheet height or > 500 px/s |
| M4 | `design/sheet.dart:68-77` | **[code]** Snap-back uses `controller.forward()` (no spring) and release velocity is dropped | Settle both ways with `SpringSimulation`, passing velocity in sheet-height units |
| M5 | `design/widgets.dart:277-300` | **[verify]** `AppButton`'s press scale sits on an outer `GestureDetector` that loses the gesture arena to the inner `InkWell`, so a quick tap (< 100 ms) probably never scales | Drive `_down` from `Listener.onPointerDown/Up/Cancel` or `InkWell.onHighlightChanged`. 0.97, down 100 ms, up 160 ms. Widget test it |
| M6 | `design/motion.dart:7` | **[verify]** Motion checks only `disableAnimations`. Flutter documents a separate iOS-only `accessibilityFeatures.reduceMotion`, which `MediaQuery` does not carry, so iOS Reduce Motion may be ignored | Merge it into `disableAnimations` once in `app.dart`'s builder (and listen for changes). Also merge `simpleView`, as web does. Test on an iPhone |

### P1

| # | Where | Problem | Change to |
|---|---|---|---|
| M7 | `features/home/home_page.dart:137` | **[code]** Known gap: an account opened from Home cross-fades; no shared surface | Wrap the Home row in a `Hero` with tag `account-<id>` and a `flightShuttleBuilder` that lerps surface to navy and radius to `R.xl`; 450 ms in, 350 ms back. Keep one Hero per tag per screen (the "See all" link under Recent activity uses the same route) |
| M8 | `features/cards/cards_page.dart:104-107,352-377` | The known gap says card expansion is missing, but the code **does** have `Hero('card-<id>')` into `CardDetailPage` **[code]**. What is visibly missing: any press feedback or cue that the art is tappable | First confirm on a device whether the flight works from the tilted `PageView`. Then add press scale .98 (120 ms) and a Semantics hint "Card payments". Fix only what the test shows |
| M9 | `accounts_page.dart:25`, `cards_page.dart:352` | **[code]** `PageRouteBuilder` gives no iOS edge-swipe back | Use a route that keeps the back gesture (simplest: `MaterialPageRoute` plus `Hero(transitionOnUserGestures: true)`). **[verify]** the Hero during a half-swipe |
| M10 | `features/shell/dock.dart:217-224` | **[code]** Known gap: on open, the dock icons vanish on the first frame (`!_open` removes them). Reference A2 blurs and fades them over 0–80 ms | Keep the bar mounted, fade to 0 with blur σ 0 → 8 over 80 ms. This is the main simplification; web already does it |
| M11 | `features/shell/dock.dart:215` | `BoxFit.fill` squashes tile text while the surface is small | Lay the grid out at final size, centred and clipped (no non-uniform scale) |
| M12 | `design/feedback.dart:133-142` | **[code]** Keypad flash starts on release | Start it on `onTapDown`; still commit on tap |
| M13 | `design/widgets.dart`, `cards_page.dart:104` | Press feedback differs: scale .97 (buttons), 1.10 (tiles), 1.29 ("+"), ink only (rows, chips, icon buttons), none (card art) | Two rules: controls press in to .97; rows use ink only. Keep A1 and A3 swell for the "+" and quick-action tiles |
| M14 | `features/accounts/transaction_page.dart:24`, `features/pay/review.dart:344-349` | **[code]** Known gap: Share does nothing but show a message | Either add the system share sheet (check the package licence first and record it) sharing plain text labelled "Unofficial concept · demo data", or relabel to "Copy receipt" and copy the text. Never leave an inert control in a client demo |
| M15 | `design/motion_widgets.dart:24`, `home_page.dart:118` | **[code]** Entrance runs 860 ms + 40 ms per section, balance included | Balance hero immediate; others 420 ms, 16 px, 40 ms steps (same as W12) |
| M16 | `features/pay/review.dart:108-120,245-275` | Authorise and receipt each slide 500 ms; receipt builds to 1.1 s | Push 350 ms in, 250 ms back. Receipt pieces 30 ms apart, finished by 500 ms after the page lands. Success mark unchanged (600 ms) |

### P2

| # | Where | Problem | Change to |
|---|---|---|---|
| M17 | `design/sheet.dart:56-60` | **[code]** A `BackdropFilter` blurs behind a 96% opaque surface: GPU cost for almost nothing, and the keypad and payee screenshots show faint shapes bleeding through | Remove the blur, use an opaque surface |
| M18 | `features/shell/dock.dart:61` | **[code]** The tab lens restarts with velocity 0, so quick tab changes kink | Pass `_lens.velocity` (`_spring` already does this) |
| M19 | `design/motion.dart:19-21` | Close-width damping 16 here, 24 on web | Decide once on a device; reference A2 says 16. Use the same value in both |
| M20 | `features/shell/dock.dart:92-93` | The open pinch uses `Curves.easeIn`, hesitating right after the tap | `Curves.easeOut` or `Cubic(.4,0,.2,1)`, same 80 ms; compare with the reference |
| M21 | `features/pay/amount_field.dart:102-112` | Typed amounts cross-fade, so two values overlap | No `AnimatedSwitcher` while typing (same as W15) |
| M22 | `design/sheet.dart:65-97` | Drag to dismiss works from the header only | Also dismiss when the content is scrolled to the top and dragged down. Do after M3 |
| M23 | `design/feedback.dart` (`StatusPopover`) | **[verify]** Android Back may leave the popover open | Close it first with `PopScope` |

### P3

- Scheduled payment and saved payee removal: collapse the row over 200 ms (`AnimatedSize`) so the list does not jump.
- Test the dock's per-frame blur on a low-end Android phone; if it drops frames, keep the fade and drop the blur.

## 5. Shared motion values

Add a `motion` block to `shared/tokens.json` and read it in both apps, so the two cannot drift.

| Token | Value | Use |
|---|---|---|
| `press` | 100 ms down, 160 ms up, scale .97 | All ordinary controls |
| `easeOut` | `cubic-bezier(.23,1,.32,1)` | Enter, exit, press |
| `easeMove` | `cubic-bezier(.33,.07,.24,1)` | On-screen movement (already used) |
| `fast` | 130 ms | Popover and dialog exit |
| `base` | 200 ms | Popover and dialog enter |
| `page` | 350 ms in, 250 ms back | Flow steps and pushes |
| `expand` | 450 ms in, 350 ms back | Card or row to detail |
| `entrance` | 420 ms, 16 px, 40 ms steps | Once per session |
| `data` | 600 ms | Ring, bar, count-up |
| springs | sheet and drawer 300/34 in, 280/32 out; lens 350/30 | Today the web phone sheet uses 350/38 and mobile 300/34: pick one |

Rules: no animation for keyboard-repeated actions or while typing; exits no longer than entrances; input is never blocked by an animation; with reduced motion, opacity only.

## 6. Keep as it is

- Instant tab switching, filtering, search results and "Show more".
- No count-up or roll on balances, fees or amounts being sent.
- The "+" swell, dock morph springs, sheet springs, success mark, small confetti on success.
- Popover origin at its trigger and 200/130 ms timing on web.
- Splash and onboarding (skippable, reduced-motion aware).
- Native scrolling. No scroll effects, no 3D, no new animation library.

## 7. Order and checks

1. M1, M2, W5 (money-movement trust).
2. W1–W4, M3–M6 (broken interactions and accessibility).
3. W6 with W7, then W8–W11.
4. Known gaps: M7, M8, M10, M14.
5. The rest.

For each change: interrupt it halfway and tap five times quickly; repeat with reduced motion on; check light and dark; profile on a mid-range Android phone and an iPhone; test web touch behaviour on a real phone, not device emulation.
