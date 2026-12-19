import { motion } from 'motion/react';
import { useMemo, useState, type FormEvent, type MouseEvent } from 'react';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router';
import { ArrowLeft, ArrowLeftRight, Copy, Eye, EyeOff, FileDown, Search, SlidersHorizontal } from 'lucide-react';
import { useCalm } from '../../app/prefs';
import { useBank, useRepo } from '../../data/context';
import { balanceSeries, categoryNames } from '../../domain/analytics';
import { formatDate, formatMoney, formatShortDate, isoDay, maskAccount, parseMoney } from '../../domain/format';
import type { Account, Transaction } from '../../domain/models';
import { LineChart, Sparkline, useEntrance } from '../../design/anim';
import { Sheet, useAction, useToast } from '../../design/overlays';
import { Balance, Button, Empty, Notice, PageHead, Panel, Segmented, SelectField, TextField, TxnTable } from '../../design/ui';
import { downloadText } from '../shared/files';
import { TransactionDrawer } from '../shared/TransactionDrawer';

/** B-D2: the chosen row grows into the account header where the browser can do it, 450 ms. */
function useExpand() {
  const navigate = useNavigate();
  const calm = useCalm();
  return (e: MouseEvent<HTMLElement>, to: string) => {
    if (calm || !document.startViewTransition || e.metaKey || e.ctrlKey || e.shiftKey) return;
    e.preventDefault();
    const el = e.currentTarget.closest<HTMLElement>('[data-expand]')!;
    el.style.viewTransitionName = 'account-hero';
    const t = document.startViewTransition(
      () => new Promise<void>((done) => {
        void navigate(to);
        setTimeout(done, 40);
      }),
    );
    void t.finished.finally(() => (el.style.viewTransitionName = ''));
  };
}

export function Accounts() {
  const { accounts, transactions } = useBank();
  const repo = useRepo();
  const expand = useExpand();
  const rise = useEntrance('accounts');
  return (
    <>
      <PageHead title="Accounts" sub="Balances and 30-day trend.">
        <Link className="btn btn-secondary" to="/accounts/all">All transactions</Link>
      </PageHead>
      <ul className="stack account-list">
        {accounts.map((a, i) => (
          <motion.li key={a.id} {...rise(i)}>
            <Link className="account-row panel" data-expand to={`/accounts/${a.id}`} onClick={(e) => expand(e, `/accounts/${a.id}`)}>
              <span className="account-name">
                <strong>{a.name}</strong>
                <span className="muted small num">{maskAccount(a.number)} · {a.branch}</span>
              </span>
              <Sparkline values={balanceSeries(a, transactions, repo.now()).map((p) => p.balance)} label={`30-day balance trend for ${a.name}`} />
              <span className="account-figures">
                <span><span className="muted small">Available</span><Balance cents={a.available} currency={a.currency} className="row-amount" /></span>
                <span><span className="muted small">Current</span><Balance cents={a.current} currency={a.currency} /></span>
              </span>
            </Link>
          </motion.li>
        ))}
      </ul>
    </>
  );
}

function AccountNumber({ account }: { account: Account }) {
  const [shown, setShown] = useState(false);
  const toast = useToast();
  return (
    <span className="account-number">
      <span className="num">{shown ? account.number : maskAccount(account.number)}</span>
      <button type="button" className="hero-btn" onClick={() => setShown(!shown)} aria-label={shown ? 'Hide account number' : 'Show full account number'} aria-pressed={shown}>
        {shown ? <EyeOff size={18} aria-hidden="true" /> : <Eye size={18} aria-hidden="true" />}
      </button>
      <button
        type="button"
        className="hero-btn"
        aria-label="Copy account number"
        onClick={() => void navigator.clipboard.writeText(account.number).then(() => toast('Account number copied'), () => toast('Copying is not allowed by this browser'))}
      >
        <Copy size={18} aria-hidden="true" />
      </button>
    </span>
  );
}

function StatementDialog({ account, open, onClose }: { account: Account; open: boolean; onClose: () => void }) {
  const repo = useRepo();
  const toast = useToast();
  const today = isoDay(repo.now());
  const [period, setPeriod] = useState<'month' | 'quarter' | 'custom'>('month');
  const [format, setFormat] = useState('csv');
  const [from, setFrom] = useState(`${today.slice(0, 8)}01`);
  const [to, setTo] = useState(today);
  const { busy, error, run } = useAction();

  const submit = (e: FormEvent) => {
    e.preventDefault();
    const start = period === 'custom' ? from : period === 'month' ? `${today.slice(0, 8)}01` : isoDay(new Date(repo.now().getTime() - 90 * 86_400_000));
    const end = period === 'custom' ? to : today;
    void run(async () => {
      const csv = await repo.requestStatement(account.id, start, end);
      if (format === 'csv') {
        downloadText(`statement-${account.id}-${start}-to-${end}.csv`, csv, 'text/csv');
        toast('Statement downloaded');
      } else toast('PDF statement requested. It would be emailed to you (simulated).');
      onClose();
    });
  };

  return (
    <Sheet open={open} onClose={onClose} title="Request a statement">
      <form onSubmit={submit} className="stack">
        <p className="muted">{account.name} {maskAccount(account.number)}</p>
        <Segmented label="Period" value={period} onChange={setPeriod} options={[['month', 'This month'], ['quarter', 'Last 90 days'], ['custom', 'Choose dates']]} />
        {period === 'custom' && (
          <div className="pair">
            <TextField label="From" type="date" value={from} max={today} onChange={(e) => setFrom(e.target.value)} required />
            <TextField label="To" type="date" value={to} max={today} onChange={(e) => setTo(e.target.value)} required />
          </div>
        )}
        <SelectField label="Format" value={format} onChange={(e) => setFormat(e.target.value)}>
          <option value="csv">CSV, download now</option>
          <option value="pdf">PDF, sent by email</option>
        </SelectField>
        {error && <Notice tone="error">{error}</Notice>}
        <Button variant="primary" type="submit" busy={busy}>Get statement</Button>
      </form>
    </Sheet>
  );
}

const PAGE = 20;

export function AccountDetail() {
  const { id = 'all' } = useParams();
  const [params] = useSearchParams();
  const { accounts, transactions } = useBank();
  const repo = useRepo();
  const account = accounts.find((a) => a.id === id);
  const [txn, setTxn] = useState<Transaction | null>(null);
  const [statement, setStatement] = useState(false);
  const [showTable, setShowTable] = useState(false);
  const urlQuery = params.get('q') ?? '';
  const [query, setQuery] = useState(urlQuery);
  const [seenQuery, setSeenQuery] = useState(urlQuery);
  if (urlQuery !== seenQuery) {
    // a new search from the top bar while already on this page
    setSeenQuery(urlQuery);
    setQuery(urlQuery);
  }
  const [direction, setDirection] = useState<'all' | 'in' | 'out'>('all');
  const [category, setCategory] = useState('');
  const [from, setFrom] = useState('');
  const [to, setTo] = useState('');
  const [min, setMin] = useState('');
  const [max, setMax] = useState('');
  const [more, setMore] = useState(false);
  const [limit, setLimit] = useState(PAGE);

  const own = useMemo(() => (account ? transactions.filter((t) => t.accountId === account.id) : transactions), [account, transactions]);
  const filtered = useMemo(() => {
    const q = query.trim().toLowerCase();
    const lo = parseMoney(min);
    const hi = parseMoney(max);
    return own.filter(
      (t) =>
        (!q || `${t.title} ${t.counterparty} ${t.reference} ${t.method} ${t.note ?? ''}`.toLowerCase().includes(q)) &&
        (direction === 'all' || (direction === 'in') === t.amount > 0) &&
        (!category || t.category === category) &&
        (!from || isoDay(t.date) >= from) &&
        (!to || isoDay(t.date) <= to) &&
        (lo === null || Math.abs(t.amount) >= lo) &&
        (hi === null || Math.abs(t.amount) <= hi),
    );
  }, [own, query, direction, category, from, to, min, max]);

  if (!account && id !== 'all') {
    return (
      <>
        <PageHead title="Account not found" />
        <Empty title="This account is not on your profile"><Link to="/accounts">Back to accounts</Link></Empty>
      </>
    );
  }

  const dirty = Boolean(query || category || from || to || min || max || direction !== 'all');
  const clear = () => {
    setQuery(''); setDirection('all'); setCategory(''); setFrom(''); setTo(''); setMin(''); setMax('');
  };
  const series = account ? balanceSeries(account, transactions, repo.now()) : [];
  const currencyOf = (t: Transaction) => accounts.find((a) => a.id === t.accountId)?.currency ?? 'LKR';

  return (
    <>
      <Link className="back" to="/accounts"><ArrowLeft size={18} aria-hidden="true" /> Accounts</Link>
      <PageHead title={account?.name ?? 'All transactions'}>
        {account && (
          <>
            {account.currency === 'LKR' && (
              <Link className="btn btn-primary" to={`/pay/own?from=${account.id}`}><ArrowLeftRight size={18} aria-hidden="true" />Transfer</Link>
            )}
            <Button icon={FileDown} onClick={() => setStatement(true)}>Statement</Button>
          </>
        )}
      </PageHead>

      {account && (
        <div className="cols cols-even">
          <section className="hero" aria-label="Balances" style={{ viewTransitionName: 'account-hero' }}>
            <AccountNumber account={account} />
            <p>Available balance</p>
            <p className="hero-amount"><Balance cents={account.available} currency={account.currency} /></p>
            <dl className="hero-facts">
              <div><dt>Current</dt><dd><Balance cents={account.current} currency={account.currency} /></dd></div>
              <div><dt>On hold</dt><dd><Balance cents={account.holds} currency={account.currency} /></dd></div>
            </dl>
            <p className="hero-sub">Current includes money on hold. Available is what you can spend now.</p>
          </section>
          <Panel title="Balance, last 30 days" action={<button type="button" className="link" onClick={() => setShowTable(!showTable)} aria-expanded={showTable}>{showTable ? 'Show chart' : 'Show as table'}</button>}>
            {showTable ? (
              <div className="scroll-box" tabIndex={0} role="region" aria-label="Daily balances">
                <table className="plain">
                  <thead><tr><th scope="col">Day</th><th scope="col" className="right">Balance</th></tr></thead>
                  <tbody>
                    {[...series].reverse().map((p) => (
                      <tr key={p.day}><th scope="row">{formatDate(p.day)}</th><td className="right num">{formatMoney(p.balance, account.currency)}</td></tr>
                    ))}
                  </tbody>
                </table>
              </div>
            ) : (
              <LineChart
                values={series.map((p) => p.balance)}
                label={`Balance from ${formatMoney(series[0]!.balance, account.currency)} on ${formatDate(series[0]!.day)} to ${formatMoney(account.current, account.currency)} today`}
                format={(v) => formatMoney(v, account.currency)}
                from={formatShortDate(series[0]!.day)}
                to="Today"
              />
            )}
          </Panel>
        </div>
      )}

      <Panel title="History" flush>
        <div className="filters">
          <div className="filter-row">
            <div className="search">
              <Search size={18} aria-hidden="true" />
              <input type="search" aria-label="Search history" placeholder="Name, reference or note" value={query} onChange={(e) => setQuery(e.target.value)} />
            </div>
            <Segmented label="Direction" value={direction} onChange={setDirection} options={[['all', 'All'], ['in', 'Money in'], ['out', 'Money out']]} />
            <Button icon={SlidersHorizontal} aria-expanded={more} onClick={() => setMore(!more)}>Filters</Button>
          </div>
          {more && (
            <div className="filter-grid">
              <SelectField label="Category" value={category} onChange={(e) => setCategory(e.target.value)}>
                <option value="">All categories</option>
                {[...new Set(own.map((t) => t.category))].sort().map((c) => <option key={c} value={c}>{categoryNames[c] ?? c}</option>)}
              </SelectField>
              <TextField label="From date" type="date" value={from} onChange={(e) => setFrom(e.target.value)} />
              <TextField label="To date" type="date" value={to} onChange={(e) => setTo(e.target.value)} />
              <TextField label="Smallest amount" inputMode="decimal" value={min} onChange={(e) => setMin(e.target.value)} />
              <TextField label="Largest amount" inputMode="decimal" value={max} onChange={(e) => setMax(e.target.value)} />
            </div>
          )}
          <p className="muted small" role="status">
            {filtered.length} {filtered.length === 1 ? 'transaction' : 'transactions'}
            {dirty && <> · <button type="button" className="link" onClick={clear}>Clear filters</button></>}
          </p>
        </div>
        <TxnTable rows={filtered.slice(0, limit)} caption="Transaction history" onOpen={setTxn} currency={currencyOf} />
        {filtered.length > limit && (
          <div className="center pad"><Button onClick={() => setLimit(limit + PAGE)}>Show more</Button></div>
        )}
      </Panel>

      <TransactionDrawer txn={txn} onClose={() => setTxn(null)} />
      {account && <StatementDialog account={account} open={statement} onClose={() => setStatement(false)} />}
    </>
  );
}
