import mock from '../shared/mock-data.json';
import { formatDate, isoDay, maskAccount } from '../domain/format';
import type { Limits, Payee, SavedBiller, Snapshot, Transaction } from '../domain/models';
import { addMonths, checkAmount, fdTerms, feeFor, limitKey, allowedRails, railNames } from '../domain/rules';
import { BankingError, SIMULATED_BIOMETRIC, UnknownOutcomeError, type BankingRepository, type PaymentRequest, type Receipt } from './BankingRepository';

const zeroLimits: Limits = { ownAccounts: 0, withinBank: 0, otherBanks: 0, bills: 0, qr: 0 };

function seed(): Snapshot {
  const d = structuredClone(mock);
  return {
    user: {
      firstName: d.user.firstName,
      fullName: d.user.fullName,
      initials: d.user.initials,
      email: d.user.email,
      mobile: d.user.mobile,
      lastLogin: d.user.lastLogin,
    },
    accounts: d.accounts as Snapshot['accounts'],
    cards: d.cards as Snapshot['cards'],
    transactions: (d.transactions as Transaction[]).sort((a, b) => b.date.localeCompare(a.date)),
    payees: d.payees,
    banks: d.banks,
    purposes: d.purposes,
    billers: d.billers,
    savedBillers: d.savedBillers,
    scheduled: d.scheduled as Snapshot['scheduled'],
    fixedDeposits: d.fixedDeposits,
    loans: d.loans,
    notifications: d.notifications,
    devices: d.devices,
    limits: { ...d.limits },
    maxLimits: { ...d.limits },
    usedToday: { ...zeroLimits },
    fees: d.fees,
    rates: d.rates,
  };
}

export class MockBankingRepository implements BankingRepository {
  private state = seed();
  private listeners = new Set<() => void>();
  private receipts = new Map<string, Promise<Receipt>>();
  private password = mock.user.password;
  private failures = 0;
  private lockedUntil = 0;
  private sequence = 0;
  private readonly latency: number;

  constructor({ latency = 450 }: { latency?: number } = {}) {
    this.latency = latency;
  }

  now() {
    return new Date(mock.now);
  }

  getSnapshot = () => this.state;

  subscribe = (listener: () => void) => {
    this.listeners.add(listener);
    return () => void this.listeners.delete(listener);
  };

  private set(patch: Partial<Snapshot>) {
    this.state = { ...this.state, ...patch };
    this.listeners.forEach((l) => l());
  }

  private wait(factor = 1) {
    return new Promise<void>((r) => setTimeout(r, this.latency * factor));
  }

  private checkOtp(code: string) {
    if (code !== mock.user.otp) throw new BankingError('That code is not right. Check the latest message and try again.');
  }

  async signIn(username: string, password: string) {
    await this.wait();
    const seconds = Math.ceil((this.lockedUntil - Date.now()) / 1000);
    if (seconds > 0) throw new BankingError(`Too many attempts. Try again in ${seconds} seconds.`);
    if (username.trim().toLowerCase() !== mock.user.username || password !== this.password) {
      const left = 5 - ++this.failures;
      if (left <= 0) {
        this.failures = 0;
        this.lockedUntil = Date.now() + 30_000;
        throw new BankingError('Too many attempts. Try again in 30 seconds.');
      }
      throw new BankingError(`Username or password is not right. ${left} ${left === 1 ? 'attempt' : 'attempts'} left.`);
    }
    this.failures = 0;
  }

  async verifyOtp(code: string) {
    await this.wait();
    this.checkOtp(code);
  }

  async changePassword(current: string, next: string, otp: string) {
    await this.wait();
    if (current !== this.password) throw new BankingError('Your current password is not right.');
    if (next.length < 8 || !/[a-z]/i.test(next) || !/\d/.test(next)) {
      throw new BankingError('Use at least 8 characters with a letter and a number.');
    }
    this.checkOtp(otp);
    this.password = next;
  }

  /** Idempotent: the in-flight or finished result for a key is returned again. A failed attempt is forgotten. */
  submitPayment(request: PaymentRequest): Promise<Receipt> {
    const existing = this.receipts.get(request.idempotencyKey);
    if (existing) return existing;
    const result = this.execute(request);
    this.receipts.set(request.idempotencyKey, result);
    result.catch((e) => {
      if (!(e instanceof UnknownOutcomeError)) this.receipts.delete(request.idempotencyKey);
    });
    return result;
  }

  private async execute(request: PaymentRequest): Promise<Receipt> {
    await this.wait(2);
    const { otp, ...req } = request;
    if (otp !== SIMULATED_BIOMETRIC) this.checkOtp(otp);
    const s = this.state;
    const from = s.accounts.find((a) => a.id === req.fromAccountId);
    if (!from || from.currency !== 'LKR') throw new BankingError('Choose an LKR account to pay from.');
    const to = req.toAccountId ? s.accounts.find((a) => a.id === req.toAccountId) : undefined;
    if (req.kind === 'own' && (!to || to.id === from.id || to.currency !== 'LKR')) {
      throw new BankingError('Choose a different LKR account to receive the money.');
    }
    if (req.kind === 'other' && !allowedRails(req.amount).includes(req.rail ?? 'cefts')) {
      throw new BankingError('Amounts above LKR 5,000,000.00 can only be sent by RTGS.');
    }
    const card = req.cardId ? s.cards.find((c) => c.id === req.cardId) : undefined;
    if (req.kind === 'card') {
      if (!card || card.kind !== 'credit') throw new BankingError('Choose a credit card to pay.');
      if (req.amount > (card.outstanding ?? 0)) throw new BankingError('That is more than the outstanding balance.');
    }
    const term = req.fd ? fdTerms.find((t) => t.months === req.fd?.months) : undefined;
    if (req.kind === 'fd' && !term) throw new BankingError('Choose a deposit term.');

    const fee = feeFor(req.kind, req.rail, s.fees);
    const key = limitKey[req.kind];
    const problem = checkAmount({
      amount: req.amount,
      // A future-dated payment is checked against today's balance on the day it runs, not now.
      available: req.when.type === 'now' ? from.available : Number.MAX_SAFE_INTEGER,
      fee,
      min: term?.min,
      limit: key && s.limits[key],
      usedToday: req.when.type === 'now' && key ? s.usedToday[key] : 0,
    });
    if (problem) throw new BankingError(problem);

    const n = ++this.sequence;
    const reference = `DEMO${String(950000 + n * 41)}`;
    const date = new Date(this.now().getTime() + n * 1000).toISOString();
    const receipt: Receipt = {
      reference,
      status: req.when.type === 'now' ? 'completed' : 'scheduled',
      date,
      amount: req.amount,
      fee,
      fromName: `${from.name} ${maskAccount(from.number)}`,
      request: req,
    };

    if (req.when.type !== 'now') {
      if (req.when.date <= isoDay(this.now())) throw new BankingError('Choose a date after today.');
      this.set({
        scheduled: [
          ...s.scheduled,
          {
            id: `s-new-${n}`,
            title: req.recipientName,
            amount: req.amount,
            frequency: req.when.type === 'repeat' ? req.when.frequency : 'Once',
            next: req.when.date,
            accountId: from.id,
          },
        ],
      });
      return receipt;
    }

    const txn = (accountId: string, amount: number, title: string, category: string, method: string, suffix = ''): Transaction => ({
      id: `txn-new-${n}${suffix}`,
      reference,
      status: 'completed',
      accountId,
      date,
      title,
      counterparty: req.recipientName,
      category,
      amount,
      method,
      note: req.note || req.purpose,
    });
    const methods: Record<PaymentRequest['kind'], [string, string]> = {
      own: ['own-transfer', 'Own transfer'],
      combank: ['transfer', 'ComBank transfer'],
      other: ['transfer', railNames[req.rail ?? 'cefts']],
      bill: ['bills', 'Bill payment'],
      qr: ['shopping', 'QR payment'],
      card: ['card', 'Card payment'],
      fd: ['savings', 'Fixed deposit'],
    };
    const [category, method] = methods[req.kind];
    const added = [txn(from.id, -req.amount, req.recipientName, category, method)];
    if (fee) added.push(txn(from.id, -fee, `${method} fee`, 'fees', 'Fee', '-fee'));
    if (to) added.push(txn(to.id, req.amount, `From ${from.name}`, 'own-transfer', method, '-in'));

    const patch: Partial<Snapshot> = {
      accounts: s.accounts.map((a) => {
        const delta = a.id === from.id ? -req.amount - fee : a.id === to?.id ? req.amount : 0;
        return delta ? { ...a, available: a.available + delta, current: a.current + delta } : a;
      }),
      transactions: [...added, ...s.transactions],
    };
    if (key) patch.usedToday = { ...s.usedToday, [key]: s.usedToday[key] + req.amount };
    if (card) {
      patch.cards = s.cards.map((c) =>
        c.id === card.id
          ? { ...c, outstanding: (c.outstanding ?? 0) - req.amount, minimumDue: Math.max(0, (c.minimumDue ?? 0) - req.amount) }
          : c,
      );
    }
    if (req.kind === 'bill') {
      patch.savedBillers = s.savedBillers.map((b) =>
        b.reference === req.recipientAccount ? { ...b, due: Math.max(0, b.due - req.amount) } : b,
      );
    }
    if (req.fd && term) {
      const opened = isoDay(this.now());
      patch.fixedDeposits = [
        ...s.fixedDeposits,
        {
          id: `fd-new-${n}`,
          label: `${term.months} month deposit`,
          principal: req.amount,
          rate: term.rate,
          opened,
          matures: addMonths(opened, term.months),
          interest: req.fd.interest,
        },
      ];
    }
    patch.notifications = [
      {
        id: `n-new-${n}`,
        title: `${method} completed`,
        body: `${req.recipientName}. Reference ${reference}.`,
        date,
        read: false,
        kind: 'money',
      },
      ...s.notifications,
    ];
    this.set(patch);
    // Demo hook: a note of "timeout" shows the unknown-outcome screen after the money has moved.
    if (req.note?.trim().toLowerCase() === 'timeout') throw new UnknownOutcomeError('No confirmation received.');
    return receipt;
  }

  async addPayee(payee: Omit<Payee, 'id'>) {
    await this.wait();
    if (this.state.payees.some((p) => p.bank === payee.bank && p.account === payee.account)) {
      throw new BankingError('This account is already saved as a payee.');
    }
    const saved = { ...payee, id: `p-new-${++this.sequence}` };
    this.set({ payees: [...this.state.payees, saved] });
    return saved;
  }

  async removePayee(id: string) {
    await this.wait();
    this.set({ payees: this.state.payees.filter((p) => p.id !== id) });
  }

  async addSavedBiller(b: Omit<SavedBiller, 'due' | 'dueDate'>) {
    await this.wait();
    if (this.state.savedBillers.some((x) => x.billerId === b.billerId && x.reference === b.reference)) {
      throw new BankingError('This biller is already saved.');
    }
    this.set({ savedBillers: [...this.state.savedBillers, { ...b, due: 0, dueDate: '' }] });
  }

  async cancelScheduled(id: string) {
    await this.wait();
    this.set({ scheduled: this.state.scheduled.filter((x) => x.id !== id) });
  }

  private updateCard(id: string, patch: Partial<Snapshot['cards'][number]>) {
    const card = this.state.cards.find((c) => c.id === id);
    if (!card) throw new BankingError('Card not found.');
    if (card.blocked) throw new BankingError('This card is blocked. A blocked card cannot be changed.');
    this.set({ cards: this.state.cards.map((c) => (c.id === id ? { ...c, ...patch } : c)) });
  }

  async setCardFrozen(id: string, frozen: boolean) {
    await this.wait();
    this.updateCard(id, { frozen });
  }

  async setCardLimit(id: string, limit: number) {
    await this.wait();
    if (!Number.isSafeInteger(limit) || limit < 100_000 || limit > 50_000_000) {
      throw new BankingError('Choose a daily limit from LKR 1,000.00 to LKR 500,000.00.');
    }
    this.updateCard(id, { dailyLimit: limit });
  }

  async blockCard(id: string) {
    await this.wait();
    this.updateCard(id, { blocked: true, frozen: false });
  }

  async setLimits(limits: Limits, otp: string) {
    await this.wait();
    for (const k of Object.keys(limits) as (keyof Limits)[]) {
      if (!Number.isSafeInteger(limits[k]) || limits[k] < 0 || limits[k] > this.state.maxLimits[k]) {
        throw new BankingError('A limit is above the bank maximum.');
      }
    }
    this.checkOtp(otp);
    this.set({ limits: { ...limits } });
  }

  async removeDevice(id: string) {
    await this.wait();
    this.set({ devices: this.state.devices.filter((d) => d.current || d.id !== id) });
  }

  markNotificationsRead(ids: string[]) {
    this.set({ notifications: this.state.notifications.map((n) => (ids.includes(n.id) ? { ...n, read: true } : n)) });
  }

  async requestStatement(accountId: string, from: string, to: string) {
    await this.wait(2);
    const account = this.state.accounts.find((a) => a.id === accountId);
    if (!account) throw new BankingError('Account not found.');
    if (from > to) throw new BankingError('The start date is after the end date.');
    const rows = this.state.transactions.filter((t) => t.accountId === accountId && isoDay(t.date) >= from && isoDay(t.date) <= to);
    const cell = (v: string) => `"${v.replace(/"/g, '""')}"`;
    return [
      `UNOFFICIAL concept statement. Demo data only.`,
      `Account,${cell(`${account.name} ${maskAccount(account.number)}`)}`,
      `Period,${cell(`${formatDate(from)} to ${formatDate(to)}`)}`,
      `Date,Description,Reference,Amount (${account.currency})`,
      ...rows.map((t) => [isoDay(t.date), cell(t.title), t.reference, (t.amount / 100).toFixed(2)].join(',')),
    ].join('\n');
  }
}
