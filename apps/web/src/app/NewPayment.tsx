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
  const [open, setOpen] = useState(false);
  const button = useRef<HTMLButtonElement>(null);
  const root = useRef<HTMLDivElement>(null);
  const close = useCallback((restore = true) => {
    setOpen(false);
    if (restore) button.current?.focus({ preventScroll: true });
  }, []);

  useEffect(() => {
    if (!open) return;
    const t = setTimeout(() => root.current?.querySelector<HTMLElement>('.menu-tile')?.focus({ preventScroll: true }), 130);
    const key = (e: KeyboardEvent) => {
      if (e.key === 'Escape') close();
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
  }, [open, close]);

  return { open, setOpen, close, button, root };
}

/** The tiles blur in once the surface has begun to grow (A2), and flash when pressed (A3). */
export function MenuTiles({ onPick }: { onPick: () => void }) {
  const calm = useCalm();
  const navigate = useNavigate();
  return (
    <motion.div
      className="menu-tiles"
      role="group"
      aria-label="New payment"
      initial={{ opacity: 0, filter: calm ? 'blur(0px)' : 'blur(10px)' }}
      animate={{ opacity: 1, filter: 'blur(0px)', transition: calm ? { duration: 0.15 } : { delay: 0.115, duration: 0.16 } }}
      exit={{ opacity: 0, filter: calm ? 'blur(0px)' : 'blur(10px)', transition: { duration: calm ? 0.1 : 0.05 } }}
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

/** Desktop and tablet: the button stays put (A1) and a panel grows out of it (A2). */
export function NewPaymentButton() {
  const { open, setOpen, close, button, root } = useMorphMenu();
  const calm = useCalm();

  useEffect(() => {
    const on = () => setOpen(true);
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
        onClick={() => setOpen(!open)}
      >
        <motion.span className="plus" animate={{ rotate: open ? 45 : 0 }} transition={{ duration: calm ? 0 : 0.17 }}>
          <Plus size={18} aria-hidden="true" />
        </motion.span>
        New payment
      </motion.button>
      <AnimatePresence>
        {open && (
          <motion.div
            className="morph-panel"
            initial={calm ? { opacity: 0, width: 420, height: 228 } : { opacity: 1, width: 164, height: 44 }}
            animate={{ opacity: 1, width: 420, height: 228 }}
            exit={
              calm
                ? { opacity: 0, transition: { duration: 0.15 } }
                : { width: 164, height: 0, opacity: 0, transition: { height: spring.close, width: spring.closeW, opacity: { delay: 0.12, duration: 0.1 } } }
            }
            transition={calm ? { duration: 0.15 } : { width: spring.morphWCalm, height: spring.morphH }}
          >
            <MenuTiles onPick={() => close(false)} />
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

/** Phone browsers: the bottom bar itself becomes the menu, pinching first and then springing (A2). */
export function useDockMorph(barWidth: number, menuHeight: number) {
  const calm = useCalm();
  const menu = useMorphMenu();
  const bar = { width: barWidth, height: 64 };
  const animate = menu.open
    ? calm
      ? { width: barWidth, height: menuHeight }
      : { width: [null, barWidth * 0.67, barWidth], height: [null, 96, menuHeight] }
    : bar;
  const transition = calm
    ? { duration: 0 }
    : menu.open
      ? {
          width: { duration: 0.56, times: [0, 0.14, 1], ease: [ease.push, [0.2, 1.5, 0.4, 1] as [number, number, number, number]] },
          height: { duration: 0.46, times: [0, 0.18, 1], ease: [ease.push, [0.2, 1.12, 0.4, 1] as [number, number, number, number]] },
        }
      : { width: spring.closeW, height: spring.close };
  return { ...menu, animate, transition };
}
