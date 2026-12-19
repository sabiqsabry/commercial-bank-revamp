import { AnimatePresence, motion } from 'motion/react';
import { useCallback, useEffect, useRef, useState, type FormEvent, type ReactNode } from 'react';
import { Link } from 'react-router';
import { ArrowLeft, Download, Fingerprint, Printer } from 'lucide-react';
import { SIMULATED_BIOMETRIC, UnknownOutcomeError, type PaymentRequest, type Receipt } from '../../data/BankingRepository';
import { useRepo } from '../../data/context';
import { formatDate, formatDateTime, formatMoney } from '../../domain/format';
import type { Payee, SavedBiller } from '../../domain/models';
import { useCalm } from '../../app/prefs';
import { Confetti, DrawnIcon, shieldPaths, SuccessMorph } from '../../design/anim';
import { OtpField } from '../../design/fields';
import { ease } from '../../design/motion';
import { useAction, useToast } from '../../design/overlays';
import { Button, cx, Facts, Notice, PageHead, Panel } from '../../design/ui';
import { downloadText, receiptText } from '../shared/files';

export interface Draft {
  request: Omit<PaymentRequest, 'otp' | 'idempotencyKey'>;
  /** Review rows; the flow adds amount, fee and total. */
  rows: (readonly [string, string])[];
  fee: number;
  /** Button text naming the action and amount. */
  action: string;
  done: string;
  celebrate?: boolean;
  savePayee?: Omit<Payee, 'id'>;
  saveBiller?: Omit<SavedBiller, 'due' | 'dueDate'>;
}

type Step = 'form' | 'review' | 'auth' | 'done';
const steps: [Step, string][] = [['form', 'Details'], ['review', 'Review'], ['auth', 'Authorise'], ['done', 'Receipt']];

interface Props {
  title: string;
  sub?: string;
  /** The form stays mounted so going back keeps what was typed. */
  children: (review: (draft: Draft) => void) => ReactNode;
}

export function PaymentFlow(props: Props) {
  const [round, setRound] = useState(0);
  return <Flow key={round} {...props} again={() => setRound((r) => r + 1)} />;
}

function Flow({ title, sub, children, again }: Props & { again: () => void }) {
  const repo = useRepo();
  const calm = useCalm();
  const toast = useToast();
  const [step, setStep] = useState<Step>('form');
  const [draft, setDraft] = useState<(Draft & { key: string }) | null>(null);
  const [receipt, setReceipt] = useState<Receipt | null>(null);
  const [unknown, setUnknown] = useState(false);
  const [otp, setOtp] = useState('');
  const { busy, error, setError, run } = useAction();
  const head = useRef<HTMLHeadingElement>(null);
  const moved = useRef(false);

  const go = useCallback((next: Step) => {
    moved.current = true;
    setError(null);
    setStep(next);
  }, [setError]);

  useEffect(() => {
    if (!moved.current) return;
    window.scrollTo(0, 0);
    if (step === 'form') document.querySelector<HTMLElement>('.page-head h1')?.focus({ preventScroll: true });
  }, [step]);

  // Focus the step heading once it has mounted, so it is announced.
  const focusHead = useCallback((el: HTMLHeadingElement | null) => {
    head.current = el;
    if (el && moved.current) el.focus({ preventScroll: true });
  }, []);

  const review = (d: Draft) => {
    setDraft({ ...d, key: crypto.randomUUID() });
    setOtp('');
    go('review');
  };

  const submit = (code: string) =>
    run(async () => {
      if (!draft) return;
      try {
        const result = await repo.submitPayment({ ...draft.request, idempotencyKey: draft.key, otp: code });
        if (result.status === 'completed' || result.status === 'scheduled') {
          if (draft.savePayee) await repo.addPayee(draft.savePayee).catch(() => {});
          if (draft.saveBiller) await repo.addSavedBiller(draft.saveBiller).catch(() => {});
        }
        setReceipt(result);
        go('done');
      } catch (e) {
        if (!(e instanceof UnknownOutcomeError)) throw e;
        setUnknown(true);
        go('done');
      }
    });

  // An unknown outcome is not a receipt: the stepper stays on Authorise.
  const at = unknown ? 'auth' : step;
  const index = steps.findIndex(([s]) => s === at);
  const total = draft ? draft.request.amount + draft.fee : 0;

  const receiptRows = (r: Receipt): (readonly [string, string])[] => [
    ['Reference', r.reference],
    ['Status', r.status === 'completed' ? 'Completed' : 'Scheduled'],
    ['Made on', formatDateTime(r.date)],
    ...(draft?.rows ?? []),
    ['Amount', formatMoney(r.amount)],
    ['Fee', formatMoney(r.fee)],
    ['Total', formatMoney(r.amount + r.fee)],
  ];

  return (
    <div className={cx('flow', step !== 'form' && 'flow-narrow')}>
      <PageHead title={title} sub={step === 'form' ? sub : undefined} />
      <ol className="stepper" aria-label="Progress">
        {steps.map(([s, label], i) => (
          <li key={s} aria-current={s === at ? 'step' : undefined} className={cx(i <= index && 'is-on')}>{label}</li>
        ))}
        <motion.li aria-hidden="true" className="stepper-bar" animate={{ scaleX: (index + 1) / steps.length }} transition={{ duration: calm ? 0 : 0.485, ease: ease.page }} />
      </ol>

      {/* B-B4: horizontal push between details and review */}
      <motion.div
        hidden={step !== 'form'}
        initial={false}
        animate={step === 'form' ? { opacity: 1, x: 0 } : { opacity: 0, x: calm ? 0 : '-12%' }}
        transition={{ duration: calm ? 0.15 : 0.35, ease: ease.push }}
      >
        {children(review)}
      </motion.div>

      <AnimatePresence mode="popLayout" initial={false}>
        {step === 'review' && draft && (
          <motion.div key="review" initial={calm ? { opacity: 0 } : { opacity: 0, x: '12%' }} animate={{ opacity: 1, x: 0 }} exit={{ opacity: 0, transition: { duration: 0.12 } }} transition={{ duration: 0.35, ease: ease.push }}>
            <Panel>
              <h2 ref={focusHead} tabIndex={-1}>Check the details</h2>
              <p className="big num">{formatMoney(draft.request.amount)}</p>
              <Facts rows={[...draft.rows, ['Amount', formatMoney(draft.request.amount)], ['Fee', formatMoney(draft.fee)], ['Total', formatMoney(total)]]} />
              <div className="actions">
                <Button variant="primary" onClick={() => go('auth')}>Continue to authorise</Button>
                <Button icon={ArrowLeft} onClick={() => go('form')}>Edit details</Button>
              </div>
            </Panel>
          </motion.div>
        )}

        {step === 'auth' && draft && (
          // B-B7: the authorise step rises, marking a change of mode
          <motion.div key="auth" initial={calm ? { opacity: 0 } : { opacity: 0, y: 24 }} animate={{ opacity: 1, y: 0 }} exit={{ opacity: 0, transition: { duration: 0.12 } }} transition={{ duration: calm ? 0.15 : 0.3, ease: ease.out }}>
            <Panel className="auth-panel">
              <DrawnIcon paths={shieldPaths} />
              <h2 ref={focusHead} tabIndex={-1}>Authorise this payment</h2>
              <p>
                <strong className="num">{formatMoney(total)}</strong> · {draft.request.recipientName}
              </p>
              <form
                onSubmit={(e: FormEvent) => {
                  e.preventDefault();
                  if (otp.length === 6) void submit(otp);
                }}
              >
                <OtpField value={otp} onChange={setOtp} error={error} />
                <Button variant="primary" type="submit" block busy={busy} disabled={otp.length < 6}>{draft.action}</Button>
                <Button block icon={Fingerprint} disabled={busy} onClick={() => void submit(SIMULATED_BIOMETRIC)}>Approve with fingerprint (simulated)</Button>
                <Button block variant="ghost" disabled={busy} onClick={() => go('review')}>Back to review</Button>
              </form>
              <p className="sr-only" role="status">{busy ? 'Sending. Please wait.' : ''}</p>
            </Panel>
          </motion.div>
        )}

        {step === 'done' && unknown && (
          <motion.div key="unknown" initial={{ opacity: 0 }} animate={{ opacity: 1 }}>
            <Panel>
              <h2 ref={focusHead} tabIndex={-1}>We can’t confirm this yet</h2>
              <Notice tone="warning" title="Do not send it again">
                The bank did not answer in time. The money may or may not have left your account. Check the transaction history first.
              </Notice>
              <div className="actions">
                <Link className="btn btn-primary" to="/accounts/all">Open transaction history</Link>
                <Link className="btn btn-secondary" to="/">Go to Home</Link>
              </div>
            </Panel>
          </motion.div>
        )}

        {step === 'done' && receipt && draft && (
          <motion.div key="done" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.25 }}>
            <Panel className="receipt printable">
              {draft.celebrate && receipt.status === 'completed' && <Confetti />}
              <SuccessMorph />
              <h2 ref={focusHead} tabIndex={-1}>{receipt.status === 'scheduled' ? 'Payment scheduled' : draft.done}</h2>
              <p className="big num">{formatMoney(receipt.amount)}</p>
              {receipt.status === 'scheduled' && receipt.request.when.type !== 'now' && (
                <p className="muted">First payment on {formatDate(receipt.request.when.date)}. No money has moved yet.</p>
              )}
              {/* B-B12: the receipt builds, 200 ms each, 30 ms apart, all settled by 500 ms */}
              <dl className="facts">
                {receiptRows(receipt).map(([k, v], i) => (
                  <motion.div key={k} initial={calm ? false : { opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.2, delay: Math.min(0.1 + i * 0.03, 0.3) }}>
                    <dt>{k}</dt>
                    <dd>{v}</dd>
                  </motion.div>
                ))}
              </dl>
              <div className="actions no-print">
                <Button icon={Download} onClick={() => { downloadText(`receipt-${receipt.reference}.txt`, receiptText(receiptRows(receipt))); toast('Receipt downloaded'); }}>Download receipt</Button>
                <Button icon={Printer} onClick={() => window.print()}>Print</Button>
              </div>
              <div className="actions no-print">
                <Link className="btn btn-primary" to="/">Done</Link>
                <Button onClick={again}>Make another</Button>
                {receipt.status === 'scheduled' && <Link className="btn btn-ghost" to="/pay/scheduled">View scheduled</Link>}
              </div>
              <p className="muted small">Unofficial concept · demo data</p>
            </Panel>
          </motion.div>
        )}
      </AnimatePresence>
    </div>
  );
}
