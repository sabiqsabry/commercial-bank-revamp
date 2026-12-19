import { beforeEach, describe, expect, it } from 'vitest';
import { UnknownOutcomeError, type PaymentRequest } from '../../src/data/BankingRepository';
import { MockBankingRepository } from '../../src/data/MockBankingRepository';
import { monthSummaries } from '../../src/domain/analytics';

let repo: MockBankingRepository;
let n = 0;
beforeEach(() => (repo = new MockBankingRepository({ latency: 0 })));

const pay = (p: Partial<PaymentRequest> = {}): PaymentRequest => ({
  idempotencyKey: `k${++n}`, kind: 'combank', fromAccountId: 'acc-sav', amount: 100_000,
  recipientName: 'Test', when: { type: 'now' }, otp: '123456', ...p,
});
const account = (id: string) => repo.getSnapshot().accounts.find((a) => a.id === id)!;
const card = (id: string) => repo.getSnapshot().cards.find((c) => c.id === id)!;
const sav = () => account('acc-sav').available;

describe('transfers', () => {
  it('moves money between own accounts without creating or losing any', async () => {
    const total = sav() + account('acc-cur').available;
    const start = sav();
    await repo.submitPayment(pay({ kind: 'own', toAccountId: 'acc-cur' }));
    expect(sav()).toBe(start - 100_000);
    expect(sav() + account('acc-cur').available).toBe(total);
    expect(repo.getSnapshot().transactions.slice(0, 2).map((t) => t.amount)).toEqual([-100_000, 100_000]);
  });
  it('rejects same-account and foreign-currency transfers', async () => {
    await expect(repo.submitPayment(pay({ kind: 'own', toAccountId: 'acc-sav' }))).rejects.toThrow(/different/);
    await expect(repo.submitPayment(pay({ kind: 'own', toAccountId: 'acc-usd' }))).rejects.toThrow();
    await expect(repo.submitPayment(pay({ fromAccountId: 'acc-usd' }))).rejects.toThrow();
  });
  it('charges the rail fee as its own history line', async () => {
    const start = sav();
    const receipt = await repo.submitPayment(pay({ kind: 'other', rail: 'cefts' }));
    expect(receipt.fee).toBe(2500);
    expect(sav()).toBe(start - 102_500);
    expect(repo.getSnapshot().transactions[1]!.category).toBe('fees');
  });
});

describe('safety', () => {
  it('never moves money twice for one idempotency key, even concurrently', async () => {
    const start = sav();
    const request = pay();
    const [a, b] = await Promise.all([repo.submitPayment(request), repo.submitPayment(request)]);
    const c = await repo.submitPayment(request);
    expect(new Set([a.reference, b.reference, c.reference]).size).toBe(1);
    expect(sav()).toBe(start - 100_000);
  });
  it('moves nothing on a wrong code, and the same key can then succeed', async () => {
    const start = sav();
    const request = pay({ otp: '000000' });
    await expect(repo.submitPayment(request)).rejects.toThrow(/code/);
    expect(sav()).toBe(start);
    await repo.submitPayment({ ...request, otp: '123456' });
    expect(sav()).toBe(start - 100_000);
  });
  it('rejects insufficient funds and bad amounts', async () => {
    await expect(repo.submitPayment(pay({ amount: sav() + 1 }))).rejects.toThrow(/Not enough|limit/);
    for (const amount of [0, -100, 1.5, Number.NaN]) await expect(repo.submitPayment(pay({ amount }))).rejects.toThrow();
  });
  it('applies the daily limit across payments', async () => {
    await repo.setLimits({ ...repo.getSnapshot().limits, withinBank: 150_000 }, '123456');
    await repo.submitPayment(pay());
    await expect(repo.submitPayment(pay())).rejects.toThrow(/daily limit/);
  });
  it('does not let limits exceed the bank maximum', async () => {
    const limits = repo.getSnapshot().limits;
    await expect(repo.setLimits({ ...limits, qr: limits.qr + 1 }, '123456')).rejects.toThrow(/maximum/);
  });
  it('keeps an unknown outcome from being retried into a second payment', async () => {
    const start = sav();
    const request = pay({ note: 'timeout' });
    await expect(repo.submitPayment(request)).rejects.toBeInstanceOf(UnknownOutcomeError);
    await expect(repo.submitPayment(request)).rejects.toBeInstanceOf(UnknownOutcomeError);
    expect(sav()).toBe(start - 100_000);
  });
});

describe('other payment types', () => {
  it('schedules without moving money, and cancels', async () => {
    const start = sav();
    const before = repo.getSnapshot().scheduled.length;
    const r = await repo.submitPayment(pay({ when: { type: 'repeat', date: '2027-01-10', frequency: 'Monthly' } }));
    expect(r.status).toBe('scheduled');
    expect(sav()).toBe(start);
    expect(repo.getSnapshot().scheduled).toHaveLength(before + 1);
    await repo.cancelScheduled(repo.getSnapshot().scheduled.at(-1)!.id);
    expect(repo.getSnapshot().scheduled).toHaveLength(before);
    await expect(repo.submitPayment(pay({ when: { type: 'later', date: '2026-12-19' } }))).rejects.toThrow(/after today/);
  });
  it('pays a saved bill and clears the amount due', async () => {
    await repo.submitPayment(pay({ kind: 'bill', recipientAccount: '4400112233', amount: 842_000 }));
    expect(repo.getSnapshot().savedBillers.find((b) => b.reference === '4400112233')!.due).toBe(0);
  });
  it('pays by QR', async () => {
    const start = sav();
    await repo.submitPayment(pay({ kind: 'qr' }));
    expect(sav()).toBe(start - 100_000);
  });
  it('reduces the card balance and refuses overpayment', async () => {
    const owed = card('card-credit').outstanding!;
    await repo.submitPayment(pay({ kind: 'card', cardId: 'card-credit', amount: 674_100 }));
    expect(card('card-credit').outstanding).toBe(owed - 674_100);
    expect(card('card-credit').minimumDue).toBe(0);
    await expect(repo.submitPayment(pay({ kind: 'card', cardId: 'card-credit', amount: owed }))).rejects.toThrow(/outstanding/);
  });
  it('opens a fixed deposit at the term rate and enforces the minimum', async () => {
    const fd = { months: 12, interest: 'At maturity', maturity: 'Renew' };
    await expect(repo.submitPayment(pay({ kind: 'fd', amount: 999_999, fd }))).rejects.toThrow(/minimum/);
    await repo.submitPayment(pay({ kind: 'fd', amount: 1_000_000, fd }));
    expect(repo.getSnapshot().fixedDeposits.at(-1)).toMatchObject({ principal: 1_000_000, rate: 9.5, matures: '2027-12-19' });
  });
  it('leaves own transfers and deposits out of spending', async () => {
    const out = () => monthSummaries(repo.getSnapshot().transactions, repo.getSnapshot().accounts, 1)[0]!.moneyOut;
    const before = out();
    await repo.submitPayment(pay({ kind: 'own', toAccountId: 'acc-cur' }));
    await repo.submitPayment(pay({ kind: 'fd', amount: 1_000_000, fd: { months: 12, interest: 'x', maturity: 'x' } }));
    expect(out()).toBe(before);
  });
});

describe('access and cards', () => {
  it('counts down attempts and then locks', async () => {
    await expect(repo.signIn('demo', 'no')).rejects.toThrow('4 attempts left');
    for (let i = 0; i < 3; i++) await expect(repo.signIn('demo', 'no')).rejects.toThrow();
    await expect(repo.signIn('demo', 'no')).rejects.toThrow(/Too many/);
    await expect(repo.signIn('demo', 'demo1234')).rejects.toThrow(/Too many/);
  });
  it('changes the password only with the current one and a code', async () => {
    await expect(repo.changePassword('wrong', 'abcd1234', '123456')).rejects.toThrow();
    await expect(repo.changePassword('demo1234', 'short', '123456')).rejects.toThrow();
    await repo.changePassword('demo1234', 'abcd1234', '123456');
    await expect(repo.signIn('demo', 'abcd1234')).resolves.toBeUndefined();
  });
  it('freezes, unfreezes and permanently blocks a card', async () => {
    await repo.setCardFrozen('card-debit', true);
    expect(card('card-debit').frozen).toBe(true);
    await repo.setCardFrozen('card-debit', false);
    await repo.blockCard('card-debit');
    await expect(repo.setCardFrozen('card-debit', true)).rejects.toThrow(/blocked/);
  });
  it('never removes the current device', async () => {
    await repo.removeDevice('d1');
    await repo.removeDevice('d2');
    expect(repo.getSnapshot().devices.map((d) => d.id)).toEqual(['d1', 'd3']);
  });
  it('exports only the requested period and masks the account', async () => {
    const csv = await repo.requestStatement('acc-sav', '2026-12-01', '2026-12-19');
    expect(csv).toContain('•••• 1234');
    expect(csv).not.toContain('8000001234');
    expect(csv).not.toContain('2026-11-');
  });
});
