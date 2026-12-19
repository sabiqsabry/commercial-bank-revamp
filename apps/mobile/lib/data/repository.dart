import 'package:flutter/foundation.dart';

import '../domain/models.dart';

/// Everything the UI needs from a bank. A real backend replaces only the
/// implementation of this class. Reads are served from a snapshot filled by
/// [load]; every mutation is asynchronous and notifies listeners on success.
abstract class BankingRepository extends ChangeNotifier {
  bool get isLoaded;
  Future<void> load();

  DateTime get now;
  User get user;

  Future<void> signIn(String username, String password);
  Future<void> verifyOtp(String code);
  Future<void> changePassword(String current, String next);

  List<Account> get accounts;
  Account account(String id);
  List<Txn> transactions({String? accountId});
  List<BankCard> get cards;
  BankCard card(String id);
  List<Payee> get payees;
  List<String> get banks;
  List<String> get purposes;
  List<Biller> get billers;
  Biller biller(String id);
  List<SavedBiller> get savedBillers;
  List<Scheduled> get scheduled;
  List<FixedDeposit> get fixedDeposits;
  List<Loan> get loans;
  List<LoanRow> loanSchedule(String loanId);
  List<AppNotification> get notifications;
  int get unreadCount;
  List<Device> get devices;
  List<Rate> get rates;
  Map<PaymentKind, int> get limits;
  Map<PaymentKind, int> get maxLimits;

  /// Amount already sent today for a kind of payment.
  int usedToday(PaymentKind kind);

  /// Fee, rail and arrival for a request. Pure; does not validate.
  Quote quote(PaymentRequest request);

  /// Null if the request may be submitted, otherwise a plain-language reason.
  String? validate(PaymentRequest request);

  Future<Receipt> submit(PaymentRequest request);

  Future<Payee> addPayee({required String name, required String nickname, required String bank, required String account});
  Future<void> addSavedBiller(String billerId, String nickname, String reference);
  Future<void> cancelScheduled(String id);

  Future<void> setCardFrozen(String cardId, bool frozen);
  Future<void> setCardLimit(String cardId, int dailyLimit);
  Future<void> blockCard(String cardId);

  /// Annual rate for a fixed deposit term in months.
  double fdRate(int months);
  int fdMinimum(int months);
  int fdMaturityValue(int principal, int months);
  Future<String> openFixedDeposit({required String fromAccountId, required int principal, required int months});

  Future<String> requestStatement({required String accountId, required String period, required String format});

  Future<void> markAllRead();
  Future<void> markRead(String id);
  Future<void> removeDevice(String id);
  Future<void> setLimit(PaymentKind kind, int amount);
}
