import { motion } from 'motion/react';
import { useState, type FormEvent } from 'react';
import { Link } from 'react-router';
import { ArrowLeft, ArrowLeftRight, Building2, CalendarClock, ChevronRight, CreditCard, Plus, QrCode, Receipt, Search, Star, Trash2, UserRound, Users } from 'lucide-react';
import { useBank, useRepo } from '../../data/context';
import { formatDate, formatMoney } from '../../domain/format';
import type { Payee, Scheduled } from '../../domain/models';
import { useEntrance } from '../../design/anim';
import { Sheet, useAction, useToast } from '../../design/overlays';
import { Button, Empty, IconButton, Notice, PageHead, Panel, SelectField, TextField } from '../../design/ui';

const types = [
  { to: '/pay/own', icon: ArrowLeftRight, title: 'Between my accounts', sub: 'At once, no fee' },
  { to: '/pay/combank', icon: Users, title: 'To a ComBank account', sub: 'At once, no fee' },
  { to: '/pay/other', icon: Building2, title: 'To another bank', sub: 'CEFTS, SLIPS or RTGS' },
  { to: '/pay/bill', icon: Receipt, title: 'Pay a bill', sub: 'Saved billers and new ones' },
  { to: '/pay/qr', icon: QrCode, title: 'Scan QR', sub: 'Proposed integration, simulated' },
  { to: '/pay/card', icon: CreditCard, title: 'Pay my credit card', sub: 'Minimum, full or any amount' },
];

const payeeLink = (p: Payee) => `/pay/${p.bank === 'Commercial Bank' ? 'combank' : 'other'}?payee=${p.id}`;

export function PayHub() {
  const bank = useBank();
  const rise = useEntrance('pay');
  return (
    <>
      <PageHead title="Pay & Transfer" sub="Choose what you want to do." />
      <div className="cols">
        <motion.div {...rise(0)}>
          <Panel title="New payment" flush>
            <ul className="list">
              {types.map(({ to, icon: Icon, title, sub }) => (
                <li key={to}>
                  <Link className="list-row tall" to={to}>
                    <span className="cat-icon" aria-hidden="true"><Icon size={18} /></span>
                    <span className="grow"><strong>{title}</strong><span className="muted small">{sub}</span></span>
                    <ChevronRight size={18} aria-hidden="true" />
                  </Link>
                </li>
              ))}
            </ul>
          </Panel>
        </motion.div>
        <div className="stack">
          <motion.div {...rise(1)}>
            <Panel title="Favourite payees" action={<Link to="/pay/payees">All payees</Link>} flush>
              <ul className="list">
                {bank.payees.filter((p) => p.favourite).map((p) => (
                  <li key={p.id}>
                    <Link className="list-row" to={payeeLink(p)}>
                      <UserRound size={18} aria-hidden="true" />
                      <span className="grow"><strong>{p.nickname}</strong><span className="muted small">{p.bank}</span></span>
                      <span className="small">Send</span>
                    </Link>
                  </li>
                ))}
              </ul>
            </Panel>
          </motion.div>
          <motion.div {...rise(2)}>
            <Panel title="Scheduled" action={<Link to="/pay/scheduled">Manage</Link>} flush>
              <ul className="list">
                {bank.scheduled.slice(0, 3).map((s) => (
                  <li key={s.id} className="list-row">
                    <CalendarClock size={18} aria-hidden="true" />
                    <span className="grow"><strong>{s.title}</strong><span className="muted small">{s.frequency} · next {formatDate(s.next)}</span></span>
                    <span className="num">{formatMoney(s.amount)}</span>
                  </li>
                ))}
              </ul>
              {!bank.scheduled.length && <Empty title="Nothing scheduled" />}
            </Panel>
          </motion.div>
        </div>
      </div>
    </>
  );
}

function AddPayee({ open, onClose }: { open: boolean; onClose: () => void }) {
  return (
    <Sheet open={open} onClose={onClose} title="Add a payee">
      <AddPayeeForm onClose={onClose} />
    </Sheet>
  );
}

function AddPayeeForm({ onClose }: { onClose: () => void }) {
  const { banks } = useBank();
  const repo = useRepo();
  const toast = useToast();
  const [name, setName] = useState('');
  const [nickname, setNickname] = useState('');
  const [bankName, setBankName] = useState('');
  const [account, setAccount] = useState('');
  const [tried, setTried] = useState(false);
  const { busy, error, run } = useAction();
  const errors = {
    name: name.trim() ? null : 'Enter the account holder’s name.',
    bank: bankName ? null : 'Choose a bank.',
    account: /^\d{6,18}$/.test(account) ? null : 'Enter 6 to 18 digits.',
  };
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (Object.values(errors).some(Boolean)) return setTried(true);
    void run(async () => {
      await repo.addPayee({ name: name.trim(), nickname: nickname.trim() || name.trim().split(' ')[0]!, bank: bankName, account, favourite: false });
      toast('Payee saved');
      onClose();
    });
  };
  return (
    <form className="stack" noValidate onSubmit={submit}>
      <SelectField label="Bank" value={bankName} onChange={(e) => setBankName(e.target.value)} error={tried ? errors.bank : null}>
        <option value="">Choose a bank</option>
        {banks.map((b) => <option key={b}>{b}</option>)}
      </SelectField>
      <TextField label="Account number" inputMode="numeric" value={account} onChange={(e) => setAccount(e.target.value.replace(/[\s-]/g, ''))} error={tried ? errors.account : null} />
      <TextField label="Account holder’s name" value={name} onChange={(e) => setName(e.target.value)} error={tried ? errors.name : null} />
      <TextField label="Nickname (optional)" value={nickname} onChange={(e) => setNickname(e.target.value)} />
      {error && <Notice tone="error">{error}</Notice>}
      <Button variant="primary" type="submit" busy={busy}>Save payee</Button>
    </form>
  );
}

export function Payees() {
  const { payees } = useBank();
  const repo = useRepo();
  const toast = useToast();
  const [q, setQ] = useState('');
  const [adding, setAdding] = useState(false);
  const [removing, setRemoving] = useState<Payee | null>(null);
  const { busy, run } = useAction();
  const rows = payees.filter((p) => `${p.name} ${p.nickname} ${p.bank} ${p.account}`.toLowerCase().includes(q.toLowerCase()));
  return (
    <>
      <Link className="back" to="/pay"><ArrowLeft size={18} aria-hidden="true" /> Pay & Transfer</Link>
      <PageHead title="Saved payees">
        <Button variant="primary" icon={Plus} onClick={() => setAdding(true)}>Add payee</Button>
      </PageHead>
      <Panel flush>
        <div className="filters">
          <div className="search">
            <Search size={18} aria-hidden="true" />
            <input type="search" aria-label="Search payees" placeholder="Name, bank or account number" value={q} onChange={(e) => setQ(e.target.value)} />
          </div>
        </div>
        <table className="records">
          <caption className="sr-only">Saved payees</caption>
          <thead>
            <tr><th scope="col">Name</th><th scope="col">Bank</th><th scope="col">Account number</th><th scope="col"><span className="sr-only">Actions</span></th></tr>
          </thead>
          <tbody>
            {rows.map((p) => (
              <tr key={p.id}>
                <td data-label="Name">
                  <strong>{p.name}</strong>
                  <span className="muted small">
                    {p.favourite && <Star size={13} aria-label="Favourite" />} {p.nickname}
                  </span>
                </td>
                <td data-label="Bank">{p.bank}</td>
                <td data-label="Account" className="num">{p.account}</td>
                <td className="row-actions">
                  <Link className="btn btn-secondary btn-small" to={payeeLink(p)}>Send<span className="sr-only"> to {p.name}</span></Link>
                  <IconButton icon={Trash2} label={`Remove ${p.name}`} onClick={() => setRemoving(p)} />
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!rows.length && <Empty title="No payees match" />}
      </Panel>
      <AddPayee open={adding} onClose={() => setAdding(false)} />
      <Sheet open={removing !== null} onClose={() => setRemoving(null)} title="Remove this payee?" kind="dialog">
        {removing && (
          <>
            <p>{removing.name}, {removing.bank}, {removing.account}. Past transfers stay in your history.</p>
            <div className="actions">
              <Button variant="danger" busy={busy} onClick={() => void run(async () => { await repo.removePayee(removing.id); setRemoving(null); toast('Payee removed'); })}>Remove payee</Button>
              <Button onClick={() => setRemoving(null)}>Keep</Button>
            </div>
          </>
        )}
      </Sheet>
    </>
  );
}

export function ScheduledPayments() {
  const { scheduled, accounts } = useBank();
  const repo = useRepo();
  const toast = useToast();
  const [cancel, setCancel] = useState<Scheduled | null>(null);
  const { busy, run } = useAction();
  return (
    <>
      <Link className="back" to="/pay"><ArrowLeft size={18} aria-hidden="true" /> Pay & Transfer</Link>
      <PageHead title="Scheduled and recurring">
        <Link className="btn btn-primary" to="/pay/other">Schedule a payment</Link>
      </PageHead>
      <Panel flush>
        <table className="records">
          <caption className="sr-only">Scheduled payments</caption>
          <thead>
            <tr><th scope="col">Payment</th><th scope="col">How often</th><th scope="col">Next</th><th scope="col">From</th><th scope="col" className="right">Amount</th><th scope="col"><span className="sr-only">Actions</span></th></tr>
          </thead>
          <tbody>
            {scheduled.map((s) => (
              <tr key={s.id}>
                <td data-label="Payment"><strong>{s.title}</strong></td>
                <td data-label="How often">{s.frequency}</td>
                <td data-label="Next">{formatDate(s.next)}</td>
                <td data-label="From">{accounts.find((a) => a.id === s.accountId)?.name}</td>
                <td data-label="Amount" className="right num">{formatMoney(s.amount)}</td>
                <td className="row-actions">
                  <Button small onClick={() => setCancel(s)}>Cancel<span className="sr-only"> {s.title}</span></Button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!scheduled.length && <Empty title="Nothing scheduled"><p className="muted">Choose “Later” or “Repeat” when you send money.</p></Empty>}
      </Panel>
      <Sheet open={cancel !== null} onClose={() => setCancel(null)} title="Cancel this payment?" kind="dialog">
        {cancel && (
          <>
            <p>{cancel.title}, {formatMoney(cancel.amount)}, next on {formatDate(cancel.next)}. It will not be sent.</p>
            <div className="actions">
              <Button variant="danger" busy={busy} onClick={() => void run(async () => { await repo.cancelScheduled(cancel.id); setCancel(null); toast('Scheduled payment cancelled'); })}>Cancel payment</Button>
              <Button onClick={() => setCancel(null)}>Keep it</Button>
            </div>
          </>
        )}
      </Sheet>
    </>
  );
}
