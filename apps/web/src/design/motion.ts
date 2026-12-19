/** Values from docs/motion/motion-spec-A.md and -B.md (the "Use" values where the reference is slow). */
export const spring = {
  /** A12: sheet as a right-hand drawer */
  drawer: { type: 'spring', stiffness: 300, damping: 34 },
  /** B-C9: bottom sheet, as measured */
  sheet: { type: 'spring', stiffness: 350, damping: 38 },
  /** A4: liquid selection lens */
  lens: { type: 'spring', stiffness: 350, damping: 30 },
  /** A2: dock morph. Height nearly critical, width bouncier */
  morphH: { type: 'spring', stiffness: 565, damping: 39 },
  morphW: { type: 'spring', stiffness: 238, damping: 17 },
  /** A2 on a desktop popover: overshoot reduced (damping >= 30) */
  morphWCalm: { type: 'spring', stiffness: 238, damping: 30 },
  /** A2 close */
  close: { type: 'spring', stiffness: 640, damping: 40 },
  closeW: { type: 'spring', stiffness: 235, damping: 24 },
} as const;

type Bezier = [number, number, number, number];
export const ease = {
  page: [0.42, 0.05, 0.57, 1] as Bezier,
  enter: [0.29, 0.45, 0.34, 1] as Bezier,
  count: [0.27, 1.09, 0.83, 0.97] as Bezier,
  push: [0.4, 0, 0.2, 1] as Bezier,
  move: [0.33, 0.07, 0.24, 1] as Bezier,
  ring: [0.45, 0, 0.63, 0.94] as Bezier,
  /** Enter, exit and press. The same curve as --ease-out in base.css */
  out: [0.23, 1, 0.32, 1] as Bezier,
  splashRise1: [0.65, 0.94, 1, 0.97] as Bezier,
  splashRise2: [0.52, 0.43, 0.63, 0.6] as Bezier,
  splashWiden: [0.88, 0.58, 0.72, 0.24] as Bezier,
};
