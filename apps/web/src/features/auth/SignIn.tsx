import { AnimatePresence, motion } from 'motion/react';
import { useCallback, useEffect, useState, type FormEvent, type ReactNode } from 'react';
import { ArrowLeft, Fingerprint } from 'lucide-react';
import logo from '../../assets/logo.svg';
import { useCalm } from '../../app/prefs';
import { useSession } from '../../app/session';
import { useRepo } from '../../data/context';
import { DrawnIcon, fingerprintPaths } from '../../design/anim';
import { OtpField } from '../../design/fields';
import { Sheet, useAction } from '../../design/overlays';
import { Button, Notice, TextField } from '../../design/ui';
import { Onboarding } from './Onboarding';
import { Splash } from './Splash';

const prompts = ['Pay a bill', 'Send money', 'Freeze a card', 'Find a transaction'];

/** B-C6 typewriter (60 ms type, 30 ms delete), decorative and hidden from screen readers. */
function Typewriter() {
  const calm = useCalm();
  const [state, setState] = useState({ word: 0, length: 0, deleting: false });
  const word = prompts[state.word]!;
  useEffect(() => {
    if (calm) return;
    const full = !state.deleting && state.length === word.length;
    const t = setTimeout(
      () =>
        setState((s) => {
          if (full) return { ...s, deleting: true };
          if (s.deleting && s.length === 0) return { word: (s.word + 1) % prompts.length, length: 0, deleting: false };
          return { ...s, length: s.length + (s.deleting ? -1 : 1) };
        }),
      full ? 1600 : state.deleting ? 30 : 60,
    );
    return () => clearTimeout(t);
  }, [state, word, calm]);
  return (
    <p className="typewriter" aria-hidden="true">
      {calm ? 'Pay, send and manage cards' : word.slice(0, state.length)}
      {!calm && <span className="caret" />}
    </p>
  );
}

function BrandPanel() {
  return (
    <aside className="brand-panel">
      {/* B-C1 ripple, B-C2 logo pop */}
      <div className="ripples" aria-hidden="true">
        <i /><i /><i /><i />
      </div>
      <motion.div className="brand-badge" initial={{ scale: 0.25, opacity: 0 }} animate={{ scale: 1, opacity: 1 }} transition={{ duration: 0.4, ease: 'easeOut' }}>
        <img src={logo} alt="Commercial Bank" width="220" height="66" />
      </motion.div>
      <p className="brand-line">Online banking, made calm and clear.</p>
      <Typewriter />
      <p className="brand-foot">Unofficial redesign concept · demo data<br />Not affiliated with or endorsed by Commercial Bank of Ceylon PLC.</p>
    </aside>
  );
}

type Step = 'username' | 'password' | 'otp';

export function SignIn() {
  const repo = useRepo();
  const { signIn, reason } = useSession();
  const [splash, setSplash] = useState(() => !sessionStorage.getItem('cb.splash'));
  const [tour, setTour] = useState(() => !localStorage.getItem('cb.onboarded'));
  const [step, setStep] = useState<Step>('username');
  const [username, setUsername] = useState('');
  const [password, setPassword] = useState('');
  const [otp, setOtp] = useState('');
  const [help, setHelp] = useState(false);
  const [bio, setBio] = useState(false);
  const [usernameError, setUsernameError] = useState<string | null>(null);
  const { busy, error, setError, run } = useAction();

  const endSplash = useCallback(() => {
    sessionStorage.setItem('cb.splash', '1');
    setSplash(false);
  }, []);
  const endTour = () => {
    localStorage.setItem('cb.onboarded', '1');
    setTour(false);
  };

  useEffect(() => {
    document.title = 'Sign in · ComBank Digital (unofficial concept)';
  }, []);

  useEffect(() => {
    if (!bio) return;
    const t = setTimeout(signIn, 1400);
    return () => clearTimeout(t);
  }, [bio, signIn]);

  const go = (next: Step) => {
    setError(null);
    setStep(next);
  };

  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (step === 'username') {
      if (!username.trim()) return setUsernameError('Enter your username.');
      go('password');
    } else if (step === 'password') {
      void run(async () => {
        await repo.signIn(username, password);
        setStep('otp');
      });
    } else {
      void run(async () => {
        await repo.verifyOtp(otp);
        signIn();
      });
    }
  };

  const titles: Record<Step, [string, ReactNode]> = {
    username: ['Sign in', 'Use your online banking username.'],
    password: ['Enter your password', <>Signing in as <strong>{username}</strong></>],
    otp: ['Check your phone', 'We sent a 6-digit code to +94 7• ••• •000.'],
  };

  return (
    <>
      <AnimatePresence>{splash && <Splash onDone={endSplash} />}</AnimatePresence>
      {tour ? (
        !splash && <Onboarding onDone={endTour} />
      ) : (
        <div className="signin">
          <BrandPanel />
          <main className="signin-main">
            <div className="signin-top">
              <div className="languages" role="group" aria-label="Language">
                <button type="button" aria-pressed="true">EN</button>
                <button type="button" disabled lang="si" title="Sinhala is coming">සිං</button>
                <button type="button" disabled lang="ta" title="Tamil is coming">தமிழ்</button>
                <span className="muted small">Sinhala and Tamil coming</span>
              </div>
            </div>
            <div className="signin-card">
              <img className="signin-logo" src={logo} alt="Commercial Bank" width="170" height="51" />
              {reason && <Notice>{reason}</Notice>}
              {/* B-C3: old heading leaves in 150 ms, new one arrives in 250 ms */}
              <AnimatePresence mode="wait" initial={false}>
                <motion.div key={step} initial={{ opacity: 0 }} animate={{ opacity: 1, transition: { duration: 0.25 } }} exit={{ opacity: 0, transition: { duration: 0.15 } }}>
                  <h1>{titles[step][0]}</h1>
                  <p className="muted">{titles[step][1]}</p>
                </motion.div>
              </AnimatePresence>
              <form onSubmit={submit} noValidate>
                {step === 'username' && (
                  <TextField
                    label="Username"
                    name="username"
                    autoComplete="username"
                    autoCapitalize="none"
                    spellCheck={false}
                    autoFocus
                    value={username}
                    error={usernameError}
                    onChange={(e) => {
                      setUsername(e.target.value);
                      setUsernameError(null);
                    }}
                  />
                )}
                {step === 'password' && (
                  <>
                    <input className="sr-only" tabIndex={-1} aria-hidden="true" name="username" autoComplete="username" value={username} readOnly />
                    <TextField label="Password" type="password" name="password" autoComplete="current-password" autoFocus value={password} error={error} onChange={(e) => setPassword(e.target.value)} />
                  </>
                )}
                {step === 'otp' && <OtpField value={otp} onChange={setOtp} error={error} />}
                <Button variant="primary" type="submit" block busy={busy} disabled={(step === 'password' && !password) || (step === 'otp' && otp.length < 6)}>
                  {step === 'otp' ? 'Verify and sign in' : 'Continue'}
                </Button>
                {step === 'username' ? (
                  <Button block icon={Fingerprint} onClick={() => setBio(true)}>Use fingerprint or face (simulated)</Button>
                ) : (
                  <Button block variant="ghost" icon={ArrowLeft} onClick={() => go(step === 'otp' ? 'password' : 'username')}>Back</Button>
                )}
              </form>
              <div className="signin-links">
                <button type="button" className="link" onClick={() => setHelp(true)}>Can’t sign in?</button>
                <button type="button" className="link" onClick={() => setTour(true)}>Take the tour</button>
              </div>
              <Notice title="Demo sign-in">
                Username <code>demo</code> · Password <code>demo1234</code> · Code <code>123456</code>
              </Notice>
              <p className="muted small center phone-only">Unofficial redesign concept · demo data · Developed by novusian</p>
            </div>
          </main>
        </div>
      )}
      <Sheet open={help} onClose={() => setHelp(false)} title="Can’t sign in?">
        <ul className="bullets">
          <li><strong>Forgot your username or password.</strong> In the live service you would verify your identity with a code, then choose a new one.</li>
          <li><strong>Too many attempts.</strong> Wait for the timer shown on screen, then try again. You can see how many attempts are left.</li>
          <li><strong>New phone or too many devices.</strong> Verify with a code and replace an old device, without visiting a branch.</li>
          <li><strong>Code not arriving.</strong> Ask for it again after 30 seconds, or approve on a registered device.</li>
        </ul>
        <p className="muted small">These recovery journeys are proposals and are not simulated in this demo.</p>
      </Sheet>
      <Sheet open={bio} onClose={() => setBio(false)} title="Confirm it’s you" kind="dialog">
        <div className="center">
          <DrawnIcon paths={fingerprintPaths} label="Fingerprint" />
          <p role="status">Simulated biometric check. No sensor is used.</p>
          <Button onClick={() => setBio(false)}>Cancel</Button>
        </div>
      </Sheet>
    </>
  );
}
