// Deterministic, entirely fictional demo data. Money is in LKR cents. Run: node shared/generate-mock.mjs
import { writeFileSync } from 'node:fs';
let seed = 7;
const rnd = (a, b) => { seed = (seed * 16807) % 2147483647; return a + (seed % (b - a + 1)); };
const NOW = Date.parse('2026-12-19T09:30:00+05:30');
const day = 86400000;

const accounts = [
  { id: 'acc-sav', type: 'savings', name: 'Everyday Savings', number: '8000001234', branch: 'Demo Branch', currency: 'LKR', available: 48765250, current: 49064250, holds: 299000 },
  { id: 'acc-cur', type: 'current', name: 'Current Account', number: '1000005678', branch: 'Demo Branch', currency: 'LKR', available: 125430000, current: 125430000, holds: 0 },
  { id: 'acc-usd', type: 'fcy', name: 'USD Savings', number: '7000009012', branch: 'Demo Branch', currency: 'USD', available: 184050, current: 184050, holds: 0 },
];
const cards = [
  { id: 'card-debit', kind: 'debit', network: 'Visa', label: 'Debit Platinum', last4: '4821', holder: 'N D PERERA', expiry: '08/29', accountId: 'acc-sav', frozen: false, dailyLimit: 20000000, spentToday: 1245000 },
  { id: 'card-credit', kind: 'credit', network: 'Mastercard', label: 'World Credit', last4: '7304', holder: 'N D PERERA', expiry: '03/28', frozen: false, creditLimit: 75000000, outstanding: 13482000, minimumDue: 674100, dueDate: '2027-01-05' },
];
const merchants = [
  ['Keells Super', 'groceries', 250000, 1800000], ['Cargills Food City', 'groceries', 150000, 900000],
  ['PickMe', 'transport', 45000, 280000], ['Ceypetco Fuel', 'transport', 500000, 1500000],
  ['Uber Eats', 'dining', 120000, 650000], ['Barista Coffee', 'dining', 60000, 240000],
  ['Dialog Axiata', 'bills', 149000, 450000], ['Ceylon Electricity Board', 'bills', 480000, 1250000],
  ['Daraz', 'shopping', 200000, 2500000], ['Odel', 'shopping', 350000, 1900000],
  ['Spa Ceylon', 'health', 250000, 700000], ['Netflix', 'entertainment', 120000, 120000],
];
const transactions = [];
let n = 0;
const push = (o) => transactions.push({ id: `txn-${String(++n).padStart(4, '0')}`, reference: `DEMO${String(900000 + n * 37)}`, status: 'completed', ...o });
for (let d = 0; d < 180; d++) {
  const date = new Date(NOW - d * day - rnd(0, 8) * 3600000).toISOString();
  const dom = new Date(date).getUTCDate();
  if (dom === 25) push({ accountId: 'acc-sav', date, title: 'Salary', counterparty: 'Lanka Demo Technologies', category: 'income', amount: 38500000, method: 'CEFTS' });
  if (dom === 10) push({ accountId: 'acc-cur', date, title: 'Invoice settlement', counterparty: 'Sample Studio (Pvt) Ltd', category: 'income', amount: rnd(9000000, 24000000), method: 'SLIPS' });
  for (let i = rnd(0, 2); i > 0; i--) {
    const [title, category, lo, hi] = merchants[rnd(0, merchants.length - 1)];
    push({ accountId: 'acc-sav', date, title, counterparty: title, category, amount: -rnd(lo / 100, hi / 100) * 100, method: category === 'bills' ? 'Bill payment' : 'Debit card' });
  }
  if (rnd(0, 9) === 0) push({ accountId: 'acc-sav', date, title: 'ATM withdrawal', counterparty: 'ComBank ATM', category: 'cash', amount: -rnd(5, 40) * 100000, method: 'ATM' });
}

const data = {
  notice: 'UNOFFICIAL concept. Every name, number and amount here is fictional.',
  now: new Date(NOW).toISOString(),
  user: { firstName: 'Nethmi', fullName: 'Nethmi Dilrukshi Perera', initials: 'NP', email: 'nethmi.demo@example.com', mobile: '+94 70 000 0000', lastLogin: '2026-12-18T20:14:00+05:30', username: 'demo', password: 'demo1234', otp: '123456' },
  accounts, cards, transactions,
  payees: [
    { id: 'p1', name: 'Kasun Fernando', nickname: 'Kasun', bank: 'Commercial Bank', account: '8000004411', favourite: true },
    { id: 'p2', name: 'Amaya Jayasinghe', nickname: 'Amaya', bank: 'Hatton National Bank', account: '003020004512', favourite: true },
    { id: 'p3', name: 'Ruwan Silva', nickname: 'Landlord', bank: 'Sampath Bank', account: '100250007788', favourite: true },
    { id: 'p4', name: 'Tharindu Wickrama', nickname: 'Tharindu', bank: 'Nations Trust Bank', account: '200350009321', favourite: false },
    { id: 'p5', name: 'Dinithi Perera', nickname: 'Amma', bank: 'Bank of Ceylon', account: '0071234567', favourite: true },
  ],
  banks: ['Commercial Bank', 'Amana Bank', 'Bank of Ceylon', 'DFCC Bank', 'Hatton National Bank', 'National Development Bank', 'National Savings Bank', 'Nations Trust Bank', 'Pan Asia Bank', 'People\'s Bank', 'Sampath Bank', 'Seylan Bank', 'Union Bank'],
  purposes: ['Family support', 'Rent', 'Goods and services', 'Loan repayment', 'Education', 'Medical', 'Other'],
  billers: [
    { id: 'b1', name: 'Dialog Mobile', category: 'Telephone', ref: 'Mobile number' },
    { id: 'b2', name: 'SLT-Mobitel', category: 'Telephone', ref: 'Account number' },
    { id: 'b3', name: 'Ceylon Electricity Board', category: 'Electricity', ref: 'Account number' },
    { id: 'b4', name: 'LECO', category: 'Electricity', ref: 'Account number' },
    { id: 'b5', name: 'National Water Board', category: 'Water', ref: 'Account number' },
    { id: 'b6', name: 'Ceylinco Insurance', category: 'Insurance', ref: 'Policy number' },
    { id: 'b7', name: 'Sri Lanka Insurance', category: 'Insurance', ref: 'Policy number' },
    { id: 'b8', name: 'Inland Revenue', category: 'Government', ref: 'TIN' },
  ],
  savedBillers: [
    { billerId: 'b1', nickname: 'My phone', reference: '0700000000', due: 289000, dueDate: '2026-12-24' },
    { billerId: 'b3', nickname: 'Home power', reference: '4400112233', due: 842000, dueDate: '2026-12-22' },
    { billerId: 'b5', nickname: 'Home water', reference: '11/22/333/444', due: 196000, dueDate: '2026-12-30' },
  ],
  scheduled: [
    { id: 's1', title: 'Rent', payeeId: 'p3', amount: 6500000, frequency: 'Monthly', next: '2027-01-01', accountId: 'acc-sav' },
    { id: 's2', title: 'Family support', payeeId: 'p5', amount: 2500000, frequency: 'Monthly', next: '2026-12-28', accountId: 'acc-sav' },
  ],
  fixedDeposits: [
    { id: 'fd1', label: '12 month deposit', principal: 100000000, rate: 9.5, opened: '2026-04-02', matures: '2027-04-02', interest: 'At maturity' },
    { id: 'fd2', label: '3 month deposit', principal: 25000000, rate: 8.25, opened: '2026-11-11', matures: '2027-02-11', interest: 'At maturity' },
  ],
  loans: [ { id: 'ln1', label: 'Personal loan', principal: 150000000, outstanding: 98240000, instalment: 3342000, rate: 14.5, nextDue: '2027-01-02', paid: 22, term: 60 } ],
  notifications: [
    { id: 'n1', title: 'Electricity bill due in 3 days', body: 'LKR 8,420.00 for Home power.', date: '2026-12-19T08:00:00+05:30', read: false, kind: 'bill' },
    { id: 'n2', title: 'New sign-in on this device', body: 'If this was not you, block access from Security.', date: '2026-12-18T20:14:00+05:30', read: false, kind: 'security' },
    { id: 'n3', title: 'Salary received', body: 'LKR 385,000.00 credited to Everyday Savings.', date: '2026-11-25T07:05:00+05:30', read: true, kind: 'money' },
  ],
  devices: [
    { id: 'd1', name: 'iPhone 18 Pro', lastUsed: '2026-12-19T09:30:00+05:30', current: true },
    { id: 'd2', name: 'Chrome on MacBook', lastUsed: '2026-12-18T20:14:00+05:30', current: false },
    { id: 'd3', name: 'Galaxy S24', lastUsed: '2026-08-02T11:00:00+05:30', current: false },
  ],
  limits: { ownAccounts: 500000000, withinBank: 100000000, otherBanks: 50000000, bills: 25000000, qr: 10000000 },
  fees: { note: 'Illustrative. Confirm against the current tariff.', cefts: 2500, slips: 2500, rtgs: 40000 },
  rates: [ { code: 'USD', buy: 296.5, sell: 304.25 }, { code: 'GBP', buy: 371.2, sell: 384.9 }, { code: 'EUR', buy: 322.8, sell: 335.6 }, { code: 'AED', buy: 80.1, sell: 83.4 } ],
};
writeFileSync(new URL('./mock-data.json', import.meta.url), JSON.stringify(data, null, 1));
console.log(transactions.length, 'transactions');
