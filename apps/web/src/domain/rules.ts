import { formatMoney, isoDay } from './format';
import type { Limits, Loan } from './models';

export type PaymentKind = 'own' | 'combank' | 'other' | 'bill' | 'qr' | 'card' | 'fd';
export type Rail = 'cefts' | 'slips' | 'rtgs';

/** CEFTS per-transaction ceiling (LankaPay): LKR 5,000,000. Above it only RTGS applies. */
export const CEFTS_MAX = 500_000_000;

export const railNames: Record<Rail, string> = { cefts: 'CEFTS', slips: 'SLIPS', rtgs: 'RTGS' };

export const allowedRails = (amount: number): Rail[] => (amount > CEFTS_MAX ? ['rtgs'] : ['cefts', 'slips', 'rtgs']);

export const feeFor = (kind: PaymentKind, rail: Rail | undefined, fees: Record<Rail, number>): number =>
  kind === 'other' ? fees[rail ?? 'cefts'] : 0;

export const limitKey: Partial<Record<PaymentKind, keyof Limits>> = {
  own: 'ownAccounts',
  combank: 'withinBank',
  other: 'otherBanks',
  bill: 'bills',
  qr: 'qr',
};

const weekday = (day: string) => new Date(`${day}T12:00:00Z`).getUTCDay();
export const isWorkingDay = (day: string) => weekday(day) !== 0 && weekday(day) !== 6;

export function nextWorkingDay(day: string): string {
  const d = new Date(`${day}T12:00:00Z`);
  do d.setUTCDate(d.getUTCDate() + 1);
  while (!isWorkingDay(d.toISOString().slice(0, 10)));
  return d.toISOString().slice(0, 10);
}

/** Expected arrival day (yyyy-mm-dd). Public holidays are not modelled; the RTGS 10:00 cut-off is from an old web guide. */
export function arrivalDay(rail: Rail | undefined, now: Date): string {
  const today = isoDay(now);
  if (!rail || rail === 'cefts') return today;
  const hour = Number(new Intl.DateTimeFormat('en-GB', { timeZone: 'Asia/Colombo', hour: '2-digit', hour12: false }).format(now));
  if (rail === 'rtgs' && isWorkingDay(today) && hour < 10) return today;
  return nextWorkingDay(today);
}

export interface AmountCheck {
  amount: number | null;
  available: number;
  fee: number;
  limit?: number;
  usedToday?: number;
  min?: number;
}

/** One rule set for the form (instant feedback) and the repository (authoritative). */
export function checkAmount({ amount, available, fee, limit, usedToday = 0, min }: AmountCheck): string | null {
  if (amount === null) return 'Enter an amount, for example 5,000.00.';
  if (!Number.isSafeInteger(amount) || amount <= 0) return 'Enter an amount above LKR 0.00.';
  if (min !== undefined && amount < min) return `The minimum is ${formatMoney(min)}.`;
  if (limit !== undefined && amount + usedToday > limit) {
    const left = Math.max(0, limit - usedToday);
    return `Above your daily limit. You can send up to ${formatMoney(left)} today. Change limits in Settings.`;
  }
  if (amount + fee > available) {
    return `Not enough funds. You have ${formatMoney(available)} available${fee ? ` and the fee is ${formatMoney(fee)}` : ''}.`;
  }
  return null;
}

/** Fixed deposit terms. Rates are illustrative, minimums come from docs/research/features.md. */
export const fdTerms = [
  { months: 1, rate: 7.5, min: 2_500_000 },
  { months: 3, rate: 8.25, min: 2_500_000 },
  { months: 6, rate: 8.75, min: 2_500_000 },
  { months: 12, rate: 9.5, min: 1_000_000 },
  { months: 24, rate: 10.25, min: 10_000_000 },
] as const;

/** Simple interest, rounded to the cent. Before withholding tax. */
export const fdInterest = (principal: number, ratePercent: number, months: number) =>
  Math.round((principal * ratePercent * months) / 1200);

export function addMonths(day: string, months: number): string {
  const [y, m, d] = day.split('-').map(Number) as [number, number, number];
  const last = new Date(Date.UTC(y, m - 1 + months + 1, 0)).getUTCDate();
  return new Date(Date.UTC(y, m - 1 + months, Math.min(d, last))).toISOString().slice(0, 10);
}

export interface ScheduleRow {
  n: number;
  due: string;
  payment: number;
  interest: number;
  principal: number;
  balance: number;
}

/** Reducing-balance estimate of the remaining instalments; the last one clears the balance. */
export function loanSchedule(loan: Loan): ScheduleRow[] {
  const rows: ScheduleRow[] = [];
  let balance = loan.outstanding;
  for (let i = 0; balance > 0 && i < 600; i++) {
    const interest = Math.round((balance * loan.rate) / 1200);
    const payment = Math.min(loan.instalment, balance + interest);
    if (payment <= interest) break;
    balance -= payment - interest;
    rows.push({ n: loan.paid + i + 1, due: addMonths(loan.nextDue, i), payment, interest, principal: payment - interest, balance });
  }
  return rows;
}
