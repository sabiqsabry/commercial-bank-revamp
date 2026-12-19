import { motion } from 'motion/react';
import { useState } from 'react';
import { ChevronLeft, ChevronRight } from 'lucide-react';
import { useCalm } from '../../app/prefs';
import { useBank, useRepo } from '../../data/context';
import { categoryNames, monthKey, monthSummaries } from '../../domain/analytics';
import { formatMoney, formatMonth } from '../../domain/format';
import { CountUp, Roll, useEntrance, Wipe } from '../../design/anim';
import { CategoryIcon, cx, IconButton, PageHead, Panel } from '../../design/ui';

export function Insights() {
  const { transactions, accounts } = useBank();
  const repo = useRepo();
  const calm = useCalm();
  const rise = useEntrance('insights');
  const months = monthSummaries(transactions, accounts, 6);
  const [index, setIndex] = useState(months.length - 1);
  const [switched, setSwitched] = useState(false);
  const [table, setTable] = useState(false);
  const month = months[index]!;
  const current = month.key === monthKey(repo.now().toISOString());
  const top = month.categories[0]?.total || 1;
  const peak = Math.max(...months.flatMap((m) => [m.moneyIn, m.moneyOut]));
  const go = (i: number) => {
    setSwitched(true);
    setIndex(i);
  };
  // A11 counts up on first sight; A13 rolls when the month changes.
  const figure = (value: number) => (switched ? <Roll text={formatMoney(value)} /> : <CountUp value={value} format={formatMoney} />);
  const net = month.moneyIn - month.moneyOut;

  return (
    <>
      <PageHead title="Insights" sub="Rupee accounts. Transfers between your own accounts and deposits are left out.">
        <div className="month-switch" role="group" aria-label="Month">
          <IconButton icon={ChevronLeft} label="Previous month" disabled={index === 0} onClick={() => go(index - 1)} />
          <strong role="status">{formatMonth(month.key)}{current ? ', so far' : ''}</strong>
          <IconButton icon={ChevronRight} label="Next month" disabled={index === months.length - 1} onClick={() => go(index + 1)} />
        </div>
      </PageHead>

      <motion.dl className="panel totals" {...rise(0)}>
        <div><dt>Money in</dt><dd>{figure(month.moneyIn)}</dd></div>
        <div><dt>Money out</dt><dd>{figure(month.moneyOut)}</dd></div>
        <div><dt>{net < 0 ? 'Spent more than received' : 'Left over'}</dt><dd>{figure(Math.abs(net))}</dd></div>
      </motion.dl>

      <div className="cols cols-even">
        <motion.div {...rise(1)}>
          <Panel title="Spending by category">
            <ul className="bars">
              {month.categories.map((c) => (
                <li key={c.category}>
                  <CategoryIcon category={c.category} />
                  <span className="bar-label">{categoryNames[c.category] ?? c.category}</span>
                  <span className="num bar-value">{formatMoney(c.total)}</span>
                  <span className="bar-track" aria-hidden="true">
                    <motion.span
                      initial={{ scaleX: calm ? c.total / top : 0 }}
                      animate={{ scaleX: c.total / top }}
                      transition={{ duration: calm ? 0 : 0.4, ease: 'easeOut' }}
                    />
                  </span>
                </li>
              ))}
            </ul>
            {!month.categories.length && <p className="muted">No spending this month.</p>}
          </Panel>
        </motion.div>
        <motion.div {...rise(2)}>
          <Panel title="Last six months" action={<button type="button" className="link" aria-expanded={table} onClick={() => setTable(!table)}>{table ? 'Show chart' : 'Show as table'}</button>}>
            {table ? (
              <table className="plain">
                <thead><tr><th scope="col">Month</th><th scope="col" className="right">In</th><th scope="col" className="right">Out</th></tr></thead>
                <tbody>
                  {months.map((m) => (
                    <tr key={m.key}><th scope="row">{formatMonth(m.key)}</th><td className="right num">{formatMoney(m.moneyIn)}</td><td className="right num">{formatMoney(m.moneyOut)}</td></tr>
                  ))}
                </tbody>
              </table>
            ) : (
              <>
                <p className="legend"><span className="key key-in" /> Money in <span className="key key-out" /> Money out (striped)</p>
                <p className="muted small num">Scale 0 to {formatMoney(peak)}</p>
                <Wipe>
                  <div className="columns">
                    {months.map((m, i) => (
                      <button
                        type="button"
                        key={m.key}
                        className={cx('column', i === index && 'is-on')}
                        aria-pressed={i === index}
                        aria-label={`${formatMonth(m.key)}: in ${formatMoney(m.moneyIn)}, out ${formatMoney(m.moneyOut)}`}
                        onClick={() => go(i)}
                      >
                        <span className="pair-bars" aria-hidden="true">
                          <i className="key-in" style={{ height: `${(m.moneyIn / peak) * 100}%` }} />
                          <i className="key-out" style={{ height: `${(m.moneyOut / peak) * 100}%` }} />
                        </span>
                        <span>{formatMonth(m.key).slice(0, 3)}</span>
                      </button>
                    ))}
                  </div>
                </Wipe>
              </>
            )}
          </Panel>
        </motion.div>
      </div>
    </>
  );
}
