/// Plain domain models. No UI and no I/O.
library;

DateTime _date(String s) => DateTime.parse(s).toUtc();

class User {
  const User({
    required this.firstName,
    required this.fullName,
    required this.initials,
    required this.email,
    required this.mobile,
    required this.lastLogin,
  });
  final String firstName, fullName, initials, email, mobile;
  final DateTime lastLogin;

  factory User.fromJson(Map<String, dynamic> j) => User(
        firstName: j['firstName'],
        fullName: j['fullName'],
        initials: j['initials'],
        email: j['email'],
        mobile: j['mobile'],
        lastLogin: _date(j['lastLogin']),
      );
}

enum AccountType { savings, current, fcy }

class Account {
  Account({
    required this.id,
    required this.type,
    required this.name,
    required this.number,
    required this.branch,
    required this.currency,
    required this.available,
    required this.current,
    required this.holds,
  });
  final String id, name, number, branch, currency;
  final AccountType type;
  int available, current, holds;

  String get typeLabel => switch (type) {
        AccountType.savings => 'Savings account',
        AccountType.current => 'Current account',
        AccountType.fcy => 'Foreign currency savings',
      };

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: j['id'],
        type: AccountType.values.byName(j['type']),
        name: j['name'],
        number: j['number'],
        branch: j['branch'],
        currency: j['currency'],
        available: j['available'],
        current: j['current'],
        holds: j['holds'],
      );
}

enum CardKind { debit, credit }

class BankCard {
  BankCard({
    required this.id,
    required this.kind,
    required this.network,
    required this.label,
    required this.last4,
    required this.holder,
    required this.expiry,
    this.accountId,
    this.frozen = false,
    this.blocked = false,
    this.dailyLimit = 0,
    this.spentToday = 0,
    this.creditLimit = 0,
    this.outstanding = 0,
    this.minimumDue = 0,
    this.dueDate,
  });
  final String id, network, label, last4, holder, expiry;
  final CardKind kind;
  final String? accountId;
  bool frozen, blocked;
  int dailyLimit, spentToday, creditLimit, outstanding, minimumDue;
  DateTime? dueDate;

  bool get isCredit => kind == CardKind.credit;

  factory BankCard.fromJson(Map<String, dynamic> j) => BankCard(
        id: j['id'],
        kind: CardKind.values.byName(j['kind']),
        network: j['network'],
        label: j['label'],
        last4: j['last4'],
        holder: j['holder'],
        expiry: j['expiry'],
        accountId: j['accountId'],
        frozen: j['frozen'] ?? false,
        dailyLimit: j['dailyLimit'] ?? 0,
        spentToday: j['spentToday'] ?? 0,
        creditLimit: j['creditLimit'] ?? 0,
        outstanding: j['outstanding'] ?? 0,
        minimumDue: j['minimumDue'] ?? 0,
        dueDate: j['dueDate'] == null ? null : _date('${j['dueDate']}T12:00:00Z'),
      );
}

class Txn {
  const Txn({
    required this.id,
    required this.reference,
    required this.accountId,
    required this.date,
    required this.title,
    required this.counterparty,
    required this.category,
    required this.amount,
    required this.method,
    this.status = 'completed',
    this.fee = 0,
    this.note,
  });
  final String id, reference, accountId, title, counterparty, category, method, status;
  final DateTime date;
  final int amount, fee;
  final String? note;

  bool get isCredit => amount > 0;

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
        id: j['id'],
        reference: j['reference'],
        accountId: j['accountId'],
        date: _date(j['date']),
        title: j['title'],
        counterparty: j['counterparty'],
        category: j['category'],
        amount: j['amount'],
        method: j['method'],
        status: j['status'] ?? 'completed',
      );
}

class Payee {
  const Payee({
    required this.id,
    required this.name,
    required this.nickname,
    required this.bank,
    required this.account,
    this.favourite = false,
  });
  final String id, name, nickname, bank, account;
  final bool favourite;
  bool get isComBank => bank == 'Commercial Bank';

  factory Payee.fromJson(Map<String, dynamic> j) => Payee(
        id: j['id'],
        name: j['name'],
        nickname: j['nickname'],
        bank: j['bank'],
        account: j['account'],
        favourite: j['favourite'] ?? false,
      );
}

class Biller {
  const Biller(this.id, this.name, this.category, this.refLabel);
  final String id, name, category, refLabel;
  factory Biller.fromJson(Map<String, dynamic> j) =>
      Biller(j['id'], j['name'], j['category'], j['ref']);
}

class SavedBiller {
  SavedBiller({
    required this.billerId,
    required this.nickname,
    required this.reference,
    required this.due,
    this.dueDate,
  });
  final String billerId, nickname, reference;
  int due;
  DateTime? dueDate;

  factory SavedBiller.fromJson(Map<String, dynamic> j) => SavedBiller(
        billerId: j['billerId'],
        nickname: j['nickname'],
        reference: j['reference'],
        due: j['due'],
        dueDate: j['dueDate'] == null ? null : _date('${j['dueDate']}T12:00:00Z'),
      );
}

class Scheduled {
  const Scheduled({
    required this.id,
    required this.title,
    required this.toLabel,
    required this.amount,
    required this.frequency,
    required this.next,
    required this.accountId,
  });
  final String id, title, toLabel, frequency, accountId;
  final int amount;
  final DateTime next;
}

class FixedDeposit {
  const FixedDeposit({
    required this.id,
    required this.label,
    required this.principal,
    required this.rate,
    required this.opened,
    required this.matures,
    required this.interest,
  });
  final String id, label, interest;
  final int principal;
  final double rate;
  final DateTime opened, matures;

  factory FixedDeposit.fromJson(Map<String, dynamic> j) => FixedDeposit(
        id: j['id'],
        label: j['label'],
        principal: j['principal'],
        rate: (j['rate'] as num).toDouble(),
        opened: _date('${j['opened']}T12:00:00Z'),
        matures: _date('${j['matures']}T12:00:00Z'),
        interest: j['interest'],
      );
}

class Loan {
  const Loan({
    required this.id,
    required this.label,
    required this.principal,
    required this.outstanding,
    required this.instalment,
    required this.rate,
    required this.nextDue,
    required this.paid,
    required this.term,
  });
  final String id, label;
  final int principal, outstanding, instalment, paid, term;
  final double rate;
  final DateTime nextDue;

  factory Loan.fromJson(Map<String, dynamic> j) => Loan(
        id: j['id'],
        label: j['label'],
        principal: j['principal'],
        outstanding: j['outstanding'],
        instalment: j['instalment'],
        rate: (j['rate'] as num).toDouble(),
        nextDue: _date('${j['nextDue']}T12:00:00Z'),
        paid: j['paid'],
        term: j['term'],
      );
}

class LoanRow {
  const LoanRow(this.number, this.date, this.payment, this.principal, this.interest, this.balance);
  final int number, payment, principal, interest, balance;
  final DateTime date;
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    required this.kind,
    this.read = false,
  });
  final String id, title, body, kind;
  final DateTime date;
  bool read;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: j['id'],
        title: j['title'],
        body: j['body'],
        date: _date(j['date']),
        kind: j['kind'],
        read: j['read'] ?? false,
      );
}

class Device {
  const Device(this.id, this.name, this.lastUsed, this.current);
  final String id, name;
  final DateTime lastUsed;
  final bool current;
  factory Device.fromJson(Map<String, dynamic> j) =>
      Device(j['id'], j['name'], _date(j['lastUsed']), j['current'] ?? false);
}

class Rate {
  const Rate(this.code, this.buy, this.sell);
  final String code;
  final double buy, sell;
  factory Rate.fromJson(Map<String, dynamic> j) => Rate(
      j['code'], (j['buy'] as num).toDouble(), (j['sell'] as num).toDouble());
}

// ---------------------------------------------------------------- Payments

enum PaymentKind { own, withinBank, otherBank, bill, qr, card }

enum Rail { internal, cefts, slips, rtgs }

enum Frequency { once, weekly, monthly }

extension RailLabel on Rail {
  String get label => switch (this) {
        Rail.internal => 'Within ComBank',
        Rail.cefts => 'CEFTS',
        Rail.slips => 'SLIPS',
        Rail.rtgs => 'RTGS',
      };
}

extension FrequencyLabel on Frequency {
  String get label => switch (this) {
        Frequency.once => 'One time',
        Frequency.weekly => 'Weekly',
        Frequency.monthly => 'Monthly',
      };
}

class PaymentRequest {
  const PaymentRequest({
    required this.requestId,
    required this.kind,
    required this.fromAccountId,
    required this.toName,
    required this.toDetail,
    required this.amount,
    this.toAccountId,
    this.cardId,
    this.billerId,
    this.rail = Rail.internal,
    this.date,
    this.frequency = Frequency.once,
    this.purpose,
    this.note,
  });

  /// Makes submission idempotent: resubmitting returns the first result.
  final String requestId;
  final PaymentKind kind;
  final String fromAccountId, toName, toDetail;
  final String? toAccountId, cardId, billerId, purpose, note;
  final int amount;
  final Rail rail;

  /// Null means "now".
  final DateTime? date;
  final Frequency frequency;

  PaymentRequest copyWith({Rail? rail, String? requestId}) => PaymentRequest(
        requestId: requestId ?? this.requestId,
        kind: kind,
        fromAccountId: fromAccountId,
        toName: toName,
        toDetail: toDetail,
        amount: amount,
        toAccountId: toAccountId,
        cardId: cardId,
        billerId: billerId,
        rail: rail ?? this.rail,
        date: date,
        frequency: frequency,
        purpose: purpose,
        note: note,
      );
}

class Quote {
  const Quote(this.rail, this.fee, this.total, this.arrival);
  final Rail rail;
  final int fee, total;
  final String arrival;
}

class Receipt {
  const Receipt({
    required this.reference,
    required this.request,
    required this.quote,
    required this.createdAt,
    required this.scheduled,
  });
  final String reference;
  final PaymentRequest request;
  final Quote quote;
  final DateTime createdAt;
  final bool scheduled;
}

class BankingException implements Exception {
  const BankingException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The request may or may not have reached the bank. Never retry blindly.
class OutcomeUnknownException extends BankingException {
  const OutcomeUnknownException()
      : super('We could not confirm the result. Check your transaction history before trying again.');
}
