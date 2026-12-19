import { AnimatePresence, motion } from 'motion/react';
import { useId, useState, type Ref } from 'react';
import { CircleAlert } from 'lucide-react';
import { formatMoney, parseMoney } from '../domain/format';
import { useCalm } from '../app/prefs';
import { cx } from './ui';

/** Amount entry. The large echo below builds digit by digit (B-B9, 120 ms) and never delays typing. */
export function AmountField({ label, value, onChange, onBlur, error, hint, quick, inputRef }: {
  label: string;
  value: string;
  onChange: (v: string) => void;
  onBlur?: () => void;
  error?: string | null;
  hint?: string;
  quick?: { label: string; cents: number }[];
  inputRef?: Ref<HTMLInputElement>;
}) {
  const id = useId();
  const calm = useCalm();
  const cents = parseMoney(value);
  const echo = cents === null || cents === 0 ? '' : formatMoney(cents);
  const tidy = () => {
    if (cents !== null && cents > 0) onChange(formatMoney(cents).replace('LKR ', ''));
    onBlur?.();
  };
  return (
    <div className={cx('field amount-field', error && 'has-error')}>
      <label htmlFor={id}>{label}</label>
      <div className="control">
        <span className="prefix" aria-hidden="true">LKR</span>
        <input
          id={id}
          ref={inputRef}
          inputMode="decimal"
          autoComplete="off"
          placeholder="0.00"
          value={value}
          onChange={(e) => onChange(e.target.value)}
          onBlur={tidy}
          aria-invalid={error ? true : undefined}
          aria-describedby={`${id}-msg`}
        />
      </div>
      <div className="amount-echo num" aria-hidden="true">
        {[...echo].map((c, i) => (
          <motion.span key={`${i}-${c}`} initial={calm ? false : { opacity: 0, y: 6 }} animate={{ opacity: 1, y: 0 }} transition={{ duration: 0.12 }}>
            {c === ' ' ? '\u00a0' : c}
          </motion.span>
        ))}
      </div>
      {error ? (
        <p className="field-error" id={`${id}-msg`} role="alert">
          <CircleAlert size={15} aria-hidden="true" />
          {error}
        </p>
      ) : (
        <p className="field-hint" id={`${id}-msg`}>{hint ?? 'Amount in Sri Lankan rupees.'}</p>
      )}
      {quick && (
        <div className="chips">
          {quick.map((q) => (
            <button type="button" className="chip" key={q.label} onClick={() => onChange(formatMoney(q.cents).replace('LKR ', ''))}>
              {q.label}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}

/** One real input (paste and autofill work) drawn as six boxes. */
export function OtpField({ value, onChange, error }: { value: string; onChange: (v: string) => void; error?: string | null }) {
  const id = useId();
  const calm = useCalm();
  const [focus, setFocus] = useState(false);
  return (
    <div className={cx('field', error && 'has-error')}>
      <label htmlFor={id}>6-digit code</label>
      <div className="otp">
        <input
          id={id}
          value={value}
          onChange={(e) => onChange(e.target.value.replace(/\D/g, '').slice(0, 6))}
          inputMode="numeric"
          autoComplete="one-time-code"
          onFocus={() => setFocus(true)}
          onBlur={() => setFocus(false)}
          aria-invalid={error ? true : undefined}
          aria-describedby={`${id}-msg`}
        />
        {Array.from({ length: 6 }, (_, i) => (
          <span key={i} aria-hidden="true" className={cx('otp-box', focus && i === Math.min(value.length, 5) && 'is-caret')}>
            <AnimatePresence>
              {value[i] && (
                <motion.b initial={calm ? false : { opacity: 0, scale: 0.6 }} animate={{ opacity: 1, scale: 1 }} exit={{ opacity: 0 }} transition={{ duration: 0.12 }}>
                  {value[i]}
                </motion.b>
              )}
            </AnimatePresence>
          </span>
        ))}
      </div>
      {error ? (
        <p className="field-error" id={`${id}-msg`} role="alert">
          <CircleAlert size={15} aria-hidden="true" />
          {error}
        </p>
      ) : (
        <p className="field-hint" id={`${id}-msg`}>Demo code: 123456. You can paste it.</p>
      )}
    </div>
  );
}
