import 'package:combank_refresh/data/mock_repository.dart';
import 'package:combank_refresh/domain/models.dart';
import 'package:combank_refresh/features/insights/insights_page.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  late MockBankingRepository repo;
  setUp(() async {
    repo = testRepo();
    await repo.load();
  });

  PaymentRequest pay({
    String id = 'r1',
    PaymentKind kind = PaymentKind.otherBank,
    String from = 'acc-sav',
    String? to,
    String? card,
    int amount = 500000,
    Rail rail = Rail.cefts,
    DateTime? date,
    Frequency frequency = Frequency.once,
  }) =>
      PaymentRequest(
        requestId: id,
        kind: kind,
        fromAccountId: from,
        toAccountId: to,
        cardId: card,
        toName: 'Amaya Jayasinghe',
        toDetail: 'Hatton National Bank · 003020004512',
        amount: amount,
        rail: rail,
        date: date,
        frequency: frequency,
      );

  test('a transfer updates balance and history, including the fee', () async {
    final before = repo.account('acc-sav').available;
    final count = repo.transactions().length;
    final receipt = await repo.submit(pay());
    expect(receipt.quote.fee, 2500);
    expect(repo.account('acc-sav').available, before - 502500);
    expect(repo.transactions().length, count + 1);
    expect(repo.transactions().first.amount, -502500);
    expect(repo.transactions().first.reference, receipt.reference);
  });

  test('an own-account transfer moves money both ways', () async {
    final sav = repo.account('acc-sav').available, cur = repo.account('acc-cur').available;
    await repo.submit(pay(kind: PaymentKind.own, to: 'acc-cur'));
    expect(repo.account('acc-sav').available, sav - 500000);
    expect(repo.account('acc-cur').available, cur + 500000);
  });

  test('resubmitting the same request does not pay twice', () async {
    final before = repo.account('acc-sav').available;
    final a = await repo.submit(pay());
    final b = await repo.submit(pay());
    expect(b.reference, a.reference);
    expect(repo.account('acc-sav').available, before - 502500);
  });

  test('concurrent duplicates post once', () async {
    final slow = MockBankingRepository(latency: const Duration(milliseconds: 5), source: mockJson());
    await slow.load();
    final before = slow.account('acc-sav').available;
    final results = await Future.wait([slow.submit(pay()), slow.submit(pay())]);
    expect(results[0].reference, results[1].reference);
    expect(slow.account('acc-sav').available, before - 502500);
  });

  test('insufficient funds is refused, counting the fee', () async {
    final all = repo.account('acc-sav').available;
    expect(repo.validate(pay(kind: PaymentKind.otherBank, amount: all)), contains('Not enough money'));
    await expectLater(repo.submit(pay(amount: all)), throwsA(isA<BankingException>()));
    expect(repo.account('acc-sav').available, all);
  });

  test('daily limits are cumulative', () async {
    const limit = 50000000; // other banks
    expect(repo.validate(pay(from: 'acc-cur', amount: limit + 1)), contains('daily limit'));
    await repo.submit(pay(from: 'acc-cur', amount: limit - 100));
    expect(repo.validate(pay(id: 'r2', from: 'acc-cur', amount: 200)), contains('daily limit'));
    await repo.setLimit(PaymentKind.otherBank, 90000000);
    expect(repo.validate(pay(id: 'r2', from: 'acc-cur', amount: 200)), isNull);
  });

  test('CEFTS stops at LKR 5 million; RTGS costs more', () {
    expect(repo.validate(pay(amount: 500000001)), contains('RTGS'));
    expect(repo.quote(pay(rail: Rail.rtgs)).fee, 40000);
    expect(repo.quote(pay(rail: Rail.slips)).arrival, 'Next working day');
  });

  test('foreign accounts and same-account transfers are refused', () {
    expect(repo.validate(pay(from: 'acc-usd')), contains('rupee'));
    expect(repo.validate(pay(kind: PaymentKind.own, to: 'acc-sav')), contains('different'));
    expect(repo.validate(pay(amount: 0)), isNotNull);
  });

  test('a future payment is scheduled, not taken now, and can be cancelled', () async {
    final before = repo.account('acc-sav').available;
    final n = repo.scheduled.length;
    final receipt = await repo.submit(pay(date: repo.now.add(const Duration(days: 3)), frequency: Frequency.monthly));
    expect(receipt.scheduled, isTrue);
    expect(repo.account('acc-sav').available, before);
    expect(repo.scheduled.length, n + 1);
    await repo.cancelScheduled(repo.scheduled.firstWhere((s) => s.id.contains(receipt.reference)).id);
    expect(repo.scheduled.length, n);
  });

  test('paying the credit card reduces what is owed, never below zero', () async {
    final card = repo.card('card-credit');
    final owed = card.outstanding;
    expect(repo.validate(pay(kind: PaymentKind.card, card: card.id, amount: owed + 1)), contains('more than'));
    await repo.submit(pay(kind: PaymentKind.card, card: card.id, amount: 1000000));
    expect(card.outstanding, owed - 1000000);
    expect(card.minimumDue, 0);
  });

  test('cards: freeze, limits and permanent block', () async {
    await repo.setCardFrozen('card-debit', true);
    expect(repo.card('card-debit').frozen, isTrue);
    await expectLater(repo.setCardLimit('card-debit', 60000000), throwsA(isA<BankingException>()));
    await repo.blockCard('card-debit');
    await expectLater(repo.setCardFrozen('card-debit', false), throwsA(isA<BankingException>()));
  });

  test('payees are validated and not duplicated', () async {
    await expectLater(repo.addPayee(name: 'A B', nickname: '', bank: 'Union Bank', account: '12'), throwsA(isA<BankingException>()));
    final p = await repo.addPayee(name: 'Sample Person', nickname: '', bank: 'Union Bank', account: '12345678');
    expect(p.nickname, 'Sample');
    await expectLater(repo.addPayee(name: 'Sample Person', nickname: '', bank: 'Union Bank', account: '12345678'), throwsA(isA<BankingException>()));
  });

  test('a note of "timeout" moves the money, keeps the receipt and reports an unknown result', () async {
    final before = repo.account('acc-sav').available;
    final request = PaymentRequest(
        requestId: 'slow', kind: PaymentKind.own, fromAccountId: 'acc-sav', toAccountId: 'acc-cur', toName: 'Current', toDetail: 'own', amount: 500, note: ' TimeOut');
    await expectLater(repo.submit(request), throwsA(isA<OutcomeUnknownException>()));
    expect(repo.account('acc-sav').available, before - 500);
    // A retry with the same id returns the receipt and does not pay again.
    final receipt = await repo.submit(request);
    expect(receipt.request.requestId, 'slow');
    expect(repo.account('acc-sav').available, before - 500);
  });

  test('sign-in and code checks', () async {
    await repo.signIn('demo', 'demo1234');
    await repo.verifyOtp('123456');
    await expectLater(repo.signIn('demo', 'nope'), throwsA(isA<BankingException>()));
    await expectLater(repo.verifyOtp('000000'), throwsA(isA<BankingException>()));
  });

  test('fixed deposit debits the account and checks the minimum', () async {
    await expectLater(repo.openFixedDeposit(fromAccountId: 'acc-cur', principal: 100, months: 12), throwsA(isA<BankingException>()));
    final before = repo.account('acc-cur').available;
    await repo.openFixedDeposit(fromAccountId: 'acc-cur', principal: 10000000, months: 12);
    expect(repo.account('acc-cur').available, before - 10000000);
    expect(repo.fdMaturityValue(10000000, 12), 10950000);
  });

  test('loan schedule repays exactly the outstanding balance', () {
    final loan = repo.loans.first;
    final rows = repo.loanSchedule(loan.id);
    expect(rows.fold<int>(0, (s, r) => s + r.principal), loan.outstanding);
    expect(rows.last.balance, 0);
  });

  test('insights ignore transfers between own accounts', () async {
    Set<String> ids = {'acc-sav', 'acc-cur'};
    final before = summarise(repo.transactions(), ids, repo.now).last;
    await repo.submit(pay(kind: PaymentKind.own, to: 'acc-cur'));
    final after = summarise(repo.transactions(), ids, repo.now).last;
    expect(after.moneyIn, before.moneyIn);
    expect(after.moneyOut, before.moneyOut);
  });
}
