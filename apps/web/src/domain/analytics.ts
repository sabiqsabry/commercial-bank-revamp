import { isoDay } from './format';
import type { Account, Transaction } from './models';

/** Money moved between the customer's own products is neither income nor spending. */
const internal = new Set(['own-transfer', 'savings']);

export const monthKey = (iso: string) => isoDay(iso).slice(0, 7);

export interface MonthSummary {
  key: string;
  moneyIn: number;
  moneyOut: number;
  categories: { category: string; total: number }[];
}

export function monthSummaries(transactions: Transaction[], accounts: Account[], count: number): MonthSummary[] {
  const lkr = new Set(accounts.filter((a) => a.currency === 'LKR').map((a) => a.id));
  const months = new Map<string, { in: number; out: number; cats: Map<string, number> }>();
  for (const t of transactions) {
    if (!lkr.has(t.accountId) || internal.has(t.category)) continue;
    const key = monthKey(t.date);
    const m = months.get(key) ?? { in: 0, out: 0, cats: new Map<string, number>() };
    months.set(key, m);
    if (t.amount > 0) m.in += t.amount;
    else {
      m.out -= t.amount;
      m.cats.set(t.category, (m.cats.get(t.category) ?? 0) - t.amount);
    }
  }
  return [...months.entries()]
    .sort(([a], [b]) => a.localeCompare(b))
    .slice(-count)
    .map(([key, m]) => ({
      key,
      moneyIn: m.in,
      moneyOut: m.out,
      categories: [...m.cats].map(([category, total]) => ({ category, total })).sort((a, b) => b.total - a.total),
    }));
}

/** End-of-day balances for the last `days` days, rebuilt backwards from today's balance. */
export function balanceSeries(account: Account, transactions: Transaction[], now: Date, days = 30) {
  const own = transactions.filter((t) => t.accountId === account.id);
  return Array.from({ length: days }, (_, i) => {
    const day = isoDay(new Date(now.getTime() - (days - 1 - i) * 86_400_000));
    const later = own.reduce((sum, t) => (isoDay(t.date) > day ? sum + t.amount : sum), 0);
    return { day, balance: account.current - later };
  });
}

export const categoryNames: Record<string, string> = {
  groceries: 'Groceries',
  transport: 'Transport',
  dining: 'Dining',
  bills: 'Bills',
  shopping: 'Shopping',
  health: 'Health',
  entertainment: 'Entertainment',
  income: 'Income',
  cash: 'Cash',
  transfer: 'Transfers',
  'own-transfer': 'Own accounts',
  card: 'Card payments',
  savings: 'Deposits',
  fees: 'Bank fees',
};
