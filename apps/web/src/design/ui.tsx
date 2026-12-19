import { motion } from 'motion/react';
import { useId, useState, type ButtonHTMLAttributes, type InputHTMLAttributes, type ReactNode, type SelectHTMLAttributes } from 'react';
import {
  ArrowDownLeft, Banknote, Bus, CircleAlert, CircleCheck, CreditCard, Eye, EyeOff, Film, HeartPulse, Info, Landmark,
  Receipt, ShoppingBag, ShoppingCart, ArrowLeftRight, Utensils, PiggyBank, Percent, type LucideIcon,
} from 'lucide-react';
import { formatDate, formatMoney } from '../domain/format';
import type { Currency, Transaction } from '../domain/models';
import { usePrefs } from '../app/prefs';
import { spring } from './motion';

export const cx = (...c: (string | false | null | undefined)[]) => c.filter(Boolean).join(' ');

type ButtonProps = ButtonHTMLAttributes<HTMLButtonElement> & {
  variant?: 'primary' | 'secondary' | 'ghost' | 'danger';
  busy?: boolean;
  icon?: LucideIcon;
  block?: boolean;
  small?: boolean;
};

/** While busy the label stays in place (same width) and a spinner sits over it. */
export function Button({ variant = 'secondary', busy, icon: Icon, block, small, className, children, disabled, type = 'button', ...rest }: ButtonProps) {
  return (
    <button
      type={type}
      className={cx('btn', `btn-${variant}`, block && 'btn-block', small && 'btn-small', className)}
      disabled={disabled || busy}
      aria-busy={busy || undefined}
      {...rest}
    >
      <span className={cx('btn-label', busy && 'is-busy')}>
        {Icon && <Icon size={18} aria-hidden="true" />}
        {children}
      </span>
      {busy && <span className="spinner" aria-hidden="true" />}
    </button>
  );
}

export function IconButton({ icon: Icon, label, badge, ...rest }: ButtonHTMLAttributes<HTMLButtonElement> & { icon: LucideIcon; label: string; badge?: number }) {
  return (
    <button type="button" className="icon-btn" aria-label={badge ? `${label}, ${badge} unread` : label} title={label} {...rest}>
      <Icon size={20} aria-hidden="true" />
      {badge ? <span className="badge" aria-hidden="true">{badge}</span> : null}
    </button>
  );
}

function FieldShell({ id, label, hint, error, children }: { id: string; label: string; hint?: ReactNode; error?: string | null; children: ReactNode }) {
  return (
    <div className={cx('field', error && 'has-error')}>
      <label htmlFor={id}>{label}</label>
      {children}
      {error ? (
        <p className="field-error" id={`${id}-msg`} role="alert">
          <CircleAlert size={15} aria-hidden="true" />
          {error}
        </p>
      ) : hint ? (
        <p className="field-hint" id={`${id}-msg`}>{hint}</p>
      ) : null}
    </div>
  );
}

type InputProps = InputHTMLAttributes<HTMLInputElement> & { label: string; hint?: ReactNode; error?: string | null; prefix?: string };

export function TextField({ label, hint, error, prefix, id, type = 'text', className, ...rest }: InputProps) {
  const auto = useId();
  const fid = id ?? auto;
  const [show, setShow] = useState(false);
  const password = type === 'password';
  return (
    <FieldShell id={fid} label={label} hint={hint} error={error}>
      <div className={cx('control', className)}>
        {prefix && <span className="prefix" aria-hidden="true">{prefix}</span>}
        <input
          id={fid}
          type={password && show ? 'text' : type}
          aria-invalid={error ? true : undefined}
          aria-describedby={error || hint ? `${fid}-msg` : undefined}
          {...rest}
        />
        {password && (
          <button type="button" className="affix-btn" onClick={() => setShow(!show)} aria-label={show ? 'Hide password' : 'Show password'} aria-pressed={show}>
            {show ? <EyeOff size={18} aria-hidden="true" /> : <Eye size={18} aria-hidden="true" />}
          </button>
        )}
      </div>
    </FieldShell>
  );
}

export function SelectField({ label, hint, error, children, id, ...rest }: SelectHTMLAttributes<HTMLSelectElement> & { label: string; hint?: ReactNode; error?: string | null }) {
  const auto = useId();
  const fid = id ?? auto;
  return (
    <FieldShell id={fid} label={label} hint={hint} error={error}>
      <div className="control">
        <select id={fid} aria-invalid={error ? true : undefined} aria-describedby={error || hint ? `${fid}-msg` : undefined} {...rest}>
          {children}
        </select>
      </div>
    </FieldShell>
  );
}

export function Toggle({ label, hint, checked, onChange, disabled }: { label: string; hint?: string; checked: boolean; onChange: (v: boolean) => void; disabled?: boolean }) {
  const id = useId();
  return (
    <div className="toggle-row">
      <div>
        <span id={id}>{label}</span>
        {hint && <p className="muted small" id={`${id}-hint`}>{hint}</p>}
      </div>
      <button
        type="button"
        role="switch"
        className="switch"
        aria-checked={checked}
        aria-labelledby={id}
        aria-describedby={hint ? `${id}-hint` : undefined}
        disabled={disabled}
        onClick={() => onChange(!checked)}
      >
        <span />
      </button>
    </div>
  );
}

/** Segmented control with the A4 sliding lens. */
export function Segmented<T extends string>({ label, value, options, onChange }: { label: string; value: T; options: readonly (readonly [T, string])[]; onChange: (v: T) => void }) {
  const id = useId();
  return (
    <div className="segmented" role="group" aria-label={label}>
      {options.map(([v, text]) => (
        <button type="button" key={v} aria-pressed={v === value} onClick={() => onChange(v)}>
          {v === value && <motion.span layoutId={`seg-${id}`} className="seg-pill" transition={spring.lens} />}
          <span>{text}</span>
        </button>
      ))}
    </div>
  );
}

/** A balance. Respects "hide balances". Amounts in confirmations use formatMoney directly and are never hidden. */
export function Balance({ cents, currency = 'LKR', className }: { cents: number; currency?: Currency; className?: string }) {
  const { prefs } = usePrefs();
  if (prefs.hideBalances) {
    return (
      <span className={cx('num', className)}>
        <span aria-hidden="true">{currency} ••••••</span>
        <span className="sr-only">Balance hidden</span>
      </span>
    );
  }
  return <span className={cx('num', className)}>{formatMoney(cents, currency)}</span>;
}

export function Panel({ title, action, children, className, flush }: { title?: string; action?: ReactNode; children: ReactNode; className?: string; flush?: boolean }) {
  const id = useId();
  return (
    <section className={cx('panel', flush && 'panel-flush', className)} aria-labelledby={title ? id : undefined}>
      {title && (
        <header className="panel-head">
          <h2 id={id}>{title}</h2>
          {action}
        </header>
      )}
      {children}
    </section>
  );
}

export function PageHead({ title, sub, children }: { title: string; sub?: ReactNode; children?: ReactNode }) {
  return (
    <header className="page-head">
      <div>
        <h1 tabIndex={-1}>{title}</h1>
        {sub && <p className="muted">{sub}</p>}
      </div>
      {children && <div className="page-actions">{children}</div>}
    </header>
  );
}

export function Empty({ title, children }: { title: string; children?: ReactNode }) {
  return (
    <div className="empty">
      <p><strong>{title}</strong></p>
      {children}
    </div>
  );
}

export function Notice({ tone = 'info', title, children }: { tone?: 'info' | 'warning' | 'error' | 'success'; title?: string; children?: ReactNode }) {
  const Icon = tone === 'info' ? Info : tone === 'success' ? CircleCheck : CircleAlert;
  return (
    <div className={`notice notice-${tone}`} role={tone === 'error' ? 'alert' : undefined}>
      <Icon size={18} aria-hidden="true" />
      <div>
        {title && <strong>{title}</strong>}
        {children && <div>{children}</div>}
      </div>
    </div>
  );
}

export function Skeleton({ lines = 3 }: { lines?: number }) {
  return (
    <div className="skeleton" role="status" aria-label="Loading">
      {Array.from({ length: lines }, (_, i) => <span key={i} />)}
    </div>
  );
}

export function Facts({ rows }: { rows: (readonly [string, ReactNode] | null | false | undefined)[] }) {
  return (
    <dl className="facts">
      {rows.map((r) => r && (
        <div key={r[0]}>
          <dt>{r[0]}</dt>
          <dd>{r[1]}</dd>
        </div>
      ))}
    </dl>
  );
}

const categoryIcons: Record<string, LucideIcon> = {
  groceries: ShoppingCart, transport: Bus, dining: Utensils, bills: Receipt, shopping: ShoppingBag, health: HeartPulse,
  entertainment: Film, income: ArrowDownLeft, cash: Banknote, transfer: ArrowLeftRight, 'own-transfer': Landmark,
  card: CreditCard, savings: PiggyBank, fees: Percent,
};

export function CategoryIcon({ category }: { category: string }) {
  const Icon = categoryIcons[category] ?? ArrowLeftRight;
  return (
    <span className="cat-icon" aria-hidden="true">
      <Icon size={18} />
    </span>
  );
}

export function Amount({ cents, currency = 'LKR' }: { cents: number; currency?: Currency }) {
  return <span className={cx('num amount', cents > 0 && 'amount-in')}>{formatMoney(cents, currency, true)}</span>;
}

/** Records as a table on wide screens; each row becomes a two-line item on phones. */
export function TxnTable({ rows, currency = 'LKR', onOpen, caption }: { rows: Transaction[]; currency?: Currency | ((t: Transaction) => Currency); onOpen: (t: Transaction) => void; caption: string }) {
  if (!rows.length) return <Empty title="No transactions found"><p className="muted">Try a wider date range or clear the filters.</p></Empty>;
  return (
    <table className="txns">
      <caption className="sr-only">{caption}</caption>
      <thead>
        <tr>
          <th scope="col">Description</th>
          <th scope="col">Date</th>
          <th scope="col">Method</th>
          <th scope="col" className="right">Amount</th>
        </tr>
      </thead>
      <tbody>
        {rows.map((t) => (
          <tr key={t.id} onClick={() => onOpen(t)}>
            <td className="t-title">
              <CategoryIcon category={t.category} />
              <button type="button" className="row-link" onClick={(e) => { e.stopPropagation(); onOpen(t); }}>
                {t.title}
              </button>
            </td>
            <td className="t-date muted">{formatDate(t.date)}</td>
            <td className="t-method muted">{t.method}</td>
            <td className="t-amount right">
              <Amount cents={t.amount} currency={typeof currency === 'function' ? currency(t) : currency} />
            </td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}
