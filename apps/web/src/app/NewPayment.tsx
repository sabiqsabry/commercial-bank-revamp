import { AnimatePresence, motion } from 'motion/react';
import { useCallback, useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router';
import { Plus } from 'lucide-react';
import { spring, ease } from '../design/motion';
import { paymentActions } from './nav';
import { useCalm } from './prefs';

export const OPEN_EVENT = 'cb:new-payment';

/** Shared state for both shapes of the morph: Esc closes, focus moves in and back out. */
export function useMorphMenu() {
  const [open, setShown] = useState(false);
  // Keyboard opening and closing skip the morph: it is repeated, and focus must not wait for it.
  const [instant, setInstant] = useState(false);
  const setOpen = useCallback((next: boolean, byKey = false) => {
    setInstant(byKey);
    setShown(next);
  }, []);
  const button = useRef<HTMLButtonElement>(null);
  const root = useRef<HTMLDivElement>(null);
  const close = useCallback((restore = true, byKey = false) => {
    setOpen(false, byKey);
    if (restore) button.current?.focus({ preventScroll: true });
  }, [setOpen]);

  useEffect(() => {
    if (!open) return;
    const focusFirst = () => root.current?.querySelector<HTMLElement>('.menu-tile')?.focus({ preventScroll: true });
    if (instant) focusFirst();
    const t = instant ? undefined : setTimeout(focusFirst, 130);
    const key = (e: KeyboardEvent) => {
      if (e.key === 'Escape') close(true, true);
      const tiles = [...(root.current?.querySelectorAll<HTMLElement>('.menu-tile') ?? [])];
      const i = tiles.indexOf(document.activeElement as HTMLElement);
      const step = ({ ArrowRight: 1, ArrowLeft: -1, ArrowDown: 4, ArrowUp: -4 } as Record<string, number>)[e.key];
      if (i >= 0 && step) {
        e.preventDefault();
        tiles[(i + step + tiles.length) % tiles.length]?.focus();
      }
    };
    const down = (e: PointerEvent) => !root.current?.contains(e.target as Node) && close(false);
    document.addEventListener('keydown', key);
    document.addEventListener('pointerdown', down);
    return () => {
      clearTimeout(t);
      document.removeEventListener('keydown', key);
      document.removeEventListener('pointerdown', down);
    };
  }, [open, instant, close]);

  return { open, instant, setOpen, close, button, root };
}

/** The tiles blur in once the surface has begun to grow (A2), and flash when pressed (A3). */
export function MenuTiles({ onPick, instant }: { onPick: () => void; instant: boolean }) {
  const calm = useCalm();
  const navigate = useNavigate();
  const blur = calm ? 'blur(0px)' : 'blur(10px)';
  return (
    <motion.div
      className="menu-tiles"
      role="group"
      aria-label="New payment"
      variants={{
        hidden: { opacity: 0, filter: blur },
        shown: { opacity: 1, filter: 'blur(0px)', transition: calm ? { duration: 0.15 } : { delay: 0.115, duration: 0.16 } },
        gone: (byKey: boolean) => ({ opacity: 0, filter: blur, transition: { duration: byKey ? 0 : calm ? 0.1 : 0.05 } }),
      }}
      initial={instant ? false : 'hidden'}
      animate="shown"
      exit="gone"
    >
      {paymentActions.map(({ to, label, icon: Icon }) => (
        <motion.button
          type="button"
          key={label}
          className="menu-tile"
          whileTap={calm ? undefined : { scale: 1.1 }}
          onClick={() => {
            onPick();
            navigate(to);
          }}
        >
          <Icon size={22} aria-hidden="true" />
          <span>{label}</span>
        </motion.button>
      ))}
    </motion.div>
  );
}

/** The revealed panel is 420 x 228; SEED is the button-sized (164 x 44) corner it grows from. */
const FULL = 'inset(0px 0px 0px 0px round 28px)';
const SEED = 'inset(0px 0px 184px 256px round 22px)';

/** Desktop and tablet: the button stays put (A1) and a panel grows out of it (A2). */
export function NewPaymentButton() {
  const { open, instant, setOpen, close, button, root } = useMorphMenu();
  const calm = useCalm();

  useEffect(() => {
    const on = () => setOpen(true, true);
    window.addEventListener(OPEN_EVENT, on);
    return () => window.removeEventListener(OPEN_EVENT, on);
  }, [setOpen]);

  return (
    <div className="new-payment" ref={root}>
      <motion.button
        ref={button}
        type="button"
        className="btn btn-primary new-payment-btn"
        aria-expanded={open}
        whileTap={calm ? undefined : { scale: 1.06 }}
        transition={{ type: 'spring', stiffness: 500, damping: 25 }}
        onClick={(e) => setOpen(!open, e.detail === 0)}
      >
        <motion.span className="plus" animate={{ rotate: open ? 45 : 0 }} transition={{ duration: calm || instant ? 0 : 0.17 }}>
          <Plus size={18} aria-hidden="true" />
        </motion.span>
        New payment
      </motion.button>
      {/* A2: the panel is laid out at its final size and uncovered from the top right, so nothing reflows.
          The shadow sits on this wrapper, outside the clip. */}
      <div className="morph-shadow">
        <AnimatePresence custom={instant}>
          {open && (
            <motion.div
              className="morph-panel"
              variants={{
                hidden: calm ? { opacity: 0, clipPath: FULL } : { opacity: 1, clipPath: SEED },
                shown: { opacity: 1, clipPath: FULL, transition: { duration: calm ? 0.15 : 0.25, ease: ease.out } },
                gone: (byKey: boolean) =>
                  byKey
                    ? { opacity: 0, transition: { duration: 0 } }
                    : calm
                      ? { opacity: 0, pointerEvents: 'none', transition: { duration: 0.15 } }
                      : { clipPath: SEED, opacity: 0, pointerEvents: 'none', transition: { duration: 0.16, ease: ease.out, opacity: { delay: 0.08, duration: 0.08 } } },
              }}
              initial={instant ? false : 'hidden'}
              animate="shown"
              exit="gone"
            >
              <MenuTiles instant={instant} onPick={() => close(false)} />
            </motion.div>
          )}
        </AnimatePresence>
      </div>
    </div>
  );
}

/** Phone browsers: the bottom bar itself becomes the menu, pinching first and then springing (A2). */
export function useDockMorph(barWidth: number, menuHeight: number) {
  const calm = useCalm();
  const menu = useMorphMenu();
  const bar = { width: barWidth, height: 64 };
  const animate = menu.open
    ? calm || menu.instant
      ? { width: barWidth, height: menuHeight }
      : { width: [null, barWidth * 0.67, barWidth], height: [null, 96, menuHeight] }
    : bar;
  const transition = calm || menu.instant
    ? { duration: 0 }
    : menu.open
      ? {
          width: { duration: 0.56, times: [0, 0.14, 1], ease: [ease.push, [0.2, 1.5, 0.4, 1] as [number, number, number, number]] },
          height: { duration: 0.46, times: [0, 0.18, 1], ease: [ease.push, [0.2, 1.12, 0.4, 1] as [number, number, number, number]] },
        }
      : { width: spring.closeW, height: spring.close };
  return { ...menu, animate, transition };
}
