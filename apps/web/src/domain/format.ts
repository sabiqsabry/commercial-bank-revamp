import type { Currency } from './models';

const group = (digits: string) => digits.replace(/\B(?=(\d{3})+(?!\d))/g, ',');

/** `LKR 48,765.25`. With `signed`, money in gets "+" and money out gets a minus sign. */
export function formatMoney(cents: number, currency: Currency = 'LKR', signed = false): string {
  if (!Number.isSafeInteger(cents)) throw new Error('Money must be integer minor units');
  const abs = Math.abs(cents);
  const body = `${currency} ${group(String(Math.floor(abs / 100)))}.${String(abs % 100).padStart(2, '0')}`;
  if (cents < 0) return `−${body}`;
  return signed && cents > 0 ? `+${body}` : body;
}

/** Parses typed or pasted text into cents without floating point. Returns null if it is not a clean amount. */
export function parseMoney(text: string): number | null {
  const t = text.replace(/[\s,]/g, '').replace(/^(LKR|Rs\.?)/i, '');
  const m = /^(\d{1,12})?(?:\.(\d{0,2}))?$/.exec(t);
  if (!m || (!m[1] && !m[2])) return null;
  return Number(m[1] ?? 0) * 100 + Number((m[2] ?? '').padEnd(2, '0'));
}

const zone = 'Asia/Colombo';
const dateFmt = new Intl.DateTimeFormat('en-GB', { timeZone: zone, day: 'numeric', month: 'short', year: 'numeric' });
const timeFmt = new Intl.DateTimeFormat('en-GB', { timeZone: zone, hour: '2-digit', minute: '2-digit' });
const shortFmt = new Intl.DateTimeFormat('en-GB', { timeZone: zone, day: 'numeric', month: 'short' });
const monthFmt = new Intl.DateTimeFormat('en-GB', { timeZone: zone, month: 'long', year: 'numeric' });
const isoDayFmt = new Intl.DateTimeFormat('en-CA', { timeZone: zone, year: 'numeric', month: '2-digit', day: '2-digit' });

export const formatDate = (iso: string | Date) => dateFmt.format(new Date(iso));
export const formatShortDate = (iso: string | Date) => shortFmt.format(new Date(iso));
export const formatDateTime = (iso: string | Date) => `${dateFmt.format(new Date(iso))}, ${timeFmt.format(new Date(iso))}`;
export const formatMonth = (key: string) => monthFmt.format(new Date(`${key}-15T12:00:00Z`));
/** yyyy-mm-dd in Sri Lanka time. */
export const isoDay = (iso: string | Date) => isoDayFmt.format(new Date(iso));

export const maskAccount = (n: string) => `•••• ${n.slice(-4)}`;
