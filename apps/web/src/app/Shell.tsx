import { motion } from 'motion/react';
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { Link, useLocation, useNavigate } from 'react-router';
import {
  ArrowLeftRight, Bell, CreditCard, Ellipsis, Eye, EyeOff, House, LogOut, Monitor, Moon, Plus, Search, Settings, Sun, WifiOff,
} from 'lucide-react';
import logo from '../assets/logo.svg';
import mark from '../assets/app-icon.png';
import { useBank } from '../data/context';
import { spring } from '../design/motion';
import { Popover, Sheet, usePhone } from '../design/overlays';
import { cx, IconButton } from '../design/ui';
import { isActive, railItems } from './nav';
import { MenuTiles, NewPaymentButton, OPEN_EVENT, useDockMorph } from './NewPayment';
import { useCalm, usePrefs } from './prefs';
import { useSession } from './session';

export function Credit() {
  return (
    <footer className="credit">
      <p>Unofficial redesign concept · demo data. Not affiliated with or endorsed by Commercial Bank of Ceylon PLC.</p>
      <p>
        <Link to="/settings/about">About</Link> · Developed by NOVUSIAN
      </p>
    </footer>
  );
}

function Rail({ path }: { path: string }) {
  return (
    <div className="rail">
      <Link to="/" className="rail-brand" aria-label="ComBank Digital home, unofficial concept">
        <img className="logo-full" src={logo} alt="Commercial Bank" width="180" height="54" />
        <img className="logo-mark" src={mark} alt="" width="40" height="40" />
      </Link>
      <nav aria-label="Main">
        <ul>
          {railItems.map(({ to, label, icon: Icon }) => {
            const active = isActive(path, to);
            return (
              <li key={to}>
                <Link to={to} aria-current={active ? 'page' : undefined} title={label}>
                  {active && (
                    <motion.span layoutId="rail-lens" className="lens" transition={spring.lens}>
                      <motion.span initial={{ scaleY: 1 }} animate={{ scaleY: [1, 1.3, 1] }} transition={{ duration: 0.3 }} />
                    </motion.span>
                  )}
                  <Icon size={20} aria-hidden="true" />
                  <span className="rail-label">{label}</span>
                </Link>
              </li>
            );
          })}
        </ul>
      </nav>
      <p className="rail-note">Unofficial concept<br />Demo data</p>
    </div>
  );
}

function ThemeMenu() {
  const { prefs, update } = usePrefs();
  const options = [
    ['system', 'System', Monitor],
    ['light', 'Light', Sun],
    ['dark', 'Dark', Moon],
  ] as const;
  const Current = prefs.theme === 'dark' ? Moon : prefs.theme === 'light' ? Sun : Monitor;
  return (
    <Popover label="Theme" trigger={(p) => <IconButton icon={Current} label="Theme" {...p} />}>
      {(close) =>
        options.map(([value, text, Icon]) => (
          <button
            type="button"
            key={value}
            className="menu-item"
            aria-pressed={prefs.theme === value}
            onClick={() => {
              update({ theme: value });
              close();
            }}
          >
            <Icon size={18} aria-hidden="true" /> {text}
          </button>
        ))
      }
    </Popover>
  );
}

function TopBar({ phone }: { phone: boolean }) {
  const { prefs, update } = usePrefs();
  const { user, notifications } = useBank();
  const { signOut } = useSession();
  const navigate = useNavigate();
  const [q, setQ] = useState('');
  const unread = notifications.filter((n) => !n.read).length;
  return (
    <header className="topbar">
      {phone ? (
        <Link to="/" className="topbar-brand" aria-label="Home">
          <img src={logo} alt="Commercial Bank" width="120" height="36" />
        </Link>
      ) : (
        <form
          role="search"
          className="search"
          onSubmit={(e) => {
            e.preventDefault();
            navigate(`/accounts/all?q=${encodeURIComponent(q)}`);
          }}
        >
          <Search size={18} aria-hidden="true" />
          <input id="global-search" aria-label="Search transactions" placeholder="Search transactions" value={q} onChange={(e) => setQ(e.target.value)} />
          {prefs.shortcuts && <kbd aria-hidden="true">/</kbd>}
        </form>
      )}
      <div className="topbar-actions">
        {!phone && <NewPaymentButton />}
        <IconButton
          icon={prefs.hideBalances ? EyeOff : Eye}
          label={prefs.hideBalances ? 'Show balances' : 'Hide balances'}
          aria-pressed={prefs.hideBalances}
          onClick={() => update({ hideBalances: !prefs.hideBalances })}
        />
        <ThemeMenu />
        <IconButton icon={Bell} label="Notifications" badge={unread} onClick={() => navigate('/notifications')} />
        <Popover label="Your account" trigger={(p) => <button type="button" className="avatar" aria-label={`Account menu for ${user.fullName}`} {...p}>{user.initials}</button>}>
          {(close) => (
            <>
              <p className="popover-head"><strong>{user.fullName}</strong></p>
              <button type="button" className="menu-item" onClick={() => { close(); navigate('/settings'); }}>
                <Settings size={18} aria-hidden="true" /> Settings
              </button>
              <button type="button" className="menu-item" onClick={() => signOut('You signed out.')}>
                <LogOut size={18} aria-hidden="true" /> Sign out
              </button>
            </>
          )}
        </Popover>
      </div>
    </header>
  );
}

function BottomBar({ path }: { path: string }) {
  const [width, setWidth] = useState(() => window.innerWidth);
  useEffect(() => {
    const on = () => setWidth(window.innerWidth);
    window.addEventListener('resize', on);
    return () => window.removeEventListener('resize', on);
  }, []);
  const barWidth = Math.min(width - 24, 440);
  const { open, instant, setOpen, close, button, root, animate, transition } = useDockMorph(barWidth, 208);
  const calm = useCalm();
  const [more, setMore] = useState(false);
  const navigate = useNavigate();

  const items = [
    { to: '/', label: 'Home', icon: House },
    { to: '/pay', label: 'Pay', icon: ArrowLeftRight },
    null,
    { to: '/cards', label: 'Cards', icon: CreditCard },
  ];
  const others = railItems.filter((r) => !['/', '/pay', '/cards'].includes(r.to));

  return (
    <div className="bottombar" ref={root}>
      {open && <div className="dock-scrim" onClick={() => close()} />}
      <motion.div className={cx('dock', open && 'is-open')} initial={false} animate={animate} transition={transition}>
        <motion.nav
          aria-label="Main"
          inert={open}
          animate={{ opacity: open ? 0 : 1, filter: open ? 'blur(8px)' : 'blur(0px)' }}
          transition={{ duration: instant ? 0 : 0.08 }}
          style={{ width: barWidth }}
        >
          {items.map((item) =>
            item ? (
              <Link key={item.to} to={item.to} aria-current={isActive(path, item.to) ? 'page' : undefined}>
                {isActive(path, item.to) && (
                  <motion.span layoutId="bar-lens" className="lens" transition={spring.lens}>
                    <motion.span animate={{ scaleY: [1, 1.3, 1] }} transition={{ duration: 0.3 }} />
                  </motion.span>
                )}
                <item.icon size={20} aria-hidden="true" />
                <span>{item.label}</span>
              </Link>
            ) : (
              <span key="gap" className="dock-gap" />
            ),
          )}
          <button type="button" className={cx(others.some((o) => isActive(path, o.to)) && 'is-current')} onClick={() => setMore(true)}>
            {others.some((o) => isActive(path, o.to)) && <motion.span layoutId="bar-lens" className="lens" transition={spring.lens} />}
            <Ellipsis size={20} aria-hidden="true" />
            <span>More</span>
          </button>
        </motion.nav>
        {open && (
          <div className="dock-menu" style={{ width: barWidth }}>
            <MenuTiles instant={instant} onPick={() => close(false)} />
          </div>
        )}
      </motion.div>
      <motion.button
        ref={button}
        type="button"
        className={cx('dock-action', open && 'is-open')}
        aria-label={open ? 'Close payment menu' : 'New payment'}
        aria-expanded={open}
        whileTap={calm ? undefined : { scale: 1.29 }}
        transition={{ type: 'spring', stiffness: 240, damping: 16 }}
        onClick={(e) => setOpen(!open, e.detail === 0)}
      >
        <motion.span animate={{ rotate: open ? 45 : 0 }} transition={{ duration: calm || instant ? 0 : 0.17 }}>
          <Plus size={24} aria-hidden="true" />
        </motion.span>
      </motion.button>
      <Sheet open={more} onClose={() => setMore(false)} title="More">
        <ul className="list">
          {[...others, { to: '/notifications', label: 'Notifications', icon: Bell }].map(({ to, label, icon: Icon }) => (
            <li key={to}>
              <button type="button" className="list-row" onClick={() => { setMore(false); navigate(to); }}>
                <Icon size={20} aria-hidden="true" />
                <span className="grow">{label}</span>
              </button>
            </li>
          ))}
        </ul>
      </Sheet>
    </div>
  );
}

function useOnline() {
  const [online, setOnline] = useState(navigator.onLine);
  useEffect(() => {
    const on = () => setOnline(navigator.onLine);
    window.addEventListener('online', on);
    window.addEventListener('offline', on);
    return () => {
      window.removeEventListener('online', on);
      window.removeEventListener('offline', on);
    };
  }, []);
  return online;
}

/** "/" search, "n" new payment. Can be switched off in Settings (WCAG 2.1.4). */
function useShortcuts(enabled: boolean) {
  useEffect(() => {
    if (!enabled) return;
    const on = (e: KeyboardEvent) => {
      const t = e.target as HTMLElement;
      if (e.metaKey || e.ctrlKey || e.altKey || t.closest('input, textarea, select, dialog')) return;
      if (e.key === '/') {
        e.preventDefault();
        document.getElementById('global-search')?.focus();
      }
      if (e.key === 'n') window.dispatchEvent(new Event(OPEN_EVENT));
    };
    window.addEventListener('keydown', on);
    return () => window.removeEventListener('keydown', on);
  }, [enabled]);
}

export function Shell({ children }: { children: ReactNode }) {
  const { pathname } = useLocation();
  const phone = usePhone();
  const online = useOnline();
  const { prefs } = usePrefs();
  const main = useRef<HTMLElement>(null);
  const previous = useRef(pathname);
  useShortcuts(prefs.shortcuts);

  useEffect(() => {
    const name = railItems.find((r) => isActive(pathname, r.to))?.label ?? 'Notifications';
    document.title = `${name} · ComBank Digital (unofficial concept)`;
    if (previous.current === pathname) return;
    previous.current = pathname;
    window.scrollTo(0, 0);
    main.current?.querySelector<HTMLElement>('h1')?.focus({ preventScroll: true });
  }, [pathname]);

  return (
    <div className="shell">
      <a className="skip" href="#main">Skip to content</a>
      {!phone && <Rail path={pathname} />}
      <div className="shell-main">
        <TopBar phone={phone} />
        {!online && (
          <p className="offline" role="status">
            <WifiOff size={16} aria-hidden="true" /> You are offline. Figures shown may be out of date.
          </p>
        )}
        <main id="main" ref={main}>{children}</main>
        <Credit />
      </div>
      {phone && <BottomBar path={pathname} />}
    </div>
  );
}
