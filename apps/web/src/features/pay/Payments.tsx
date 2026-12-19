import { motion } from 'motion/react';
import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { QrCode } from 'lucide-react';
import { useBank } from '../../data/context';
import { formatDate, formatMoney, maskAccount, parseMoney } from '../../domain/format';
import { checkAmount, limitKey } from '../../domain/rules';
import { useCalm } from '../../app/prefs';
import { AmountField } from '../../design/fields';
import { Button, cx, Empty, Notice, Panel, SelectField, TextField, Toggle } from '../../design/ui';
import { AccountSelect, FormLayout, useFormErrors, useLkrAccounts } from './form';
import { PaymentFlow, type Draft } from './PaymentFlow';

const fromRow = (a: { name: string; number: string }) => ['From', `${a.name} ${maskAccount(a.number)}`] as const;

export function BillPay() {
  return (
    <PaymentFlow title="Pay a bill" sub="Telephone, electricity, water, insurance and government payments.">
      {(review) => <BillForm review={review} />}
    </PaymentFlow>
  );
}

function BillForm({ review }: { review: (d: Draft) => void }) {
  const bank = useBank();
  const [params] = useSearchParams();
  const accounts = useLkrAccounts();
  const initial = bank.savedBillers.find((b) => b.billerId === params.get('biller'));
  const [from, setFrom] = useState(accounts[0]!.id);
  const [savedRef, setSavedRef] = useState(initial?.reference ?? '');
  const [billerId, setBillerId] = useState(initial?.billerId ?? '');
  const [category, setCategory] = useState(bank.billers.find((b) => b.id === initial?.billerId)?.category ?? '');
  const [reference, setReference] = useState(initial?.reference ?? '');
  const [amount, setAmount] = useState('');
  const [save, setSave] = useState(false);
  const [nickname, setNickname] = useState('');

  const account = accounts.find((a) => a.id === from)!;
  const biller = bank.billers.find((b) => b.id === billerId);
  const saved = bank.savedBillers.find((b) => b.reference === savedRef);
  const cents = parseMoney(amount);
  const key = limitKey.bill!;

  const errors = {
    biller: !biller ? 'Choose a biller.' : null,
    reference: biller && !reference.trim() ? `Enter the ${biller.ref.toLowerCase()}.` : null,
    amount: checkAmount({ amount: cents, available: account.available, fee: 0, limit: bank.limits[key], usedToday: bank.usedToday[key] }),
  };
  const { form, show, blur, submit } = useFormErrors(errors);

  const pickSaved = (ref: string) => {
    const b = bank.savedBillers.find((x) => x.reference === ref);
    setSavedRef(ref);
    setBillerId(b?.billerId ?? '');
    setCategory(bank.billers.find((x) => x.id === b?.billerId)?.category ?? '');
    setReference(b?.reference ?? '');
    setAmount('');
  };

  const onReview = () =>
    review({
      request: { kind: 'bill', fromAccountId: from, amount: cents!, recipientName: biller!.name, recipientAccount: reference.trim(), when: { type: 'now' } },
      rows: [fromRow(account), ['Biller', biller!.name], [biller!.ref, reference.trim()], ['Arrives', 'Posted by the biller, usually the same day']],
      fee: 0,
      action: `Pay ${formatMoney(cents!)}`,
      done: 'Bill paid',
      saveBiller: !saved && save ? { billerId, reference: reference.trim(), nickname: nickname.trim() || biller!.name } : undefined,
    });

  return (
    <FormLayout available={account.available} limitLeft={Math.max(0, bank.limits[key] - bank.usedToday[key])} amount={cents ?? 0} fee={0}>
      <form ref={form} className="stack" noValidate onSubmit={submit(onReview)}>
        <fieldset>
          <legend>Saved billers</legend>
          <div className="choices">
            {bank.savedBillers.map((b) => (
              <label key={b.reference} className={cx('choice', savedRef === b.reference && 'is-on')}>
                <input type="radio" name="saved" checked={savedRef === b.reference} onChange={() => pickSaved(b.reference)} />
                <span className="grow">
                  <strong>{b.nickname}</strong>
                  <span className="muted small">{bank.billers.find((x) => x.id === b.billerId)?.name}</span>
                </span>
                {b.due > 0 ? (
                  <span className="right"><span className="num">{formatMoney(b.due)}</span><span className="muted small">due {formatDate(b.dueDate)}</span></span>
                ) : (
                  <span className="muted small">Nothing due</span>
                )}
              </label>
            ))}
            <label className={cx('choice', !savedRef && 'is-on')}>
              <input type="radio" name="saved" checked={!savedRef} onChange={() => pickSaved('')} />
              <strong className="grow">Another biller</strong>
            </label>
          </div>
        </fieldset>
        {!saved && (
          <>
            <div className="pair">
              <SelectField label="Category" value={category} onChange={(e) => { setCategory(e.target.value); setBillerId(''); }}>
                <option value="">All categories</option>
                {[...new Set(bank.billers.map((b) => b.category))].map((c) => <option key={c}>{c}</option>)}
              </SelectField>
              <SelectField label="Biller" value={billerId} onChange={(e) => setBillerId(e.target.value)} onBlur={blur('biller')} error={show('biller')}>
                <option value="">Choose a biller</option>
                {bank.billers.filter((b) => !category || b.category === category).map((b) => <option key={b.id} value={b.id}>{b.name}</option>)}
              </SelectField>
            </div>
            <TextField label={biller?.ref ?? 'Reference number'} value={reference} onChange={(e) => setReference(e.target.value)} onBlur={blur('reference')} error={show('reference')} />
            <Toggle label="Save this biller" checked={save} onChange={setSave} />
            {save && <TextField label="Nickname" value={nickname} onChange={(e) => setNickname(e.target.value)} />}
          </>
        )}
        <AccountSelect label="From account" value={from} onChange={setFrom} />
        <AmountField label="Amount" value={amount} onChange={setAmount} onBlur={blur('amount')} error={show('amount')} quick={saved && saved.due > 0 ? [{ label: `Amount due ${formatMoney(saved.due)}`, cents: saved.due }] : undefined} />
        <Button variant="primary" type="submit">Review payment</Button>
      </form>
    </FormLayout>
  );
}

const merchants = [
  { name: 'Sample Bakery, Colombo 03', id: 'LQR-DEMO-0001', cents: 145000 },
  { name: 'Demo Pharmacy, Kandy', id: 'LQR-DEMO-0002', cents: 0 },
];

export function QrPay() {
  return (
    <PaymentFlow title="Scan QR" sub="Proposed LankaQR integration, simulated here. No camera is used.">
      {(review) => <QrForm review={review} />}
    </PaymentFlow>
  );
}

/** B-C1 and B-C4 kept to the scanner: rings ripple and a dot orbits while "scanning". */
function Scanner() {
  const calm = useCalm();
  return (
    <div className="scanner" aria-hidden="true">
      <div className="ripples"><i /><i /><i /></div>
      {!calm && (
        <motion.span className="orbit" animate={{ rotate: 360 }} transition={{ duration: 2.6, ease: 'linear', repeat: Infinity }}>
          <i />
        </motion.span>
      )}
      <div className="scan-frame"><QrCode size={72} /></div>
    </div>
  );
}

function QrForm({ review }: { review: (d: Draft) => void }) {
  const bank = useBank();
  const accounts = useLkrAccounts();
  const [merchant, setMerchant] = useState<(typeof merchants)[number] | null>(null);
  const [from, setFrom] = useState(accounts[0]!.id);
  const [amount, setAmount] = useState('');
  const account = accounts.find((a) => a.id === from)!;
  const cents = parseMoney(amount);
  const key = limitKey.qr!;
  const errors = {
    amount: checkAmount({ amount: cents, available: account.available, fee: 0, limit: bank.limits[key], usedToday: bank.usedToday[key] }),
  };
  const { form, show, blur, submit } = useFormErrors(errors);

  const scan = (m: (typeof merchants)[number]) => {
    setMerchant(m);
    setAmount(m.cents ? formatMoney(m.cents).replace('LKR ', '') : '');
  };

  return (
    <FormLayout available={account.available} limitLeft={Math.max(0, bank.limits[key] - bank.usedToday[key])} amount={cents ?? 0} fee={0}>
      {!merchant ? (
        <div className="center stack">
          <Scanner />
          <p>A live version would read a merchant’s QR code with the camera or from an image. Choose a sample code to try it.</p>
          <div className="actions">
            {merchants.map((m) => <Button key={m.id} onClick={() => scan(m)}>Scan {m.name}</Button>)}
          </div>
        </div>
      ) : (
        <form
          ref={form}
          className="stack"
          noValidate
          onSubmit={submit(() =>
            review({
              request: { kind: 'qr', fromAccountId: from, amount: cents!, recipientName: merchant.name, recipientAccount: merchant.id, when: { type: 'now' } },
              rows: [fromRow(account), ['Merchant', merchant.name], ['Merchant code', merchant.id], ['Arrives', 'Within seconds']],
              fee: 0,
              action: `Pay ${formatMoney(cents!)}`,
              done: 'Payment made',
              celebrate: true,
            }),
          )}
        >
          <Notice tone="success" title={merchant.name}>Code {merchant.id}</Notice>
          <AccountSelect label="From account" value={from} onChange={setFrom} />
          <AmountField label="Amount" value={amount} onChange={setAmount} onBlur={blur('amount')} error={show('amount')} />
          <Button variant="primary" type="submit">Review payment</Button>
          <Button variant="ghost" onClick={() => setMerchant(null)}>Scan a different code</Button>
        </form>
      )}
    </FormLayout>
  );
}

export function CardPay() {
  return (
    <PaymentFlow title="Pay your credit card" sub="From any of your rupee accounts. No fee.">
      {(review) => <CardPayForm review={review} />}
    </PaymentFlow>
  );
}

function CardPayForm({ review }: { review: (d: Draft) => void }) {
  const bank = useBank();
  const accounts = useLkrAccounts();
  const card = bank.cards.find((c) => c.kind === 'credit' && !c.blocked);
  const [from, setFrom] = useState(accounts[0]!.id);
  const [choice, setChoice] = useState<'minimum' | 'full' | 'other'>('full');
  const [other, setOther] = useState('');
  const account = accounts.find((a) => a.id === from)!;
  const outstanding = card?.outstanding ?? 0;
  const cents = choice === 'minimum' ? card?.minimumDue ?? 0 : choice === 'full' ? outstanding : parseMoney(other);
  const errors = {
    amount:
      cents !== null && cents > outstanding
        ? `The outstanding balance is ${formatMoney(outstanding)}. Enter that or less.`
        : checkAmount({ amount: cents, available: account.available, fee: 0 }),
  };
  const { form, show, blur, submit } = useFormErrors(errors);

  if (!card || outstanding === 0) {
    return <Panel><Empty title={card ? 'Nothing to pay. Your card balance is zero.' : 'You have no active credit card.'} /></Panel>;
  }
  const options = [
    ['minimum', 'Minimum due', card.minimumDue ?? 0],
    ['full', 'Full outstanding', outstanding],
  ] as const;

  return (
    <FormLayout available={account.available} amount={cents ?? 0} fee={0} extra={<p className="muted small">Due {formatDate(card.dueDate!)}. Paying only the minimum means interest on the rest.</p>}>
      <form
        ref={form}
        className="stack"
        noValidate
        onSubmit={submit(() =>
          review({
            request: { kind: 'card', fromAccountId: from, amount: cents!, recipientName: `${card.label} •••• ${card.last4}`, cardId: card.id, when: { type: 'now' } },
            rows: [fromRow(account), ['Card', `${card.label} •••• ${card.last4}`], ['Arrives', 'Within seconds']],
            fee: 0,
            action: `Pay ${formatMoney(cents!)}`,
            done: 'Card payment made',
          }),
        )}
      >
        <AccountSelect label="From account" value={from} onChange={setFrom} />
        <fieldset>
          <legend>How much</legend>
          <div className="choices">
            {options.map(([v, label, value]) => (
              <label key={v} className={cx('choice', choice === v && 'is-on')}>
                <input type="radio" name="amount" checked={choice === v} disabled={value === 0} onChange={() => setChoice(v)} />
                <strong className="grow">{label}</strong>
                <span className="num">{formatMoney(value)}</span>
              </label>
            ))}
            <label className={cx('choice', choice === 'other' && 'is-on')}>
              <input type="radio" name="amount" checked={choice === 'other'} onChange={() => setChoice('other')} />
              <strong className="grow">Another amount</strong>
            </label>
          </div>
        </fieldset>
        {choice === 'other' ? (
          <AmountField label="Amount" value={other} onChange={setOther} onBlur={blur('amount')} error={show('amount')} />
        ) : (
          show('amount') && <Notice tone="error">{show('amount')}</Notice>
        )}
        <Button variant="primary" type="submit">Review payment</Button>
      </form>
    </FormLayout>
  );
}
