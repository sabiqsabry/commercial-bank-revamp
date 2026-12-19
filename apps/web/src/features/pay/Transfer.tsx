import { useState } from 'react';
import { useSearchParams } from 'react-router';
import { useBank, useRepo } from '../../data/context';
import type { When } from '../../data/BankingRepository';
import { formatDate, formatMoney, isoDay, maskAccount, parseMoney } from '../../domain/format';
import type { Frequency } from '../../domain/models';
import { allowedRails, arrivalDay, checkAmount, feeFor, limitKey, railNames, type Rail } from '../../domain/rules';
import { AmountField } from '../../design/fields';
import { Button, cx, Segmented, SelectField, TextField, Toggle } from '../../design/ui';
import { AccountSelect, FormLayout, useFormErrors, useLkrAccounts } from './form';
import { PaymentFlow, type Draft } from './PaymentFlow';

type Kind = 'own' | 'combank' | 'other';

const titles: Record<Kind, [string, string]> = {
  own: ['Between my accounts', 'Moves at once. No fee.'],
  combank: ['To a ComBank account', 'Arrives at once. No fee.'],
  other: ['To another bank', 'Choose CEFTS, SLIPS or RTGS. Fees and arrival are shown before you approve.'],
};

export function Transfer({ kind }: { kind: Kind }) {
  return (
    <PaymentFlow title={titles[kind][0]} sub={titles[kind][1]}>
      {(review) => <TransferForm kind={kind} review={review} />}
    </PaymentFlow>
  );
}

export function arrivalText(rail: Rail | undefined, now: Date) {
  if (!rail || rail === 'cefts') return 'Within seconds';
  const day = arrivalDay(rail, now);
  return day === isoDay(now) ? 'Today' : `By ${formatDate(day)}`;
}

function TransferForm({ kind, review }: { kind: Kind; review: (d: Draft) => void }) {
  const bank = useBank();
  const repo = useRepo();
  const [params] = useSearchParams();
  const accounts = useLkrAccounts();
  const now = repo.now();
  const tomorrow = isoDay(new Date(now.getTime() + 86_400_000));

  const payees = bank.payees.filter((p) => (kind === 'combank' ? p.bank === 'Commercial Bank' : p.bank !== 'Commercial Bank'));
  const preset = payees.find((p) => p.id === params.get('payee'));

  const [from, setFrom] = useState(params.get('from') ?? accounts[0]!.id);
  const [to, setTo] = useState(accounts.find((a) => a.id !== (params.get('from') ?? accounts[0]!.id))!.id);
  const [payeeId, setPayeeId] = useState(preset?.id ?? '');
  const [name, setName] = useState(preset?.name ?? '');
  const [bankName, setBankName] = useState(preset?.bank ?? '');
  const [number, setNumber] = useState(preset?.account ?? '');
  const [save, setSave] = useState(false);
  const [amount, setAmount] = useState('');
  const [rail, setRail] = useState<Rail>('cefts');
  const [purpose, setPurpose] = useState('');
  const [note, setNote] = useState('');
  const [whenType, setWhenType] = useState<When['type']>('now');
  const [date, setDate] = useState(tomorrow);
  const [frequency, setFrequency] = useState<Frequency>('Monthly');

  const fromAccount = accounts.find((a) => a.id === from)!;
  const toId = to === from ? accounts.find((a) => a.id !== from)!.id : to;
  const cents = parseMoney(amount);
  const rails = allowedRails(cents ?? 0);
  const activeRail = kind === 'other' ? (rails.includes(rail) ? rail : rails[0]!) : undefined;
  const fee = feeFor(kind, activeRail, bank.fees);
  const key = limitKey[kind]!;
  const isNew = kind !== 'own' && !payeeId;

  const errors = {
    amount: checkAmount({
      amount: cents,
      available: whenType === 'now' ? fromAccount.available : Number.MAX_SAFE_INTEGER,
      fee,
      limit: bank.limits[key],
      usedToday: whenType === 'now' ? bank.usedToday[key] : 0,
    }),
    name: isNew && !name.trim() ? 'Enter the account holder’s name.' : null,
    bank: isNew && kind === 'other' && !bankName ? 'Choose a bank.' : null,
    number: isNew && !(kind === 'combank' ? /^\d{10}$/ : /^\d{6,18}$/).test(number)
      ? kind === 'combank' ? 'A ComBank account number has 10 digits.' : 'Enter 6 to 18 digits.'
      : null,
    purpose: kind === 'other' && !purpose ? 'Choose the purpose of this payment.' : null,
    date: whenType !== 'now' && date < tomorrow ? 'Choose a date after today.' : null,
  };
  const { form, show, blur, submit } = useFormErrors(errors);

  const pick = (id: string) => {
    const p = payees.find((x) => x.id === id);
    setPayeeId(p?.id ?? '');
    setName(p?.name ?? '');
    setBankName(p?.bank ?? '');
    setNumber(p?.account ?? '');
  };

  const onReview = () => {
    const toAccount = bank.accounts.find((a) => a.id === toId)!;
    const recipientName = kind === 'own' ? toAccount.name : name.trim();
    const recipientBank = kind === 'other' ? bankName : 'Commercial Bank';
    const recipientAccount = kind === 'own' ? toAccount.number : number;
    const when: When = whenType === 'now' ? { type: 'now' } : whenType === 'later' ? { type: 'later', date } : { type: 'repeat', date, frequency };
    const rows: (readonly [string, string])[] = [
      ['From', `${fromAccount.name} ${maskAccount(fromAccount.number)}`],
      ['To', recipientName],
      // In full: never shorten an account number on a confirmation.
      ['To account', recipientAccount],
      ['Bank', recipientBank],
    ];
    if (activeRail) rows.push(['Sent by', railNames[activeRail]]);
    if (kind === 'other') rows.push(['Purpose', purpose]);
    rows.push(['When', when.type === 'now' ? 'Now' : when.type === 'later' ? formatDate(date) : `${frequency}, first on ${formatDate(date)}`]);
    if (when.type === 'now') rows.push(['Arrives', arrivalText(activeRail, now)]);
    if (note.trim()) rows.push(['Note', note.trim()]);
    const money = formatMoney(cents!);
    review({
      request: {
        kind, fromAccountId: from, amount: cents!, recipientName, recipientBank, recipientAccount,
        toAccountId: kind === 'own' ? toId : undefined, rail: activeRail, purpose: purpose || undefined,
        note: note.trim() || undefined, when,
      },
      rows,
      fee,
      action: when.type === 'now' ? `Send ${money}` : `Schedule ${money}`,
      done: kind === 'own' ? 'Money moved' : 'Money sent',
      celebrate: true,
      savePayee: isNew && save ? { name: name.trim(), nickname: name.trim().split(' ')[0]!, bank: recipientBank, account: number, favourite: false } : undefined,
    });
  };

  return (
    <FormLayout
      available={fromAccount.available}
      limitLeft={Math.max(0, bank.limits[key] - bank.usedToday[key])}
      amount={cents ?? 0}
      fee={fee}
    >
      <form ref={form} className="stack" noValidate onSubmit={submit(onReview)}>
        <AccountSelect label="From account" value={from} onChange={setFrom} />
        {kind === 'own' ? (
          <AccountSelect label="To account" value={toId} onChange={setTo} exclude={from} />
        ) : (
          <>
            <fieldset>
              <legend>Pay to</legend>
              <div className="chips">
                <button type="button" className="chip" aria-pressed={!payeeId} onClick={() => pick('')}>New payee</button>
                {payees.map((p) => (
                  <button type="button" className="chip" key={p.id} aria-pressed={payeeId === p.id} onClick={() => pick(p.id)}>{p.nickname}</button>
                ))}
              </div>
            </fieldset>
            {isNew ? (
              <>
                {kind === 'other' && (
                  <SelectField label="Bank" value={bankName} onChange={(e) => setBankName(e.target.value)} onBlur={blur('bank')} error={show('bank')}>
                    <option value="">Choose a bank</option>
                    {bank.banks.filter((b) => b !== 'Commercial Bank').map((b) => <option key={b}>{b}</option>)}
                  </SelectField>
                )}
                <TextField label="Account number" inputMode="numeric" autoComplete="off" value={number} onChange={(e) => setNumber(e.target.value.replace(/[\s-]/g, ''))} onBlur={blur('number')} error={show('number')} />
                <TextField label="Account holder’s name" autoComplete="off" value={name} onChange={(e) => setName(e.target.value)} onBlur={blur('name')} error={show('name')} />
                <Toggle label="Save as a payee" hint="Saved after the payment succeeds." checked={save} onChange={setSave} />
              </>
            ) : (
              <p className="payee-line">
                <strong>{name}</strong>
                <span className="muted num">{bankName} · {number}</span>
              </p>
            )}
          </>
        )}

        <AmountField label="Amount" value={amount} onChange={setAmount} onBlur={blur('amount')} error={show('amount')} />

        {kind === 'other' && (
          <fieldset>
            <legend>How to send</legend>
            <div className="choices">
              {(['cefts', 'slips', 'rtgs'] as const).map((r) => (
                <label key={r} className={cx('choice', activeRail === r && 'is-on', !rails.includes(r) && 'is-off')}>
                  <input type="radio" name="rail" value={r} checked={activeRail === r} disabled={!rails.includes(r)} onChange={() => setRail(r)} />
                  <span className="grow">
                    <strong>{railNames[r]}</strong>
                    <span className="muted small">{arrivalText(r, now)}</span>
                  </span>
                  <span className="num">{formatMoney(bank.fees[r])}</span>
                </label>
              ))}
            </div>
            <p className="field-hint">{bank.fees.note} Above LKR 5,000,000.00 only RTGS applies.</p>
          </fieldset>
        )}

        {kind === 'other' && (
          <SelectField label="Purpose of payment" value={purpose} onChange={(e) => setPurpose(e.target.value)} onBlur={blur('purpose')} error={show('purpose')}>
            <option value="">Choose a purpose</option>
            {bank.purposes.map((p) => <option key={p}>{p}</option>)}
          </SelectField>
        )}

        <fieldset>
          <legend>When</legend>
          <Segmented label="When" value={whenType} onChange={setWhenType} options={[['now', 'Now'], ['later', 'Later'], ['repeat', 'Repeat']]} />
        </fieldset>
        {whenType !== 'now' && (
          <div className="pair">
            <TextField label={whenType === 'later' ? 'Date' : 'First payment'} type="date" min={tomorrow} value={date} onChange={(e) => setDate(e.target.value)} onBlur={blur('date')} error={show('date')} />
            {whenType === 'repeat' && (
              <SelectField label="How often" value={frequency} onChange={(e) => setFrequency(e.target.value as Frequency)}>
                <option>Weekly</option><option>Monthly</option><option>Quarterly</option>
              </SelectField>
            )}
          </div>
        )}
        <TextField label="Note (optional)" maxLength={60} value={note} onChange={(e) => setNote(e.target.value)} />
        <Button variant="primary" type="submit">Review payment</Button>
      </form>
    </FormLayout>
  );
}
