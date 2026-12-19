import { useState, type FormEvent } from 'react';
import { Link, useParams } from 'react-router';
import { Gauge, HelpCircle, Info, LogOut, Monitor, Palette, ShieldCheck, Smartphone, UserRound } from 'lucide-react';
import logo from '../../assets/logo.svg';
import { usePrefs, type Prefs } from '../../app/prefs';
import { useSession } from '../../app/session';
import { useBank, useRepo } from '../../data/context';
import { formatDateTime, formatMoney, parseMoney } from '../../domain/format';
import type { Device, Limits } from '../../domain/models';
import { OtpField } from '../../design/fields';
import { Sheet, useAction, useToast } from '../../design/overlays';
import { Button, cx, Empty, Facts, Notice, PageHead, Panel, TextField, Toggle } from '../../design/ui';

const sections = [
  { id: 'profile', label: 'Profile', icon: UserRound },
  { id: 'security', label: 'Security', icon: ShieldCheck },
  { id: 'limits', label: 'Transaction limits', icon: Gauge },
  { id: 'appearance', label: 'Appearance', icon: Palette },
  { id: 'help', label: 'Help', icon: HelpCircle },
  { id: 'about', label: 'About', icon: Info },
] as const;

function Profile() {
  const { user } = useBank();
  const { signOut } = useSession();
  return (
    <Panel title="Profile">
      <Facts rows={[['Name', user.fullName], ['Email', user.email], ['Mobile', user.mobile], ['Last sign-in', formatDateTime(user.lastLogin)]]} />
      <p className="muted small">To change these details, a live service would ask you to verify with a code. Editing is not part of this demo.</p>
      <Button icon={LogOut} onClick={() => signOut('You signed out.')}>Sign out</Button>
    </Panel>
  );
}

function Security() {
  const { devices } = useBank();
  const repo = useRepo();
  const toast = useToast();
  const [removing, setRemoving] = useState<Device | null>(null);
  const [current, setCurrent] = useState('');
  const [next, setNext] = useState('');
  const [again, setAgain] = useState('');
  const [otp, setOtp] = useState('');
  const [tried, setTried] = useState(false);
  const device = useAction();
  const password = useAction();
  const errors = {
    current: current ? null : 'Enter your current password.',
    next: next.length >= 8 && /[a-z]/i.test(next) && /\d/.test(next) ? null : 'Use at least 8 characters with a letter and a number.',
    again: again === next ? null : 'The two passwords do not match.',
    otp: otp.length === 6 ? null : 'Enter the 6-digit code.',
  };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (Object.values(errors).some(Boolean)) return setTried(true);
    void password.run(async () => {
      await repo.changePassword(current, next, otp);
      setCurrent(''); setNext(''); setAgain(''); setOtp(''); setTried(false);
      toast('Password changed');
    });
  };
  return (
    <div className="stack">
      <Panel title="Your devices" flush>
        <ul className="list">
          {devices.map((d) => (
            <li key={d.id} className="list-row tall">
              {d.name.includes('Mac') ? <Monitor size={20} aria-hidden="true" /> : <Smartphone size={20} aria-hidden="true" />}
              <span className="grow">
                <strong>{d.name}</strong>
                <span className="muted small">{d.current ? 'This session’s trusted device' : `Last used ${formatDateTime(d.lastUsed)}`}</span>
              </span>
              {d.current ? <span className="status is-active">Current</span> : <Button small onClick={() => setRemoving(d)}>Remove<span className="sr-only"> {d.name}</span></Button>}
            </li>
          ))}
        </ul>
      </Panel>
      <Panel title="Change password">
        <form className="stack" noValidate onSubmit={submit}>
          <input className="sr-only" tabIndex={-1} aria-hidden="true" autoComplete="username" value="demo" readOnly />
          <TextField label="Current password" type="password" autoComplete="current-password" value={current} onChange={(e) => setCurrent(e.target.value)} error={tried ? errors.current : null} />
          <TextField label="New password" type="password" autoComplete="new-password" value={next} onChange={(e) => setNext(e.target.value)} error={tried ? errors.next : null} hint="At least 8 characters with a letter and a number. Paste and password managers work." />
          <TextField label="Repeat new password" type="password" autoComplete="new-password" value={again} onChange={(e) => setAgain(e.target.value)} error={tried ? errors.again : null} />
          <OtpField value={otp} onChange={setOtp} error={tried ? errors.otp : null} />
          {password.error && <Notice tone="error">{password.error}</Notice>}
          <Button variant="primary" type="submit" busy={password.busy}>Change password</Button>
        </form>
      </Panel>
      <Sheet open={removing !== null} onClose={() => setRemoving(null)} title="Remove this device?" kind="dialog">
        {removing && (
          <>
            <p>{removing.name} will be signed out and must be registered again before it can be used.</p>
            <div className="actions">
              <Button variant="danger" busy={device.busy} onClick={() => void device.run(async () => { await repo.removeDevice(removing.id); setRemoving(null); toast('Device removed'); })}>Remove device</Button>
              <Button onClick={() => setRemoving(null)}>Keep</Button>
            </div>
          </>
        )}
      </Sheet>
    </div>
  );
}

const limitLabels: [keyof Limits, string][] = [
  ['ownAccounts', 'Between my accounts'],
  ['withinBank', 'To ComBank accounts'],
  ['otherBanks', 'To other banks'],
  ['bills', 'Bill payments'],
  ['qr', 'QR payments'],
];

function LimitSettings() {
  const { limits, maxLimits, usedToday } = useBank();
  const repo = useRepo();
  const toast = useToast();
  const text = (c: number) => formatMoney(c).replace('LKR ', '');
  const [values, setValues] = useState(() => Object.fromEntries(limitLabels.map(([k]) => [k, text(limits[k])])) as Record<keyof Limits, string>);
  const [confirm, setConfirm] = useState<Limits | null>(null);
  const [otp, setOtp] = useState('');
  const [tried, setTried] = useState(false);
  const { busy, error, setError, run } = useAction();
  const errorFor = (k: keyof Limits) => {
    const v = parseMoney(values[k]);
    if (v === null) return 'Enter an amount.';
    return v > maxLimits[k] ? `The bank maximum is ${formatMoney(maxLimits[k])}.` : null;
  };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (limitLabels.some(([k]) => errorFor(k))) return setTried(true);
    setOtp('');
    setError(null);
    setConfirm(Object.fromEntries(limitLabels.map(([k]) => [k, parseMoney(values[k])])) as unknown as Limits);
  };
  return (
    <Panel title="Daily transaction limits">
      <p className="muted">Lower a limit to protect your money. You cannot go above the bank maximum.</p>
      <form className="stack" noValidate onSubmit={submit}>
        {limitLabels.map(([k, label]) => (
          <TextField
            key={k}
            label={label}
            prefix="LKR"
            inputMode="decimal"
            value={values[k]}
            onChange={(e) => setValues({ ...values, [k]: e.target.value })}
            error={tried ? errorFor(k) : null}
            hint={`Maximum ${formatMoney(maxLimits[k])} · used today ${formatMoney(usedToday[k])}`}
          />
        ))}
        <Button variant="primary" type="submit">Save limits</Button>
      </form>
      <Sheet open={confirm !== null} onClose={() => setConfirm(null)} title="Confirm new limits" kind="dialog">
        {confirm && (
          <form
            className="stack"
            onSubmit={(e) => {
              e.preventDefault();
              void run(async () => {
                await repo.setLimits(confirm, otp);
                setConfirm(null);
                toast('Limits saved');
              });
            }}
          >
            <Facts rows={limitLabels.map(([k, label]) => [label, formatMoney(confirm[k])] as const)} />
            <OtpField value={otp} onChange={setOtp} error={error} />
            <Button variant="primary" type="submit" busy={busy} disabled={otp.length < 6}>Confirm limits</Button>
          </form>
        )}
      </Sheet>
    </Panel>
  );
}

function Appearance() {
  const { prefs, update } = usePrefs();
  const themes: [Prefs['theme'], string][] = [['system', 'Follow my device'], ['light', 'Light'], ['dark', 'Dark']];
  return (
    <Panel title="Appearance">
      <fieldset>
        <legend>Theme</legend>
        <div className="choices">
          {themes.map(([v, label]) => (
            <label key={v} className={cx('choice', prefs.theme === v && 'is-on')}>
              <input type="radio" name="theme" checked={prefs.theme === v} onChange={() => update({ theme: v })} />
              <strong>{label}</strong>
            </label>
          ))}
        </div>
      </fieldset>
      <Toggle label="Larger text & simple view" hint="Bigger type, more space and less movement." checked={prefs.simple} onChange={(simple) => update({ simple })} />
      <Toggle label="Hide balances" hint="Balances show as dots until you turn this off." checked={prefs.hideBalances} onChange={(hideBalances) => update({ hideBalances })} />
      <Toggle label="Keyboard shortcuts" hint="“/” searches, “n” opens New payment." checked={prefs.shortcuts} onChange={(shortcuts) => update({ shortcuts })} />
      <div className="field">
        <span className="legend-like">Language</span>
        <p>English</p>
        <p className="field-hint"><span lang="si">සිංහල</span> and <span lang="ta">தமிழ்</span> are coming.</p>
      </div>
    </Panel>
  );
}

const faqs = [
  ['How do I freeze a card?', 'Open Cards, choose the card, then Freeze card. You can unfreeze it at any time.'],
  ['When does money reach another bank?', 'CEFTS arrives within seconds. SLIPS and RTGS follow banking days. The review screen shows the expected day.'],
  ['What if a payment result is unknown?', 'Do not send it again. Check transaction history first.'],
  ['Why was my amount rejected?', 'It is either above your daily limit or more than the available balance including the fee.'],
  ['How do I try the unknown-result screen?', 'Demo only: type “timeout” as the note on a transfer.'],
];

function Help() {
  return (
    <Panel title="Help">
      {faqs.map(([q, a]) => (
        <details key={q}>
          <summary>{q}</summary>
          <p>{a}</p>
        </details>
      ))}
      <h3>Keyboard</h3>
      <Facts rows={[['Search transactions', <kbd key="a">/</kbd>], ['New payment', <kbd key="b">n</kbd>], ['Close a panel or menu', <kbd key="c">Esc</kbd>], ['Move between cards', <span key="d"><kbd>←</kbd> <kbd>→</kbd></span>]]} />
    </Panel>
  );
}

function About() {
  return (
    <Panel title="About">
      <img className="about-logo" src={logo} alt="Commercial Bank" width="200" height="60" />
      <Notice tone="warning" title="Unofficial redesign concept · demo data">
        This is not a Commercial Bank of Ceylon PLC product and is not affiliated with or endorsed by the bank. Names, numbers, amounts, rates and fees are fictional or illustrative. No real banking takes place and nothing leaves your browser. The logo and app icon are the bank’s trademarks, used only to present this concept.
      </Notice>
      <p>Developed by novusian.</p>
      <p className="muted small">Set in Inter (SIL Open Font License) with Lucide icons (ISC). Version 0.1 concept.</p>
    </Panel>
  );
}

const views = { profile: Profile, security: Security, limits: LimitSettings, appearance: Appearance, help: Help, about: About };

export function SettingsPage() {
  const { section = 'profile' } = useParams();
  const View = views[section as keyof typeof views];
  return (
    <>
      <PageHead title="Settings" />
      <div className="settings">
        <nav className="subnav" aria-label="Settings">
          {sections.map(({ id, label, icon: Icon }) => (
            <Link key={id} to={`/settings/${id}`} className={cx(section === id && 'active')} aria-current={section === id ? 'page' : undefined}>
              <Icon size={18} aria-hidden="true" /> {label}
            </Link>
          ))}
        </nav>
        <div className="settings-body">
          {View ? <View /> : <Empty title="No such setting"><Link to="/settings">Back to settings</Link></Empty>}
        </div>
      </div>
    </>
  );
}
