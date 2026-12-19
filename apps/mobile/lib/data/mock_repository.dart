import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../domain/dates.dart';
import '../domain/money.dart';
import '../domain/models.dart';
import 'repository.dart';

/// In-memory bank built from the shared mock data. State resets on restart.
class MockBankingRepository extends BankingRepository {
  MockBankingRepository({this.latency = const Duration(milliseconds: 650), this.source});

  /// Simulated network delay, zero in unit tests.
  final Duration latency;

  /// Raw JSON, for tests. Defaults to the bundled asset.
  final String? source;

  static const _fdRates = {1: 7.5, 3: 8.25, 6: 8.75, 12: 9.5, 24: 10.25};

  bool _loaded = false;
  late Map<String, dynamic> _raw;
  late DateTime _now;
  late User _user;
  late List<Account> _accounts;
  late List<BankCard> _cards;
  late List<Txn> _txns;
  late List<Payee> _payees;
  late List<String> _banks, _purposes;
  late List<Biller> _billers;
  late List<SavedBiller> _savedBillers;
  late List<Scheduled> _scheduled;
  late List<FixedDeposit> _fds;
  late List<Loan> _loans;
  late List<AppNotification> _notes;
  late List<Device> _devices;
  late List<Rate> _rates;
  late Map<PaymentKind, int> _limits;
  late int _ceftsFee, _slipsFee, _rtgsFee;
  String _password = '';
  int _sequence = 0;
  final Map<String, Receipt> _receipts = {};

  Future<void> _wait([double factor = 1]) =>
      latency == Duration.zero ? Future.value() : Future.delayed(latency * factor);

  @override
  bool get isLoaded => _loaded;

  Future<void>? _loading;

  /// Safe to call repeatedly and concurrently; a failed load can be retried.
  @override
  Future<void> load() => _loaded ? Future.value() : (_loading ??= _load().whenComplete(() => _loading = null));

  Future<void> _load() async {
    final text = source ?? await rootBundle.loadString('assets/shared/mock-data.json');
    await _wait();
    _raw = jsonDecode(text) as Map<String, dynamic>;
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        (_raw[key] as List).map((e) => f(e as Map<String, dynamic>)).toList();

    _now = DateTime.parse(_raw['now']).toUtc();
    _user = User.fromJson(_raw['user']);
    _password = _raw['user']['password'];
    _accounts = list('accounts', Account.fromJson);
    _cards = list('cards', BankCard.fromJson);
    _txns = list('transactions', Txn.fromJson)..sort((a, b) => b.date.compareTo(a.date));
    _payees = list('payees', Payee.fromJson);
    _banks = List<String>.from(_raw['banks']);
    _purposes = List<String>.from(_raw['purposes']);
    _billers = list('billers', Biller.fromJson);
    _savedBillers = list('savedBillers', SavedBiller.fromJson);
    _scheduled = list('scheduled', (j) {
      final payee = _payees.firstWhere((p) => p.id == j['payeeId']);
      return Scheduled(
        id: j['id'],
        title: j['title'],
        toLabel: payee.name,
        amount: j['amount'],
        frequency: j['frequency'],
        next: DateTime.parse('${j['next']}T12:00:00Z'),
        accountId: j['accountId'],
      );
    });
    _fds = list('fixedDeposits', FixedDeposit.fromJson);
    _loans = list('loans', Loan.fromJson);
    _notes = list('notifications', AppNotification.fromJson);
    _devices = list('devices', Device.fromJson);
    _rates = list('rates', Rate.fromJson);
    final lim = _raw['limits'] as Map<String, dynamic>;
    _limits = {
      PaymentKind.own: lim['ownAccounts'],
      PaymentKind.withinBank: lim['withinBank'],
      PaymentKind.otherBank: lim['otherBanks'],
      PaymentKind.bill: lim['bills'],
      PaymentKind.qr: lim['qr'],
    };
    final fees = _raw['fees'] as Map<String, dynamic>;
    _ceftsFee = fees['cefts'];
    _slipsFee = fees['slips'];
    _rtgsFee = fees['rtgs'];
    _loaded = true;
    notifyListeners();
  }

  // ------------------------------------------------------------ Session
  @override
  DateTime get now => _now;
  @override
  User get user => _user;

  @override
  Future<void> signIn(String username, String password) async {
    await load();
    await _wait();
    if (username.trim().toLowerCase() != _raw['user']['username'] || password != _password) {
      throw const BankingException('That username and password do not match. Check them and try again.');
    }
  }

  @override
  Future<void> verifyOtp(String code) async {
    await load();
    await _wait();
    if (code != _raw['user']['otp']) {
      throw const BankingException('That code is not correct. Check the message and try again.');
    }
  }

  @override
  Future<void> changePassword(String current, String next) async {
    await _wait();
    if (current != _password) throw const BankingException('Your current password is not correct.');
    if (next.length < 8 || !next.contains(RegExp(r'\d')) || !next.contains(RegExp('[A-Za-z]'))) {
      throw const BankingException('Use at least 8 characters with a letter and a number.');
    }
    if (next == current) throw const BankingException('Choose a password you are not using now.');
    _password = next;
    notifyListeners();
  }

  // ------------------------------------------------------------ Reads
  @override
  List<Account> get accounts => List.unmodifiable(_accounts);
  @override
  Account account(String id) => _accounts.firstWhere((a) => a.id == id);
  @override
  List<Txn> transactions({String? accountId}) =>
      _txns.where((t) => accountId == null || t.accountId == accountId).toList();
  @override
  List<BankCard> get cards => List.unmodifiable(_cards);
  @override
  BankCard card(String id) => _cards.firstWhere((c) => c.id == id);
  @override
  List<Payee> get payees => List.unmodifiable(_payees);
  @override
  List<String> get banks => _banks;
  @override
  List<String> get purposes => _purposes;
  @override
  List<Biller> get billers => _billers;
  @override
  Biller biller(String id) => _billers.firstWhere((b) => b.id == id);
  @override
  List<SavedBiller> get savedBillers => List.unmodifiable(_savedBillers);
  @override
  List<Scheduled> get scheduled => [..._scheduled]..sort((a, b) => a.next.compareTo(b.next));
  @override
  List<FixedDeposit> get fixedDeposits => List.unmodifiable(_fds);
  @override
  List<Loan> get loans => List.unmodifiable(_loans);
  @override
  List<AppNotification> get notifications => [..._notes]..sort((a, b) => b.date.compareTo(a.date));
  @override
  int get unreadCount => _notes.where((n) => !n.read).length;
  @override
  List<Device> get devices => List.unmodifiable(_devices);
  @override
  List<Rate> get rates => _rates;
  @override
  Map<PaymentKind, int> get limits => Map.unmodifiable(_limits);
  @override
  Map<PaymentKind, int> get maxLimits => const {
        PaymentKind.own: 1000000000,
        PaymentKind.withinBank: 1000000000,
        PaymentKind.otherBank: 1000000000,
        PaymentKind.bill: 100000000,
        PaymentKind.qr: 50000000,
      };

  @override
  List<LoanRow> loanSchedule(String loanId) {
    final loan = _loans.firstWhere((l) => l.id == loanId);
    final rows = <LoanRow>[];
    var balance = loan.outstanding;
    for (var n = loan.paid + 1; balance > 0 && n <= loan.term; n++) {
      final interest = (balance * loan.rate / 1200).round();
      var principal = loan.instalment - interest;
      if (principal > balance || n == loan.term) principal = balance;
      balance -= principal;
      rows.add(LoanRow(n, addMonths(loan.nextDue, n - loan.paid - 1), principal + interest, principal, interest, balance));
    }
    return rows;
  }

  // ------------------------------------------------------------ Payments
  @override
  int usedToday(PaymentKind kind) => _usage[kind] ?? 0;
  final Map<PaymentKind, int> _usage = {};

  @override
  Quote quote(PaymentRequest r) {
    final rail = r.kind == PaymentKind.otherBank
        ? (r.rail == Rail.internal ? Rail.cefts : r.rail)
        : Rail.internal;
    final fee = switch (rail) {
      Rail.internal => 0,
      Rail.cefts => _ceftsFee,
      Rail.slips => _slipsFee,
      Rail.rtgs => _rtgsFee,
    };
    final local = toColombo(r.date ?? _now);
    final arrival = switch (rail) {
      Rail.internal || Rail.cefts => 'Within a few seconds',
      Rail.slips => 'Next working day',
      Rail.rtgs => local.hour < 10 && local.weekday <= 5 ? 'Today' : 'Next working day',
    };
    return Quote(rail, fee, r.amount + fee, r.date == null ? arrival : '$arrival from ${formatDate(r.date!)}');
  }

  @override
  String? validate(PaymentRequest r) {
    final from = account(r.fromAccountId);
    if (r.amount <= 0) return 'Enter an amount greater than zero.';
    if (from.currency != 'LKR') return 'Payments can only be made from a rupee account.';
    if (r.kind == PaymentKind.own) {
      if (r.toAccountId == null) return 'Choose the account to pay into.';
      if (r.toAccountId == r.fromAccountId) return 'Choose two different accounts.';
      if (account(r.toAccountId!).currency != from.currency) {
        return 'Both accounts need the same currency.';
      }
    }
    if (r.kind == PaymentKind.card) {
      final card = this.card(r.cardId!);
      if (r.amount > card.outstanding) {
        return 'That is more than the ${formatMoney(card.outstanding)} owed on this card.';
      }
    }
    final q = quote(r);
    if (q.rail == Rail.cefts && r.amount > 500000000) {
      return 'CEFTS takes up to LKR 5,000,000.00 at a time. Choose RTGS.';
    }
    final scheduled = r.date != null && daysUntil(r.date!, _now) > 0;
    // A scheduled payment is checked for funds on the day it runs.
    if (!scheduled && q.total > from.available) {
      return 'Not enough money. ${from.name} has ${formatMoney(from.available)} available'
          '${q.fee > 0 ? ' and this needs ${formatMoney(q.total)} including the fee' : ''}.';
    }
    final limit = _limits[r.kind];
    if (limit != null) {
      final left = limit - (scheduled ? 0 : usedToday(r.kind));
      if (r.amount > left) {
        return 'This is over your daily limit. You can send ${formatMoney(left < 0 ? 0 : left)} '
            'more today. Change limits in Settings.';
      }
    }
    return null;
  }

  String _reference(String prefix) =>
      '$prefix${toColombo(_now).year}${(++_sequence).toString().padLeft(5, '0')}';

  @override
  Future<Receipt> submit(PaymentRequest r) async {
    final done = _receipts[r.requestId];
    if (done != null) return done;
    await _wait(1.6);
    // Re-check after the wait: a concurrent duplicate may have finished.
    final again = _receipts[r.requestId];
    if (again != null) return again;
    final error = validate(r);
    if (error != null) throw BankingException(error);

    final q = quote(r);
    final reference = _reference('CB');
    final later = r.date != null && daysUntil(r.date!, _now) > 0;
    final scheduled = later || r.frequency != Frequency.once;

    if (!later) _post(r, q, reference);
    if (scheduled) {
      var next = r.date ?? _now;
      if (!later) {
        next = r.frequency == Frequency.weekly ? next.add(const Duration(days: 7)) : addMonths(next, 1);
      }
      _scheduled.add(Scheduled(
        id: 'sch-$reference',
        title: r.note?.isNotEmpty == true ? r.note! : r.toName,
        toLabel: r.toName,
        amount: r.amount,
        frequency: r.frequency.label,
        next: next,
        accountId: r.fromAccountId,
      ));
    }
    final receipt = Receipt(reference: reference, request: r, quote: q, createdAt: _now, scheduled: later);
    _receipts[r.requestId] = receipt;
    notifyListeners();
    // Demo hook, as on the web: a note of "timeout" shows the unknown-result
    // screen after the money has moved.
    if (r.note?.trim().toLowerCase() == 'timeout') throw const OutcomeUnknownException();
    return receipt;
  }

  void _post(PaymentRequest r, Quote q, String reference) {
    final from = account(r.fromAccountId);
    from.available -= q.total;
    from.current -= q.total;
    _usage[r.kind] = usedToday(r.kind) + r.amount;

    Txn txn(String id, String accountId, int amount, String title, String category, {int fee = 0}) => Txn(
          id: id,
          reference: reference,
          accountId: accountId,
          date: _now,
          title: title,
          counterparty: title,
          category: category,
          amount: amount,
          fee: fee,
          method: r.kind == PaymentKind.bill
              ? 'Bill payment'
              : r.kind == PaymentKind.qr
                  ? 'QR payment'
                  : q.rail.label,
          note: r.note,
        );

    final category = switch (r.kind) {
      PaymentKind.own || PaymentKind.card => 'transfer',
      PaymentKind.bill => 'bills',
      PaymentKind.qr => 'dining',
      _ => 'transfer-out',
    };
    _txns.insert(0, txn('new-$reference', from.id, -q.total, r.toName, category, fee: q.fee));

    if (r.kind == PaymentKind.own) {
      final to = account(r.toAccountId!);
      to.available += r.amount;
      to.current += r.amount;
      _txns.insert(0, txn('in-$reference', to.id, r.amount, from.name, 'transfer'));
    }
    if (r.kind == PaymentKind.card) {
      final c = card(r.cardId!);
      c.outstanding -= r.amount;
      c.minimumDue = c.minimumDue > r.amount ? c.minimumDue - r.amount : 0;
    }
    if (r.kind == PaymentKind.bill) {
      for (final s in _savedBillers) {
        if (s.billerId == r.billerId && s.reference == r.toDetail) {
          s.due = s.due > r.amount ? s.due - r.amount : 0;
        }
      }
    }
  }

  // ------------------------------------------------------------ Payees, billers
  @override
  Future<Payee> addPayee({required String name, required String nickname, required String bank, required String account}) async {
    await _wait();
    if (name.trim().length < 2) throw const BankingException('Enter the account holder’s name.');
    if (!RegExp(r'^\d{6,16}$').hasMatch(account)) {
      throw const BankingException('Account numbers are 6 to 16 digits.');
    }
    if (_payees.any((p) => p.account == account && p.bank == bank)) {
      throw const BankingException('You have already saved this account.');
    }
    final payee = Payee(
      id: 'p-${_payees.length + 1}-$account',
      name: name.trim(),
      nickname: nickname.trim().isEmpty ? name.trim().split(' ').first : nickname.trim(),
      bank: bank,
      account: account,
    );
    _payees.add(payee);
    notifyListeners();
    return payee;
  }

  @override
  Future<void> addSavedBiller(String billerId, String nickname, String reference) async {
    await _wait();
    if (reference.trim().length < 4) throw const BankingException('Enter the full reference number.');
    _savedBillers.add(SavedBiller(
      billerId: billerId,
      nickname: nickname.trim().isEmpty ? biller(billerId).name : nickname.trim(),
      reference: reference.trim(),
      due: 0,
    ));
    notifyListeners();
  }

  @override
  Future<void> cancelScheduled(String id) async {
    await _wait();
    _scheduled.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  // ------------------------------------------------------------ Cards
  @override
  Future<void> setCardFrozen(String cardId, bool frozen) async {
    await _wait();
    final c = card(cardId);
    if (c.blocked) throw const BankingException('This card is blocked and cannot be changed.');
    c.frozen = frozen;
    notifyListeners();
  }

  @override
  Future<void> setCardLimit(String cardId, int dailyLimit) async {
    await _wait();
    final c = card(cardId);
    if (c.blocked) throw const BankingException('This card is blocked and cannot be changed.');
    if (dailyLimit < 0 || dailyLimit > 50000000) {
      throw const BankingException('Choose a limit up to LKR 500,000.00.');
    }
    c.dailyLimit = dailyLimit;
    notifyListeners();
  }

  @override
  Future<void> blockCard(String cardId) async {
    await _wait();
    card(cardId)
      ..blocked = true
      ..frozen = true;
    notifyListeners();
  }

  // ------------------------------------------------------------ Deposits, statements
  @override
  double fdRate(int months) => _fdRates[months]!;

  @override
  int fdMinimum(int months) => months >= 24 ? 10000000 : (months >= 12 ? 1000000 : 2500000);

  @override
  int fdMaturityValue(int principal, int months) =>
      principal + (principal * fdRate(months) * months / 1200).round();

  @override
  Future<String> openFixedDeposit({required String fromAccountId, required int principal, required int months}) async {
    await _wait(1.4);
    final from = account(fromAccountId);
    if (from.currency != 'LKR') throw const BankingException('Open a rupee deposit from a rupee account.');
    if (principal < fdMinimum(months)) {
      throw BankingException('The minimum for this term is ${formatMoney(fdMinimum(months))}.');
    }
    if (principal > from.available) {
      throw BankingException('Not enough money. ${from.name} has ${formatMoney(from.available)} available.');
    }
    final reference = _reference('FD');
    from.available -= principal;
    from.current -= principal;
    _fds.add(FixedDeposit(
      id: reference,
      label: '$months month deposit',
      principal: principal,
      rate: fdRate(months),
      opened: _now,
      matures: addMonths(_now, months),
      interest: 'At maturity',
    ));
    _txns.insert(0, Txn(
      id: 'new-$reference', reference: reference, accountId: from.id, date: _now,
      title: 'Fixed deposit', counterparty: 'Fixed deposit', category: 'transfer',
      amount: -principal, method: 'Within ComBank',
    ));
    notifyListeners();
    return reference;
  }

  @override
  Future<String> requestStatement({required String accountId, required String period, required String format}) async {
    await _wait();
    return _reference('ST');
  }

  // ------------------------------------------------------------ Settings
  @override
  Future<void> markAllRead() async {
    for (final n in _notes) {
      n.read = true;
    }
    notifyListeners();
  }

  @override
  Future<void> markRead(String id) async {
    _notes.firstWhere((n) => n.id == id).read = true;
    notifyListeners();
  }

  @override
  Future<void> removeDevice(String id) async {
    await _wait();
    if (_devices.any((d) => d.id == id && d.current)) {
      throw const BankingException('You cannot remove the device you are using.');
    }
    _devices.removeWhere((d) => d.id == id);
    notifyListeners();
  }

  @override
  Future<void> setLimit(PaymentKind kind, int amount) async {
    await _wait();
    if (amount < 0 || amount > maxLimits[kind]!) {
      throw BankingException('Choose up to ${formatMoney(maxLimits[kind]!)}.');
    }
    _limits[kind] = amount;
    notifyListeners();
  }
}
