import { AnimatePresence, motion } from 'motion/react';
import { createContext, useCallback, useContext, useEffect, useId, useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import { CircleCheck, X } from 'lucide-react';
import { useCalm } from '../app/prefs';
import { spring } from './motion';

export function useMedia(query: string) {
  const [match, setMatch] = useState(() => matchMedia(query).matches);
  useEffect(() => {
    const m = matchMedia(query);
    const on = () => setMatch(m.matches);
    on();
    m.addEventListener('change', on);
    return () => m.removeEventListener('change', on);
  }, [query]);
  return match;
}

export const usePhone = () => useMedia('(max-width: 699px)');

interface SheetProps {
  open: boolean;
  onClose: () => void;
  title: string;
  children: ReactNode;
  /** `dialog` is a small centred confirmation; `drawer` is a side panel (bottom sheet on phones). */
  kind?: 'drawer' | 'dialog';
}

/**
 * Native <dialog> for focus trapping, inertness and Esc; the panel inside it carries the motion
 * (A12 / B-C9). Focus returns to whatever opened it.
 */
export function Sheet(props: SheetProps) {
  return <AnimatePresence>{props.open && <SheetBody key="sheet" {...props} />}</AnimatePresence>;
}

function SheetBody({ onClose, title, children, kind = 'drawer' }: SheetProps) {
  const ref = useRef<HTMLDialogElement>(null);
  const calm = useCalm();
  const phone = usePhone();
  const id = useId();
  const [opener] = useState(() => document.activeElement as HTMLElement | null);

  useLayoutEffect(() => {
    const d = ref.current;
    if (d && !d.open) d.showModal();
    return () => {
      d?.close();
      opener?.focus?.({ preventScroll: true });
    };
  }, [opener]);

  const hidden = calm || kind === 'dialog' ? { opacity: 0, scale: calm ? 1 : 0.96 } : phone ? { y: '100%' } : { x: '100%' };
  const shown = { opacity: 1, scale: 1, x: 0, y: 0 };
  const transition = calm ? { duration: 0.15 } : kind === 'dialog' ? { duration: 0.2 } : phone ? spring.sheet : spring.drawer;

  return (
    <dialog
      ref={ref}
      className={`overlay overlay-${kind}`}
      aria-labelledby={id}
      onCancel={(e) => {
        e.preventDefault();
        onClose();
      }}
    >
      <motion.div className="scrim" initial={{ opacity: 0 }} animate={{ opacity: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.25 }} onClick={onClose} />
      <motion.div
        className="sheet"
        initial={hidden}
        animate={shown}
        exit={{ ...hidden, transition: calm ? { duration: 0.15 } : { type: 'spring', stiffness: 280, damping: 32, restDelta: 1 } }}
        transition={transition}
        drag={phone && kind === 'drawer' && !calm ? 'y' : false}
        dragConstraints={{ top: 0, bottom: 0 }}
        dragElastic={{ top: 0, bottom: 0.6 }}
        onDragEnd={(_, info) => (info.offset.y > 110 || info.velocity.y > 600) && onClose()}
        dragListener={false}
      >
        {kind === 'drawer' && <span className="grab" aria-hidden="true" />}
        <header className="sheet-head">
          <h2 id={id}>{title}</h2>
          <button type="button" className="icon-btn" aria-label="Close" onClick={onClose}>
            <X size={20} aria-hidden="true" />
          </button>
        </header>
        <motion.div
          className="sheet-body"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ delay: calm ? 0 : 0.12, duration: calm ? 0.15 : 0.3 }}
        >
          {children}
        </motion.div>
      </motion.div>
    </dialog>
  );
}

/** A9: anchored popover, 200 ms in and 130 ms out. Closes on Esc, outside press or focus leaving. */
export function Popover({ trigger, label, children, align = 'end' }: {
  trigger: (props: { onClick: () => void; 'aria-expanded': boolean; 'aria-haspopup': 'true' }) => ReactNode;
  label: string;
  children: (close: () => void) => ReactNode;
  align?: 'start' | 'end';
}) {
  const [open, setOpen] = useState(false);
  const calm = useCalm();
  const root = useRef<HTMLDivElement>(null);
  const close = useCallback(() => {
    setOpen(false);
    root.current?.querySelector('button')?.focus({ preventScroll: true });
  }, []);

  useEffect(() => {
    if (!open) return;
    root.current?.querySelector<HTMLElement>('.popover button')?.focus({ preventScroll: true });
    const down = (e: PointerEvent) => !root.current?.contains(e.target as Node) && setOpen(false);
    document.addEventListener('pointerdown', down);
    return () => document.removeEventListener('pointerdown', down);
  }, [open]);

  return (
    <div
      className="popover-root"
      ref={root}
      onKeyDown={(e) => {
        if (!open) return;
        if (e.key === 'Escape') {
          e.stopPropagation();
          close();
        }
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
          e.preventDefault();
          const items = [...(root.current?.querySelectorAll<HTMLElement>('.popover button') ?? [])];
          const i = items.indexOf(document.activeElement as HTMLElement);
          items[(i + (e.key === 'ArrowDown' ? 1 : -1) + items.length) % items.length]?.focus();
        }
      }}
      onBlur={(e) => {
        if (open && e.relatedTarget && !root.current?.contains(e.relatedTarget as Node)) setOpen(false);
      }}
    >
      {trigger({ onClick: () => setOpen((o) => !o), 'aria-expanded': open, 'aria-haspopup': 'true' })}
      <AnimatePresence>
        {open && (
          <motion.div
            className={`popover popover-${align}`}
            role="group"
            aria-label={label}
            initial={{ opacity: 0, scale: calm ? 1 : 0.96 }}
            animate={{ opacity: 1, scale: 1, transition: { duration: 0.2 } }}
            exit={{ opacity: 0, transition: { duration: 0.13 } }}
          >
            {children(close)}
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}

const ToastCtx = createContext<(message: string) => void>(() => {});
export const useToast = () => useContext(ToastCtx);

export function ToastProvider({ children }: { children: ReactNode }) {
  const [toast, setToast] = useState<{ id: number; message: string } | null>(null);
  const show = useCallback((message: string) => setToast({ id: Date.now(), message }), []);
  useEffect(() => {
    if (!toast) return;
    const t = setTimeout(() => setToast(null), 5000);
    return () => clearTimeout(t);
  }, [toast]);
  return (
    <ToastCtx.Provider value={show}>
      {children}
      <div className="toast-region" role="status">
        <AnimatePresence>
          {toast && (
            <motion.div key={toast.id} className="toast" initial={{ opacity: 0, y: 16 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, transition: { duration: 0.13 } }} transition={{ duration: 0.2 }}>
              <CircleCheck size={18} aria-hidden="true" />
              {toast.message}
            </motion.div>
          )}
        </AnimatePresence>
      </div>
    </ToastCtx.Provider>
  );
}

/** Runs an async action with a busy flag and an error message, and refuses to run twice at once. */
export function useAction() {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const lock = useRef(false);
  const run = useCallback(async (fn: () => Promise<void>) => {
    if (lock.current) return;
    lock.current = true;
    setBusy(true);
    setError(null);
    try {
      await fn();
    } catch (e) {
      setError(e instanceof Error ? e.message : 'Something went wrong. Try again.');
    } finally {
      lock.current = false;
      setBusy(false);
    }
  }, []);
  return { busy, error, setError, run };
}
