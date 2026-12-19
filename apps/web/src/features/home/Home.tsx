import { motion } from 'motion/react';
import { useState } from 'react';
import { Link, useNavigate } from 'react-router';
import { ArrowLeftRight, Eye, EyeOff, QrCode, Receipt, Send, Snowflake } from 'lucide-react';
import { useBank, useRepo } from '../../data/context';
import { formatDateTime, formatMoney, formatShortDate, isoDay, maskAccount } from '../../domain/format';
import type { Transaction } from '../../domain/models';
import { useEntrance } from '../../design/anim';
import { Sheet } from '../../design/overlays';
import { Balance, Facts, PageHead, Panel, Skeleton, TxnTable } from '../../design/ui';
import { useCalm, usePrefs } from '../../app/prefs';
import { useExpand } from '../shared/expand';
import { useFirstLoad } from '../shared/hooks';
import { TransactionDrawer } from '../shared/TransactionDrawer';

const quick = [
  { to: '/pay/other', label: 'Send money', icon: Send },
  { to: '/pay/bill', label: 'Pay a bill', icon: Receipt },
  { to: '/pay/own', label: 'Own transfer', icon: ArrowLeftRight },
  { to: '/pay/qr', label: 'Scan QR', icon: QrCode },
  { to: '/cards', label: 'Freeze card', icon: Snowflake },
];

export function Home() {
  const bank = useBank();
  const repo = useRepo();
  const navigate = useNavigate();
  const ready = useFirstLoad('home');
  const rise = useEntrance('home');
  const expand = useExpand();
  const calm = useCalm();
  const { prefs, update } = usePrefs();
  const [txn, setTxn] = useState<Transaction | null>(null);
  const [holds, setHolds] = useState(false);
  const now = repo.now();
  const lkr = bank.accounts.filter((a) => a.currency === 'LKR');
  const total = lkr.reduce((s, a) => s + a.available, 0);
  const held = lkr.reduce((s, a) => s + a.holds, 0);
  const hour = Number(new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Colombo', hour: '2-digit', hour12: false }).format(now));
  const greeting = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';

  const upcoming = [
    ...bank.savedBillers.filter((b) => b.due > 0).map((b) => ({ id: b.reference, title: b.nickname, sub: 'Bill due', date: b.dueDate, amount: b.due, to: `/pay/bill?biller=${b.billerId}`, action: 'Pay' })),
    ...bank.scheduled.map((s) => ({ id: s.id, title: s.title, sub: `Scheduled · ${s.frequency}`, date: s.next, amount: s.amount, to: '/pay/scheduled', action: 'View' })),
    ...bank.cards.filter((c) => c.kind === 'credit' && (c.minimumDue ?? 0) > 0).map((c) => ({ id: c.id, title: c.label, sub: 'Minimum card payment', date: c.dueDate!, amount: c.minimumDue!, to: '/pay/card', action: 'Pay' })),
    ...bank.loans.map((l) => ({ id: l.id, title: l.label, sub: 'Loan instalment', date: l.nextDue, amount: l.instalment, to: `/loans/${l.id}`, action: 'View' })),
  ].sort((a, b) => a.date.localeCompare(b.date)).slice(0, 5);

  return (
    <>
      <PageHead title={`${greeting}, ${bank.user.firstName}`} sub={`Last sign-in ${formatDateTime(bank.user.lastLogin)}`} />
      {!ready ? (
        <Panel><Skeleton lines={8} /></Panel>
      ) : (
        <div className="cols">
          <div className="stack">
            <motion.section className="hero" aria-labelledby="hero-label" {...rise(0)}>
              <p id="hero-label">Total available in rupee accounts</p>
              <p className="hero-amount">
                <Balance cents={total} />
                <button type="button" className="hero-btn" onClick={() => update({ hideBalances: !prefs.hideBalances })} aria-pressed={prefs.hideBalances} aria-label={prefs.hideBalances ? 'Show balances' : 'Hide balances'}>
                  {prefs.hideBalances ? <EyeOff size={20} aria-hidden="true" /> : <Eye size={20} aria-hidden="true" />}
                </button>
              </p>
              <p className="hero-sub">
                {lkr.length} accounts · as of {formatDateTime(now)}
                {held > 0 && (
                  <>
                    {' · '}
                    <button type="button" className="hero-link" onClick={() => setHolds(true)}>
                      {prefs.hideBalances ? 'Amount on hold' : `${formatMoney(held)} on hold`}
                    </button>
                  </>
                )}
              </p>
            </motion.section>

            <motion.nav className="quick" aria-label="Quick actions" {...rise(1)}>
              {quick.map(({ to, label, icon: Icon }) => (
                <motion.button key={label} type="button" whileTap={calm ? undefined : { scale: 1.06 }} onClick={() => navigate(to)}>
                  <span className="quick-icon"><Icon size={20} aria-hidden="true" /></span>
                  {label}
                </motion.button>
              ))}
            </motion.nav>

            <motion.div {...rise(2)}>
              <Panel title="Accounts" action={<Link to="/accounts">View all</Link>} flush>
                <ul className="list">
                  {bank.accounts.map((a) => (
                    <li key={a.id}>
                      <Link className="list-row" data-account={a.id} to={`/accounts/${a.id}`} onClick={(e) => expand(e, `/accounts/${a.id}`)}>
                        <span className="grow">
                          <strong>{a.name}</strong>
                          <span className="muted small num">{maskAccount(a.number)}</span>
                        </span>
                        <Balance cents={a.available} currency={a.currency} className="row-amount" />
                      </Link>
                    </li>
                  ))}
                </ul>
              </Panel>
            </motion.div>

            <motion.div {...rise(3)}>
              <Panel title="Recent activity" action={<Link to="/accounts/all">View all</Link>} flush>
                <TxnTable rows={bank.transactions.slice(0, 6)} caption="Six most recent transactions" onOpen={setTxn} currency={(t) => bank.accounts.find((a) => a.id === t.accountId)?.currency ?? 'LKR'} />
              </Panel>
            </motion.div>
          </div>

          <div className="stack">
            <motion.div {...rise(2)}>
              <Panel title="Coming up" flush>
                <ul className="list">
                  {upcoming.map((u) => (
                    <li key={u.id} className="list-row">
                      <span className="grow">
                        <strong>{u.title}</strong>
                        <span className="muted small">{u.sub} · {u.date < isoDay(now) ? 'overdue ' : ''}{formatShortDate(u.date)}</span>
                      </span>
                      <span className="right">
                        <span className="num">{formatMoney(u.amount)}</span>
                        <Link className="small" to={u.to} aria-label={`${u.action} ${u.title}`}>{u.action}</Link>
                      </span>
                    </li>
                  ))}
                </ul>
              </Panel>
            </motion.div>
            <motion.div {...rise(3)}>
              <Panel title="Exchange rates">
                <table className="plain">
                  <caption className="sr-only">Indicative rates in rupees, demo data</caption>
                  <thead>
                    <tr><th scope="col">Currency</th><th scope="col" className="right">We buy</th><th scope="col" className="right">We sell</th></tr>
                  </thead>
                  <tbody>
                    {bank.rates.map((r) => (
                      <tr key={r.code}>
                        <th scope="row">{r.code}</th>
                        <td className="right num">{r.buy.toFixed(2)}</td>
                        <td className="right num">{r.sell.toFixed(2)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
                <p className="muted small">Indicative demo rates in LKR.</p>
              </Panel>
            </motion.div>
          </div>
        </div>
      )}
      <TransactionDrawer txn={txn} onClose={() => setTxn(null)} />
      <Sheet open={holds} onClose={() => setHolds(false)} title="Money on hold">
        <p>Card purchases that are approved but not yet settled. This money is not available to spend.</p>
        <Facts rows={lkr.filter((a) => a.holds > 0).map((a) => [a.name, formatMoney(a.holds)] as const)} />
      </Sheet>
    </>
  );
}
