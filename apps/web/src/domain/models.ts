/** Plain domain models. Money is always integer minor units (cents). */
export type Currency = 'LKR' | 'USD';

export interface Account {
  id: string;
  type: 'savings' | 'current' | 'fcy';
  name: string;
  number: string;
  branch: string;
  currency: Currency;
  available: number;
  current: number;
  holds: number;
}

export interface Card {
  id: string;
  kind: 'debit' | 'credit';
  network: string;
  label: string;
  last4: string;
  holder: string;
  expiry: string;
  accountId?: string;
  frozen: boolean;
  blocked?: boolean;
  dailyLimit?: number;
  spentToday?: number;
  creditLimit?: number;
  outstanding?: number;
  minimumDue?: number;
  dueDate?: string;
}

export interface Transaction {
  id: string;
  reference: string;
  status: 'completed' | 'pending';
  accountId: string;
  date: string;
  title: string;
  counterparty: string;
  category: string;
  amount: number;
  method: string;
  note?: string;
  cardId?: string;
}

export interface Payee {
  id: string;
  name: string;
  nickname: string;
  bank: string;
  account: string;
  favourite: boolean;
}

export interface Biller {
  id: string;
  name: string;
  category: string;
  ref: string;
}

export interface SavedBiller {
  billerId: string;
  nickname: string;
  reference: string;
  due: number;
  dueDate: string;
}

export type Frequency = 'Weekly' | 'Monthly' | 'Quarterly';

export interface Scheduled {
  id: string;
  title: string;
  payeeId?: string;
  amount: number;
  frequency: Frequency | 'Once';
  next: string;
  accountId: string;
}

export interface FixedDeposit {
  id: string;
  label: string;
  principal: number;
  rate: number;
  opened: string;
  matures: string;
  interest: string;
}

export interface Loan {
  id: string;
  label: string;
  principal: number;
  outstanding: number;
  instalment: number;
  rate: number;
  nextDue: string;
  paid: number;
  term: number;
}

export interface Notification {
  id: string;
  title: string;
  body: string;
  date: string;
  read: boolean;
  kind: string;
}

export interface Device {
  id: string;
  name: string;
  lastUsed: string;
  current: boolean;
}

export interface Limits {
  ownAccounts: number;
  withinBank: number;
  otherBanks: number;
  bills: number;
  qr: number;
}

export interface Rate {
  code: string;
  buy: number;
  sell: number;
}

export interface User {
  firstName: string;
  fullName: string;
  initials: string;
  email: string;
  mobile: string;
  lastLogin: string;
}

export interface Snapshot {
  user: User;
  accounts: Account[];
  cards: Card[];
  transactions: Transaction[];
  payees: Payee[];
  banks: string[];
  purposes: string[];
  billers: Biller[];
  savedBillers: SavedBiller[];
  scheduled: Scheduled[];
  fixedDeposits: FixedDeposit[];
  loans: Loan[];
  notifications: Notification[];
  devices: Device[];
  limits: Limits;
  /** Bank maximums; a customer can only lower their own limits below these. */
  maxLimits: Limits;
  usedToday: Limits;
  fees: { cefts: number; slips: number; rtgs: number; note: string };
  rates: Rate[];
}
