import type { Limits, Payee, SavedBiller, Snapshot, Frequency } from '../domain/models';
import type { PaymentKind, Rail } from '../domain/rules';

export type When = { type: 'now' } | { type: 'later'; date: string } | { type: 'repeat'; date: string; frequency: Frequency };

export interface PaymentRequest {
  /** Generated once per review screen; a repeat of the same key never moves money twice. */
  idempotencyKey: string;
  kind: PaymentKind;
  fromAccountId: string;
  amount: number;
  recipientName: string;
  recipientBank?: string;
  recipientAccount?: string;
  toAccountId?: string;
  cardId?: string;
  rail?: Rail;
  purpose?: string;
  note?: string;
  when: When;
  fd?: { months: number; interest: string; maturity: string };
  /** The one-time code, or SIMULATED_BIOMETRIC when approved on the (pretend) sensor. */
  otp: string;
}

/** Demo stand-in for a device-signed approval. A real backend verifies a signature here. */
export const SIMULATED_BIOMETRIC = 'simulated-biometric';

export interface Receipt {
  reference: string;
  status: 'completed' | 'scheduled';
  date: string;
  amount: number;
  fee: number;
  fromName: string;
  request: Omit<PaymentRequest, 'otp'>;
}

export class BankingError extends Error {}
/** The request may or may not have gone through. Never invite a blind retry. */
export class UnknownOutcomeError extends Error {}

export interface BankingRepository {
  now(): Date;
  getSnapshot(): Snapshot;
  subscribe(listener: () => void): () => void;

  signIn(username: string, password: string): Promise<void>;
  verifyOtp(code: string): Promise<void>;
  changePassword(current: string, next: string, otp: string): Promise<void>;

  submitPayment(request: PaymentRequest): Promise<Receipt>;
  addPayee(payee: Omit<Payee, 'id'>): Promise<Payee>;
  removePayee(id: string): Promise<void>;
  addSavedBiller(biller: Omit<SavedBiller, 'due' | 'dueDate'>): Promise<void>;
  cancelScheduled(id: string): Promise<void>;

  setCardFrozen(id: string, frozen: boolean): Promise<void>;
  setCardLimit(id: string, limit: number): Promise<void>;
  blockCard(id: string): Promise<void>;

  setLimits(limits: Limits, otp: string): Promise<void>;
  removeDevice(id: string): Promise<void>;
  markNotificationsRead(ids: string[]): void;
  requestStatement(accountId: string, from: string, to: string): Promise<string>;
}
