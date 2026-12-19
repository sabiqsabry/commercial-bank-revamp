import { motion } from 'motion/react';
import { useState } from 'react';
import { Link, useParams } from 'react-router';
import { ArrowLeft, ChevronRight, Plus } from 'lucide-react';
import { useBank, useRepo } from '../../data/context';
import { formatDate, formatMoney, isoDay, maskAccount, parseMoney } from '../../domain/format';
import type { FixedDeposit } from '../../domain/models';
import { addMonths, checkAmount, fdInterest, fdTerms, loanSchedule } from '../../domain/rules';
import { Ring, Roll, useEntrance } from '../../design/anim';
import { AmountField } from '../../design/fields';
import { Button, cx, Empty, Facts, PageHead, Panel, SelectField } from '../../design/ui';
import { AccountSelect, FormLayout, useFormErrors, useLkrAccounts } from '../pay/form';
import { PaymentFlow, type Draft } from '../pay/PaymentFlow';

const months = (from: string, to: string) => {
  const a = new Date(from);
  const b = new Date(to);
  return (b.getUTCFullYear() - a.getUTCFullYear()) * 12 + b.getUTCMonth() - a.getUTCMonth();
};

function termProgress(fd: FixedDeposit, now: Date) {
  const start = Date.parse(fd.opened);
  return (now.getTime() - start) / (Date.parse(fd.matures) - start);
}

export function Deposits() {
  const { fixedDeposits, loans } = useBank();
  const repo = useRepo();
  const rise = useEntrance('deposits');
  const now = repo.now();
  return (
    <>
      <PageHead title="Deposits & Loans">
        <Link className="btn btn-primary" to="/deposits/new"><Plus size={18} aria-hidden="true" />Open a fixed deposit</Link>
      </PageHead>
      <div className="cols cols-even">
        <motion.div {...rise(0)}>
          <Panel title="Fixed deposits">
            <ul className="stack dividers">
              {fixedDeposits.map((fd) => (
                <li key={fd.id} className="ring-row">
                  <Ring value={termProgress(fd, now)} label={`${fd.label}, term elapsed`} size={88} />
                  <div className="grow">
                    <h3>{fd.label}</h3>
                    <Facts rows={[
                      ['Deposit', formatMoney(fd.principal)],
                      ['Rate', `${fd.rate}% a year`],
                      ['Matures', formatDate(fd.matures)],
                      ['Interest at maturity', formatMoney(fdInterest(fd.principal, fd.rate, months(fd.opened, fd.matures)))],
                      ['Interest paid', fd.interest],
                    ]} />
                  </div>
                </li>
              ))}
            </ul>
            <p className="muted small">Interest is an estimate before tax.</p>
          </Panel>
        </motion.div>
        <motion.div {...rise(1)}>
          <Panel title="Loans">
            {loans.map((l) => (
              <div key={l.id} className="ring-row">
                <Ring value={l.paid / l.term} label={`${l.label}, instalments paid`} size={88}>
                  <span className="num">{l.paid}/{l.term}</span>
                </Ring>
                <div className="grow">
                  <h3>{l.label}</h3>
                  <Facts rows={[['Outstanding', formatMoney(l.outstanding)], ['Instalment', formatMoney(l.instalment)], ['Next due', formatDate(l.nextDue)]]} />
                  <Link className="tap" to={`/loans/${l.id}`}>Details and schedule<ChevronRight size={16} aria-hidden="true" /></Link>
                </div>
              </div>
            ))}
            {!loans.length && <Empty title="No loans" />}
          </Panel>
        </motion.div>
      </div>
    </>
  );
}

export function OpenDeposit() {
  return (
    <PaymentFlow title="Open a fixed deposit" sub="See what you get at maturity before you commit. Rates are illustrative.">
      {(review) => <FdForm review={review} />}
    </PaymentFlow>
  );
}

function FdForm({ review }: { review: (d: Draft) => void }) {
  const repo = useRepo();
  const accounts = useLkrAccounts();
  const [from, setFrom] = useState(accounts[0]!.id);
  const [term, setTerm] = useState<number>(12);
  const [amount, setAmount] = useState('');
  const [interest, setInterest] = useState('At maturity');
  const [maturity, setMaturity] = useState('Renew deposit and interest');
  const account = accounts.find((a) => a.id === from)!;
  const t = fdTerms.find((x) => x.months === term)!;
  const cents = parseMoney(amount);
  const matures = addMonths(isoDay(repo.now()), term);
  const earned = fdInterest(cents ?? 0, t.rate, term);
  const { form, show, blur, submit } = useFormErrors({ amount: checkAmount({ amount: cents, available: account.available, fee: 0, min: t.min }) });

  const onReview = () =>
    review({
      request: { kind: 'fd', fromAccountId: from, amount: cents!, recipientName: `${term} month fixed deposit`, when: { type: 'now' }, fd: { months: term, interest, maturity } },
      rows: [
        ['From', `${account.name} ${maskAccount(account.number)}`],
        ['Term', `${term} ${term === 1 ? 'month' : 'months'}`],
        ['Rate', `${t.rate}% a year`],
        ['Matures', formatDate(matures)],
        ['Estimated interest', formatMoney(earned)],
        ['Interest paid', interest],
        ['At maturity', maturity],
      ],
      fee: 0,
      action: `Deposit ${formatMoney(cents!)}`,
      done: 'Deposit opened',
      celebrate: true,
    });

  return (
    <FormLayout
      available={account.available}
      amount={cents ?? 0}
      fee={0}
      extra={
        // A15: only the digits that change roll
        <div className="preview" aria-live="polite">
          <p className="muted small">At maturity, {formatDate(matures)}</p>
          <p className="big"><Roll text={formatMoney((cents ?? 0) + earned)} duration={0.18} /></p>
          <p className="muted small">Includes <Roll text={formatMoney(earned)} duration={0.18} /> interest, before tax.</p>
        </div>
      }
    >
      <form ref={form} className="stack" noValidate onSubmit={submit(onReview)}>
        <fieldset>
          <legend>Term</legend>
          <div className="choices choices-grid">
            {fdTerms.map((x) => (
              <label key={x.months} className={cx('choice', term === x.months && 'is-on')}>
                <input type="radio" name="term" checked={term === x.months} onChange={() => setTerm(x.months)} />
                <span className="grow">
                  <strong>{x.months} {x.months === 1 ? 'month' : 'months'}</strong>
                  <span className="muted small num">{x.rate}% a year</span>
                </span>
              </label>
            ))}
          </div>
        </fieldset>
        <AmountField label="Amount to deposit" value={amount} onChange={setAmount} onBlur={blur('amount')} error={show('amount')} hint={`Minimum for this term: ${formatMoney(t.min)}.`} />
        <AccountSelect label="From account" value={from} onChange={setFrom} />
        <SelectField label="Interest paid" value={interest} onChange={(e) => setInterest(e.target.value)}>
          <option>At maturity</option><option>Monthly to savings</option>
        </SelectField>
        <SelectField label="When it matures" value={maturity} onChange={(e) => setMaturity(e.target.value)}>
          <option>Renew deposit and interest</option><option>Renew deposit, pay out interest</option><option>Pay everything to my account</option>
        </SelectField>
        <Button variant="primary" type="submit">Review deposit</Button>
      </form>
    </FormLayout>
  );
}

export function LoanDetail() {
  const { id } = useParams();
  const { loans } = useBank();
  const [all, setAll] = useState(false);
  const loan = loans.find((l) => l.id === id);
  if (!loan) return <><PageHead title="Loan not found" /><Empty title="This loan is not on your profile"><Link to="/deposits">Back</Link></Empty></>;
  const schedule = loanSchedule(loan);
  return (
    <>
      <Link className="back" to="/deposits"><ArrowLeft size={18} aria-hidden="true" /> Deposits & Loans</Link>
      <PageHead title={loan.label} />
      <div className="cols">
        <Panel title="Estimated schedule" flush>
          <div className="table-scroll" tabIndex={0} role="region" aria-label="Repayment schedule">
            <table className="plain schedule">
              <thead>
                <tr><th scope="col">No.</th><th scope="col">Due</th><th scope="col" className="right">Payment</th><th scope="col" className="right hide-phone">Interest</th><th scope="col" className="right hide-phone">Principal</th><th scope="col" className="right">Balance</th></tr>
              </thead>
              <tbody>
                {(all ? schedule : schedule.slice(0, 12)).map((r) => (
                  <tr key={r.n}>
                    <th scope="row" className="num">{r.n}</th>
                    <td>{formatDate(r.due)}</td>
                    <td className="right num">{formatMoney(r.payment)}</td>
                    <td className="right num hide-phone">{formatMoney(r.interest)}</td>
                    <td className="right num hide-phone">{formatMoney(r.principal)}</td>
                    <td className="right num">{formatMoney(r.balance)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="pad">
            <Button onClick={() => setAll(!all)} aria-expanded={all}>{all ? 'Show first 12' : `Show all ${schedule.length} payments`}</Button>
            <p className="muted small">Estimated from the current balance, rate and instalment. The final payment is smaller.</p>
          </div>
        </Panel>
        <Panel title="Summary">
          <div className="center">
            <Ring value={loan.paid / loan.term} label="Instalments paid" size={140}>
              <span className="num">{loan.paid} of {loan.term}</span>
              <span className="muted small">paid</span>
            </Ring>
          </div>
          <Facts rows={[['Borrowed', formatMoney(loan.principal)], ['Outstanding', formatMoney(loan.outstanding)], ['Rate', `${loan.rate}% a year`], ['Instalment', formatMoney(loan.instalment)], ['Next due', formatDate(loan.nextDue)]]} />
        </Panel>
      </div>
    </>
  );
}
