import { describe, expect, it } from 'vitest';
import { formatDate, formatMoney, parseMoney } from '../../src/domain/format';
import { addMonths, allowedRails, arrivalDay, checkAmount, fdInterest, feeFor, loanSchedule } from '../../src/domain/rules';

const fees = { cefts: 2500, slips: 2500, rtgs: 40000 };

describe('money', () => {
  it('formats integer cents with the currency', () => {
    expect(formatMoney(4876525)).toBe('LKR 48,765.25');
    expect(formatMoney(-5)).toBe('−LKR 0.05');
    expect(formatMoney(500, 'USD', true)).toBe('+USD 5.00');
    expect(() => formatMoney(1.5)).toThrow();
  });
  it('parses typed and pasted amounts without floating point', () => {
    expect(parseMoney('5,000')).toBe(500000);
    expect(parseMoney('LKR 1,234.5')).toBe(123450);
    expect(parseMoney('0.29')).toBe(29);
    expect(parseMoney('.5')).toBe(50);
    for (const bad of ['', '.', '-5', '1.234', 'abc', '1e3']) expect(parseMoney(bad)).toBeNull();
  });
  it('writes dates one way', () => expect(formatDate('2026-12-06')).toBe('6 Dec 2026'));
});

describe('rails', () => {
  it('allows only RTGS above the CEFTS ceiling', () => {
    expect(allowedRails(500_000_000)).toContain('cefts');
    expect(allowedRails(500_000_001)).toEqual(['rtgs']);
  });
  it('charges a fee for other banks only', () => {
    expect(feeFor('other', 'rtgs', fees)).toBe(40000);
    expect(feeFor('other', 'slips', fees)).toBe(2500);
    expect(feeFor('own', undefined, fees)).toBe(0);
    expect(feeFor('bill', undefined, fees)).toBe(0);
  });
  it('moves weekend SLIPS and late RTGS to the next working day', () => {
    const saturday = new Date('2026-12-19T09:30:00+05:30');
    expect(arrivalDay('cefts', saturday)).toBe('2026-12-19');
    expect(arrivalDay('slips', saturday)).toBe('2026-12-21');
    expect(arrivalDay('rtgs', new Date('2026-12-21T09:00:00+05:30'))).toBe('2026-12-21');
    expect(arrivalDay('rtgs', new Date('2026-12-21T11:00:00+05:30'))).toBe('2026-12-22');
  });
});

describe('amount checks', () => {
  const base = { available: 100_000, fee: 2500 };
  it('includes the fee in the funds check', () => {
    expect(checkAmount({ ...base, amount: 97_500 })).toBeNull();
    expect(checkAmount({ ...base, amount: 97_501 })).toMatch(/Not enough funds/);
  });
  it('counts what was already sent today against the limit', () => {
    expect(checkAmount({ ...base, amount: 40_000, limit: 50_000, usedToday: 10_000 })).toBeNull();
    expect(checkAmount({ ...base, amount: 40_001, limit: 50_000, usedToday: 10_000 })).toMatch(/daily limit/);
  });
  it('rejects empty, zero and below minimum', () => {
    expect(checkAmount({ ...base, amount: null })).toMatch(/Enter an amount/);
    expect(checkAmount({ ...base, amount: 0 })).toMatch(/above LKR 0.00/);
    expect(checkAmount({ ...base, amount: 100, min: 200 })).toMatch(/minimum/);
  });
});

describe('deposits and loans', () => {
  it('computes simple interest to the cent', () => expect(fdInterest(100_000_000, 9.5, 12)).toBe(9_500_000));
  it('clamps month ends', () => {
    expect(addMonths('2027-01-31', 1)).toBe('2027-02-28');
    expect(addMonths('2026-12-19', 12)).toBe('2027-12-19');
  });
  it('builds a schedule that adds up and ends at zero', () => {
    const rows = loanSchedule({ id: 'x', label: 'x', principal: 150_000_000, outstanding: 98_240_000, instalment: 3_342_000, rate: 14.5, nextDue: '2027-01-02', paid: 22, term: 60 });
    expect(rows.at(-1)!.balance).toBe(0);
    expect(rows.reduce((s, r) => s + r.principal, 0)).toBe(98_240_000);
    expect(rows.every((r) => r.payment === r.principal + r.interest)).toBe(true);
    expect(rows[0]!.n).toBe(23);
  });
});
