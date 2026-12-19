import { useCallback, useRef, useState, type FormEvent, type ReactNode } from 'react';
import { useBank } from '../../data/context';
import { formatMoney, maskAccount } from '../../domain/format';
import { Roll } from '../../design/anim';
import { Balance, Facts, Panel, SelectField } from '../../design/ui';
import { usePrefs } from '../../app/prefs';

/** Errors show after a field is left (or on submit), then update live while it is fixed. */
export function useFormErrors<K extends string>(errors: Partial<Record<K, string | null>>) {
  const [touched, setTouched] = useState<Partial<Record<K, boolean>>>({});
  const [tried, setTried] = useState(false);
  const form = useRef<HTMLFormElement>(null);
  const show = (k: K) => (tried || touched[k] ? errors[k] ?? null : null);
  const blur = (k: K) => () => setTouched((t) => ({ ...t, [k]: true }));
  const submit = useCallback(
    (ok: () => void) => (e: FormEvent) => {
      e.preventDefault();
      if (Object.values(errors).some(Boolean)) {
        setTried(true);
        setTimeout(() => form.current?.querySelector<HTMLElement>('[aria-invalid="true"]')?.focus(), 0);
      } else ok();
    },
    [errors],
  );
  return { form, show, blur, submit };
}

export function useLkrAccounts() {
  return useBank().accounts.filter((a) => a.currency === 'LKR');
}

export function AccountSelect({ label, value, onChange, exclude, error }: { label: string; value: string; onChange: (v: string) => void; exclude?: string; error?: string | null }) {
  const accounts = useLkrAccounts().filter((a) => a.id !== exclude);
  const { prefs } = usePrefs();
  return (
    <SelectField
      label={label}
      value={value}
      onChange={(e) => onChange(e.target.value)}
      error={error}
      hint={prefs.hideBalances ? 'Balance hidden' : `Available ${formatMoney(accounts.find((a) => a.id === value)?.available ?? 0)}`}
    >
      {accounts.map((a) => (
        <option key={a.id} value={a.id}>
          {a.name} {maskAccount(a.number)}
        </option>
      ))}
    </SelectField>
  );
}

/** Desktop side panel that keeps the money facts in view while typing. */
export function FormLayout({ children, available, limitLeft, amount, fee, extra }: {
  children: ReactNode;
  available: number;
  limitLeft?: number;
  amount: number;
  fee: number;
  extra?: ReactNode;
}) {
  return (
    <div className="cols">
      <Panel>{children}</Panel>
      <aside className="stack" aria-label="Summary">
        <Panel title="Summary">
          <Facts
            rows={[
              ['Available to spend', <Balance key="a" cents={available} />],
              limitLeft !== undefined && ['Daily limit left', formatMoney(limitLeft)],
              ['Fee', formatMoney(fee)],
              ['Total', <Roll key="t" text={formatMoney(amount + fee)} />],
            ]}
          />
          {extra}
        </Panel>
      </aside>
    </div>
  );
}
