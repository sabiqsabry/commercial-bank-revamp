import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { useReducedMotion } from 'motion/react';

export interface Prefs {
  theme: 'system' | 'light' | 'dark';
  /** "Larger text & simple view" */
  simple: boolean;
  hideBalances: boolean;
  shortcuts: boolean;
}

const defaults: Prefs = { theme: 'system', simple: false, hideBalances: false, shortcuts: true };

function load(): Prefs {
  try {
    return { ...defaults, ...JSON.parse(localStorage.getItem('cb.prefs') || '{}') };
  } catch {
    return defaults;
  }
}

const Ctx = createContext<{ prefs: Prefs; update: (p: Partial<Prefs>) => void } | null>(null);

export function PrefsProvider({ children }: { children: ReactNode }) {
  const [prefs, setPrefs] = useState(load);
  const update = useCallback((p: Partial<Prefs>) => setPrefs((old) => ({ ...old, ...p })), []);

  useEffect(() => {
    localStorage.setItem('cb.prefs', JSON.stringify(prefs));
    const media = matchMedia('(prefers-color-scheme: dark)');
    const apply = () => {
      const dark = prefs.theme === 'dark' || (prefs.theme === 'system' && media.matches);
      document.documentElement.dataset.theme = dark ? 'dark' : 'light';
    };
    apply();
    if (prefs.simple) document.documentElement.dataset.simple = 'true';
    else delete document.documentElement.dataset.simple;
    media.addEventListener('change', apply);
    return () => media.removeEventListener('change', apply);
  }, [prefs]);

  const value = useMemo(() => ({ prefs, update }), [prefs, update]);
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function usePrefs() {
  const ctx = useContext(Ctx);
  if (!ctx) throw new Error('PrefsProvider missing');
  return ctx;
}

/** True when the OS asks for reduced motion, or the customer chose the simple view. */
export function useCalm(): boolean {
  const reduced = useReducedMotion();
  const { prefs } = usePrefs();
  return Boolean(reduced) || prefs.simple;
}
