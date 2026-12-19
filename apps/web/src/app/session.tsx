import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from 'react';
import { Button } from '../design/ui';
import { Sheet } from '../design/overlays';

const IDLE_MS = 5 * 60_000;
const WARN_S = 60;

const Ctx = createContext<{ signedIn: boolean; fresh: boolean; signIn: () => void; signOut: (reason?: string) => void; reason: string | null } | null>(null);

export function useSession() {
  const ctx = useContext(Ctx);
  if (!ctx) throw new Error('SessionProvider missing');
  return ctx;
}

export function SessionProvider({ children }: { children: ReactNode }) {
  const [signedIn, setSignedIn] = useState(() => sessionStorage.getItem('cb.auth') === '1');
  const [fresh, setFresh] = useState(false);
  const [reason, setReason] = useState<string | null>(null);

  const signIn = useCallback(() => {
    sessionStorage.setItem('cb.auth', '1');
    setReason(null);
    setFresh(true);
    setSignedIn(true);
  }, []);
  const signOut = useCallback((why?: string) => {
    sessionStorage.removeItem('cb.auth');
    setReason(why ?? null);
    setFresh(false);
    setSignedIn(false);
  }, []);

  const value = useMemo(() => ({ signedIn, fresh, signIn, signOut, reason }), [signedIn, fresh, signIn, signOut, reason]);
  return (
    <Ctx.Provider value={value}>
      {children}
      {signedIn && <IdleGuard signOut={signOut} />}
    </Ctx.Provider>
  );
}

/** Warns a minute before an idle session ends and lets the customer extend it. */
function IdleGuard({ signOut }: { signOut: (reason: string) => void }) {
  const [left, setLeft] = useState<number | null>(null);
  const last = useRef(0);

  useEffect(() => {
    last.current = Date.now();
    const touch = () => {
      // Once the warning is up, only the button extends the session.
      if (Date.now() - last.current < IDLE_MS) last.current = Date.now();
    };
    const events = ['pointerdown', 'keydown', 'scroll'] as const;
    events.forEach((e) => window.addEventListener(e, touch, { passive: true, capture: true }));
    const timer = setInterval(() => {
      const remaining = Math.ceil((IDLE_MS + WARN_S * 1000 - (Date.now() - last.current)) / 1000);
      if (remaining <= 0) signOut('You were signed out after a period of inactivity.');
      else setLeft(remaining <= WARN_S ? remaining : null);
    }, 1000);
    return () => {
      clearInterval(timer);
      events.forEach((e) => window.removeEventListener(e, touch, { capture: true }));
    };
  }, [signOut]);

  const extend = () => {
    last.current = Date.now();
    setLeft(null);
  };

  return (
    <Sheet open={left !== null} onClose={extend} title="Are you still there?" kind="dialog">
      <p>
        For your security you will be signed out in <strong className="num">{left}</strong> seconds.
      </p>
      <div className="actions">
        <Button variant="primary" onClick={extend}>Stay signed in</Button>
        <Button onClick={() => signOut('You signed out.')}>Sign out now</Button>
      </div>
    </Sheet>
  );
}
