import { animate, AnimatePresence, motion } from 'motion/react';
import { useEffect, useId, useRef, useState, type ReactNode } from 'react';
import { useCalm } from '../app/prefs';
import { ease } from './motion';

const played = new Set<string>();

/** A10 / B2: staggered entrance, once per session for each `group`. */
export function useEntrance(group: string) {
  const calm = useCalm();
  const [first] = useState(() => !played.has(group));
  useEffect(() => {
    const t = setTimeout(() => played.add(group), 100);
    return () => clearTimeout(t);
  }, [group]);
  return (i: number) => ({
    initial: first ? (calm ? { opacity: 0 } : { opacity: 0, y: 20 }) : false,
    animate: { opacity: 1, y: 0 },
    transition: calm ? { duration: 0.15 } : { duration: 0.6, ease: ease.enter, delay: Math.min(i, 8) * 0.04 },
  }) as const;
}

/** A11: counts up once. For totals only, never balances, fees or amounts being sent. */
export function CountUp({ value, format }: { value: number; format: (v: number) => string }) {
  const calm = useCalm();
  const ref = useRef<HTMLSpanElement>(null);
  const formatRef = useRef(format);
  useEffect(() => {
    formatRef.current = format;
  });
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (calm) {
      el.textContent = formatRef.current(value);
      return;
    }
    const controls = animate(0, value, {
      duration: 0.61,
      ease: ease.count,
      onUpdate: (v) => (el.textContent = formatRef.current(Math.min(Math.round(v), value))),
    });
    return () => controls.stop();
  }, [value, calm]);
  return (
    <>
      <span aria-hidden="true" ref={ref} className="num" />
      <span className="sr-only">{format(value)}</span>
    </>
  );
}

/** A13 / B-A3 / A15: only the characters that change roll. Screen readers get the final value. */
export function Roll({ text, duration = 0.35 }: { text: string; duration?: number }) {
  const calm = useCalm();
  if (calm) return <span className="num">{text}</span>;
  const chars = [...text];
  return (
    <span className="num roll">
      <span className="sr-only">{text}</span>
      <span aria-hidden="true">
        {chars.map((c, i) => (
          // keyed by place from the right, so unchanged digits stay still
          <span className="roll-slot" key={chars.length - i}>
            <AnimatePresence mode="popLayout" initial={false}>
              <motion.span
                key={c}
                initial={{ y: '80%', opacity: 0 }}
                animate={{ y: '0%', opacity: 1 }}
                exit={{ y: '-80%', opacity: 0 }}
                transition={{ duration, ease: 'easeOut' }}
              >
                {c === ' ' ? '\u00a0' : c}
              </motion.span>
            </AnimatePresence>
          </span>
        ))}
      </span>
    </span>
  );
}

/** B-A1: ring gauge. */
export function Ring({ value, label, size = 112, children }: { value: number; label: string; size?: number; children?: ReactNode }) {
  const calm = useCalm();
  const v = Math.max(0, Math.min(1, value));
  return (
    <div className="ring" style={{ width: size, height: size }} role="img" aria-label={`${label}: ${Math.round(v * 100)}%`}>
      <svg viewBox="0 0 100 100" aria-hidden="true">
        <circle cx="50" cy="50" r="43" className="ring-track" />
        <motion.circle
          cx="50"
          cy="50"
          r="43"
          className="ring-fill"
          transform="rotate(-90 50 50)"
          initial={{ pathLength: calm ? v : 0 }}
          animate={{ pathLength: v }}
          transition={{ duration: calm ? 0 : 0.9, ease: ease.ring }}
        />
      </svg>
      <div className="ring-center" aria-hidden="true">
        {children ?? <span className="num">{Math.round(v * 100)}%</span>}
      </div>
    </div>
  );
}

/** B-A2: linear progress. */
export function Progress({ value, label }: { value: number; label: string }) {
  const calm = useCalm();
  const v = Math.max(0, Math.min(1, value));
  return (
    <div className="progress" role="progressbar" aria-label={label} aria-valuemin={0} aria-valuemax={100} aria-valuenow={Math.round(v * 100)}>
      <motion.span
        initial={{ scaleX: calm ? v : 0 }}
        animate={{ scaleX: v }}
        transition={{ duration: calm ? 0 : 0.8, ease: ease.ring }}
      />
    </div>
  );
}

const points = (values: number[], w: number, h: number, pad = 4) => {
  const min = Math.min(...values);
  const span = Math.max(...values) - min || 1;
  return values.map((v, i) => [
    (i / Math.max(1, values.length - 1)) * w,
    pad + (1 - (v - min) / span) * (h - pad * 2),
  ]) as [number, number][];
};

const path = (p: [number, number][]) => p.map(([x, y], i) => `${i ? 'L' : 'M'}${x.toFixed(1)} ${y.toFixed(1)}`).join('');

/** B-A4: draws once. Decorative thumbnail; the figures beside it carry the information. */
export function Sparkline({ values, label }: { values: number[]; label: string }) {
  const calm = useCalm();
  return (
    <svg className="sparkline" viewBox="0 0 120 36" role="img" aria-label={label} preserveAspectRatio="none">
      <motion.path
        d={path(points(values, 120, 36))}
        initial={{ pathLength: calm ? 1 : 0 }}
        animate={{ pathLength: 1 }}
        transition={{ duration: 0.7, ease: 'linear' }}
      />
    </svg>
  );
}

/** A14: left-to-right wipe. */
export function Wipe({ children, id }: { children: ReactNode; id?: string }) {
  const calm = useCalm();
  return (
    <motion.div
      key={id}
      initial={calm ? false : { clipPath: 'inset(0 100% 0 0)' }}
      animate={{ clipPath: 'inset(0 0% 0 0)' }}
      transition={{ duration: 0.4, ease: 'easeOut', delay: 0.15 }}
    >
      {children}
    </motion.div>
  );
}

/** Area line chart with a zero-free y axis labelled at its ends; a table alternative is offered by callers. */
export function LineChart({ values, label, format, from, to }: { values: number[]; label: string; format: (v: number) => string; from: string; to: string }) {
  const p = points(values, 600, 160, 8);
  const line = path(p);
  const gridId = useId();
  return (
    <figure className="chart">
      <div className="chart-scale muted num">
        <span>High {format(Math.max(...values))}</span>
        <span>Low {format(Math.min(...values))}</span>
      </div>
      <Wipe id={gridId}>
        <svg viewBox="0 0 600 160" preserveAspectRatio="none" role="img" aria-label={label}>
          <path className="chart-area" d={`${line}L600 160L0 160Z`} />
          <path className="chart-line" d={line} />
        </svg>
      </Wipe>
      <figcaption className="chart-axis muted">
        <span>{from}</span>
        <span>{to}</span>
      </figcaption>
    </figure>
  );
}

/** B-B11: small, brief, success only. Falls behind nothing that must be read. */
export function Confetti() {
  const calm = useCalm();
  const [bits] = useState(() =>
    Array.from({ length: 36 }, (_, i) => ({
      x: (i * 61) % 100,
      delay: (i % 9) * 0.07,
      spin: ((i * 137) % 360) - 180,
      drift: ((i * 29) % 60) - 30,
      tone: i % 4,
    })),
  );
  const [done, setDone] = useState(false);
  useEffect(() => {
    const t = setTimeout(() => setDone(true), 3000);
    return () => clearTimeout(t);
  }, []);
  if (calm || done) return null;
  return (
    <div className="confetti" aria-hidden="true">
      {bits.map((b, i) => (
        <motion.i
          key={i}
          className={`c${b.tone}`}
          style={{ left: `${b.x}%` }}
          initial={{ y: -20, x: 0, rotate: 0, opacity: 1 }}
          animate={{ y: 260, x: b.drift, rotate: b.spin * 3, opacity: 0 }}
          transition={{ duration: 2.2, delay: b.delay, ease: [0.3, 0.2, 0.7, 1] }}
        />
      ))}
    </div>
  );
}

/** B-B10: ring turns into a rounded square, then the tick draws. About 600 ms. */
export function SuccessMorph() {
  const calm = useCalm();
  return (
    <svg className="success-morph" viewBox="0 0 80 80" aria-hidden="true">
      <motion.rect
        x="8"
        y="8"
        width="64"
        height="64"
        initial={calm ? false : { rx: 32, rotate: -90, scale: 0.85, opacity: 0 }}
        animate={{ rx: 20, rotate: 0, scale: 1, opacity: 1 }}
        transition={{ duration: 0.34, ease: 'easeOut' }}
      />
      <motion.path
        d="M25 41.5 35.5 52 56 30"
        initial={calm ? false : { pathLength: 0, opacity: 0 }}
        animate={{ pathLength: 1, opacity: 1 }}
        transition={{ duration: 0.26, delay: 0.34, ease: 'easeOut', opacity: { duration: 0.01, delay: 0.34 } }}
      />
    </svg>
  );
}

/** B-B8: outline icon that draws itself (500 ms). */
export function DrawnIcon({ paths, label }: { paths: string[]; label?: string }) {
  const calm = useCalm();
  return (
    <svg className="drawn-icon" viewBox="0 0 24 24" role={label ? 'img' : undefined} aria-label={label} aria-hidden={label ? undefined : true}>
      {paths.map((d) => (
        <motion.path
          key={d}
          d={d}
          initial={calm ? false : { pathLength: 0 }}
          animate={{ pathLength: 1 }}
          transition={{ duration: 0.5, ease: 'easeInOut', delay: 0.1 }}
        />
      ))}
    </svg>
  );
}

export const shieldPaths = ['M12 3 4.5 6v5.5c0 4.6 3.1 8 7.5 9.5 4.4-1.5 7.5-4.9 7.5-9.5V6L12 3Z', 'm8.8 12 2.3 2.3 4.2-4.4'];
export const fingerprintPaths = [
  'M5 9.5a8 8 0 0 1 14 0',
  'M4.5 14c-.2-4.5 3-7.5 7.5-7.5s7.7 3 7.5 7.5',
  'M8 19.5c-1-2-1.3-3.6-1.2-5.5a5.2 5.2 0 0 1 10.4 0c0 1.5 1 2.5 2.3 2',
  'M12 13.5c0 3 1 5.5 3 7',
];
