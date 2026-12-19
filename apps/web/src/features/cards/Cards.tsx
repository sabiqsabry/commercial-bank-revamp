import { animate, motion, useMotionValue, type PanInfo } from 'motion/react';
import { useEffect, useLayoutEffect, useRef, useState, type FormEvent } from 'react';
import { Link } from 'react-router';
import { ChevronDown, ChevronLeft, ChevronRight, CreditCard, Eye, Gauge, ShieldAlert, Snowflake, Wifi } from 'lucide-react';
import logo from '../../assets/logo.svg';
import { useCalm } from '../../app/prefs';
import { useBank, useRepo } from '../../data/context';
import { formatDate, formatMoney, parseMoney } from '../../domain/format';
import type { Card, Transaction } from '../../domain/models';
import { Progress, Ring, useEntrance } from '../../design/anim';
import { AmountField, OtpField } from '../../design/fields';
import { ease } from '../../design/motion';
import { Popover, Sheet, useAction, useToast } from '../../design/overlays';
import { Button, cx, Empty, Facts, IconButton, Notice, PageHead, Panel, SelectField, TxnTable } from '../../design/ui';
import { TransactionDrawer } from '../shared/TransactionDrawer';

const status = (c: Card) => (c.blocked ? 'Blocked' : c.frozen ? 'Frozen' : 'Active');

function CardFace({ card }: { card: Card }) {
  return (
    <div className={cx('card-face', `card-${card.kind}`, card.frozen && 'is-frozen', card.blocked && 'is-blocked')}>
      <div className="card-top">
        <img src={logo} alt="" width="104" height="31" />
        <Wifi size={20} className="contactless" aria-hidden="true" />
      </div>
      <p className="card-label">{card.label} · {card.kind}</p>
      <p className="card-number num">•••• •••• •••• {card.last4}</p>
      <div className="card-bottom">
        <span>{card.holder}</span>
        <span className="num">{card.expiry}</span>
        <span>{card.network}</span>
      </div>
      {(card.frozen || card.blocked) && (
        <motion.span className="card-state" initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.2 }}>
          {card.blocked ? <ShieldAlert size={18} aria-hidden="true" /> : <Snowflake size={18} aria-hidden="true" />}
          {status(card)}
        </motion.span>
      )}
    </div>
  );
}

/** B-D1: snapping carousel, 500 ms; the arriving card settles from a slight tilt. */
function Carousel({ cards, index, onChange }: { cards: Card[]; index: number; onChange: (i: number) => void }) {
  const calm = useCalm();
  const view = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(0);
  useEffect(() => {
    const el = view.current;
    if (!el) return;
    const o = new ResizeObserver(() => setWidth(el.clientWidth));
    o.observe(el);
    return () => o.disconnect();
  }, []);
  const slide = Math.min(360, width * 0.86);
  // Arrow keys change card at once; only pointer changes slide (500 ms).
  const [byKey, setByKey] = useState(false);
  const clamp = (i: number) => Math.max(0, Math.min(cards.length - 1, i));
  const go = (i: number, key = false) => {
    setByKey(key);
    onChange(clamp(i));
  };
  const duration = calm || byKey ? 0 : 0.5;
  const slot = (i: number) => (width - slide) / 2 - i * (slide + 16);
  const x = useMotionValue(0);
  const settle = (to: number) => animate(x, to, { duration, ease: ease.move });
  const placed = useRef(false);
  const target = slot(index);
  useLayoutEffect(() => {
    if (!width) return;
    if (!placed.current) {
      placed.current = true;
      x.set(target);
      return;
    }
    const controls = animate(x, target, { duration, ease: ease.move });
    return () => controls.stop();
  }, [target, width, duration, x]);

  // A short drag or a slow one returns to its slot; distance or a flick changes card.
  const dragged = useRef(false);
  const release = (_: unknown, { offset, velocity }: PanInfo) => {
    const move = offset.x < -50 || velocity.x < -400 ? 1 : offset.x > 50 || velocity.x > 400 ? -1 : 0;
    const next = clamp(index + move);
    if (next === index) settle(slot(index));
    else go(next);
  };

  return (
    <div
      className="carousel"
      role="group"
      aria-roledescription="carousel"
      aria-label="Your cards"
      onKeyDown={(e) => {
        if (e.key === 'ArrowLeft') go(index - 1, true);
        if (e.key === 'ArrowRight') go(index + 1, true);
      }}
    >
      <div className="carousel-view" ref={view}>
        {width > 0 && (
          <motion.div
            className="carousel-track"
            style={{ x }}
            drag="x"
            dragConstraints={{ left: slot(cards.length - 1), right: slot(0) }}
            dragElastic={0.15}
            dragMomentum={false}
            onPointerDownCapture={() => (dragged.current = false)}
            onDragStart={() => (dragged.current = true)}
            onDragEnd={release}
          >
            {cards.map((card, i) => (
              <motion.button
                type="button"
                key={card.id}
                className="carousel-item"
                style={{ width: slide }}
                aria-pressed={i === index}
                aria-label={`${card.label}, ending ${card.last4}, ${status(card)}`}
                initial={false}
                animate={{ rotate: calm || i === index ? 0 : i < index ? -4 : 4 }}
                transition={{ duration: calm || byKey ? 0 : 0.6, ease: ease.move }}
                // The click that ends a drag is not a choice of card.
                onClick={(e) => (e.detail === 0 || !dragged.current) && go(i, e.detail === 0)}
              >
                <CardFace card={card} />
              </motion.button>
            ))}
          </motion.div>
        )}
      </div>
      <div className="carousel-controls">
        <IconButton icon={ChevronLeft} label="Previous card" disabled={index === 0} onClick={() => go(index - 1)} />
        <span className="muted small" role="status">Card {index + 1} of {cards.length}</span>
        <IconButton icon={ChevronRight} label="Next card" disabled={index === cards.length - 1} onClick={() => go(index + 1)} />
      </div>
    </div>
  );
}

function Details({ card, onClose }: { card: Card; onClose: () => void }) {
  const repo = useRepo();
  const [otp, setOtp] = useState('');
  const [shown, setShown] = useState(false);
  const { busy, error, run } = useAction();
  useEffect(() => {
    if (!shown) return;
    const t = setTimeout(onClose, 30_000);
    return () => clearTimeout(t);
  }, [shown, onClose]);
  if (shown) {
    return (
      <>
        <Facts rows={[['Card number', <span key="n" className="num">0000 0000 0000 {card.last4}</span>], ['Name on card', card.holder], ['Expires', card.expiry], ['CVV', <span key="c" className="num">000</span>]]} />
        <p className="muted small">Placeholder demo values, not a real card. These details close after 30 seconds.</p>
        <Button onClick={onClose}>Hide details</Button>
      </>
    );
  }
  return (
    <form
      className="stack"
      onSubmit={(e) => {
        e.preventDefault();
        void run(async () => {
          await repo.verifyOtp(otp);
          setShown(true);
        });
      }}
    >
      <p>Confirm it’s you before the card number and CVV are shown.</p>
      <OtpField value={otp} onChange={setOtp} error={error} />
      <Button variant="primary" type="submit" busy={busy} disabled={otp.length < 6}>Show card details</Button>
    </form>
  );
}

function LimitForm({ card, onClose }: { card: Card; onClose: () => void }) {
  const repo = useRepo();
  const toast = useToast();
  const [value, setValue] = useState(formatMoney(card.dailyLimit ?? 0).replace('LKR ', ''));
  const { busy, error, setError, run } = useAction();
  const submit = (e: FormEvent) => {
    e.preventDefault();
    const cents = parseMoney(value);
    if (cents === null) return setError('Enter an amount, for example 100,000.00.');
    void run(async () => {
      await repo.setCardLimit(card.id, cents);
      toast('Daily card limit updated');
      onClose();
    });
  };
  return (
    <form className="stack" onSubmit={submit}>
      <AmountField label="Daily spending limit" value={value} onChange={(v) => { setValue(v); setError(null); }} error={error} hint="From LKR 1,000.00 to LKR 500,000.00." quick={[{ label: '50,000', cents: 5_000_000 }, { label: '200,000', cents: 20_000_000 }]} />
      <Button variant="primary" type="submit" busy={busy}>Save limit</Button>
    </form>
  );
}

export function Cards() {
  const bank = useBank();
  const repo = useRepo();
  const toast = useToast();
  const rise = useEntrance('cards');
  const [index, setIndex] = useState(0);
  const [sheet, setSheet] = useState<'details' | 'limit' | 'block' | null>(null);
  const [reason, setReason] = useState('');
  const [txn, setTxn] = useState<Transaction | null>(null);
  const { busy, error, run } = useAction();
  const card = bank.cards[index];
  if (!card) return <Empty title="You have no cards" />;

  const spent = card.kind === 'debit' ? card.spentToday ?? 0 : card.outstanding ?? 0;
  const limit = card.kind === 'debit' ? card.dailyLimit ?? 0 : card.creditLimit ?? 0;
  const recent = card.kind === 'debit' ? bank.transactions.filter((t) => t.accountId === card.accountId && t.method === 'Debit card').slice(0, 6) : [];

  const freeze = (frozen: boolean) =>
    run(async () => {
      await repo.setCardFrozen(card.id, frozen);
      toast(frozen ? `${card.label} is frozen` : `${card.label} is active again`);
    });

  return (
    <>
      <PageHead title="Cards" sub="Freeze, set limits and pay your card." />
      <div className="cols cols-cards">
        <motion.div className="stack" {...rise(0)}>
          <Carousel cards={bank.cards} index={index} onChange={setIndex} />
          <div className="card-actions">
            <Button icon={Snowflake} busy={busy} disabled={card.blocked} aria-pressed={card.frozen} onClick={() => void freeze(!card.frozen)}>
              {card.frozen ? 'Unfreeze card' : 'Freeze card'}
            </Button>
            <Button icon={Eye} disabled={card.blocked} onClick={() => setSheet('details')}>Show details</Button>
            {card.kind === 'debit' ? (
              <Button icon={Gauge} disabled={card.blocked} onClick={() => setSheet('limit')}>Limits</Button>
            ) : (
              <Link className="btn btn-primary" to="/pay/card"><CreditCard size={18} aria-hidden="true" />Pay card</Link>
            )}
            <Button variant="danger" icon={ShieldAlert} disabled={card.blocked} onClick={() => setSheet('block')}>Lost or stolen</Button>
          </div>
          {error && <Notice tone="error">{error}</Notice>}
          {card.blocked && <Notice tone="warning" title="This card is blocked">It cannot be used or unfrozen. A replacement would be requested through the bank.</Notice>}
          {card.frozen && <Notice title="Card frozen">New purchases and cash withdrawals are declined until you unfreeze it.</Notice>}
        </motion.div>

        <motion.div className="stack" {...rise(1)}>
          <Panel
            title={card.label}
            action={
              card.blocked ? (
                <span className="status">Blocked</span>
              ) : (
                <Popover label="Card status" trigger={(p) => (
                  <button type="button" className={cx('status', card.frozen ? 'is-frozen' : 'is-active')} aria-label={`${status(card)}, change card status`} {...p}>
                    <motion.span key={status(card)} initial={{ opacity: 0 }} animate={{ opacity: 1 }} transition={{ duration: 0.13 }}>{status(card)}</motion.span>
                    <ChevronDown size={16} aria-hidden="true" />
                  </button>
                )}>
                  {(close) => [false, true].map((f) => (
                    <button type="button" className="menu-item" key={String(f)} aria-pressed={card.frozen === f} onClick={() => { close(); if (card.frozen !== f) void freeze(f); }}>
                      {f ? 'Frozen' : 'Active'}
                    </button>
                  ))}
                </Popover>
              )
            }
          >
            {card.kind === 'debit' ? (
              <div className="stack" key={card.id}>
                <Facts rows={[['Spent today', formatMoney(spent)], ['Daily limit', formatMoney(limit)], ['Left today', formatMoney(Math.max(0, limit - spent))]]} />
                <Progress value={limit ? spent / limit : 0} label="Daily card limit used" />
              </div>
            ) : (
              <div className="ring-row" key={card.id}>
                <Ring value={limit ? spent / limit : 0} label="Credit used" />
                <Facts rows={[['Outstanding', formatMoney(spent)], ['Credit limit', formatMoney(limit)], ['Available credit', formatMoney(limit - spent)], ['Minimum due', formatMoney(card.minimumDue ?? 0)], ['Due date', formatDate(card.dueDate!)]]} />
              </div>
            )}
          </Panel>
          <Panel title="Recent card transactions" flush>
            {recent.length ? (
              <TxnTable rows={recent} caption={`Recent transactions on ${card.label}`} onOpen={setTxn} />
            ) : (
              <Empty title="No card transactions in this demo" />
            )}
          </Panel>
        </motion.div>
      </div>

      <Sheet open={sheet === 'details'} onClose={() => setSheet(null)} title="Card details">
        <Details card={card} onClose={() => setSheet(null)} />
      </Sheet>
      <Sheet open={sheet === 'limit'} onClose={() => setSheet(null)} title="Card limit">
        <LimitForm card={card} onClose={() => setSheet(null)} />
      </Sheet>
      <Sheet open={sheet === 'block'} onClose={() => setSheet(null)} title="Block this card?" kind="dialog">
        <p><strong>{card.label} •••• {card.last4}</strong> will stop working immediately. Blocking cannot be undone. If you have only mislaid it, freeze it instead.</p>
        <SelectField label="What happened?" value={reason} onChange={(e) => setReason(e.target.value)}>
          <option value="">Choose a reason</option>
          <option>Lost</option><option>Stolen</option><option>I don’t recognise a transaction</option>
        </SelectField>
        {error && <Notice tone="error">{error}</Notice>}
        <div className="actions">
          <Button variant="danger" busy={busy} disabled={!reason} onClick={() => void run(async () => { await repo.blockCard(card.id); setSheet(null); setReason(''); toast(`${card.label} is blocked`); })}>Block card permanently</Button>
          <Button onClick={() => setSheet(null)}>Keep card</Button>
        </div>
      </Sheet>
      <TransactionDrawer txn={txn} onClose={() => setTxn(null)} />
    </>
  );
}
