/// Drives every journey on a device and checks what each one changes.
library;

import 'package:combank_refresh/app.dart';
import 'package:combank_refresh/design/feedback.dart';
import 'package:combank_refresh/design/motion.dart';
import 'package:combank_refresh/domain/models.dart';
import 'package:combank_refresh/features/cards/card_art.dart';
import 'package:combank_refresh/features/cards/cards_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  initLive();

  testWidgets('every journey', (t) async {
    final state = await start(t, onboarded: false, splash: true);
    final repo = state.repo;
    // Centred, so nothing ends up under the status bar before it is tapped.
    Future<void> tap(WidgetTester t, Finder f, [int ms = 900]) async {
      await Scrollable.ensureVisible(t.element(f), alignment: .5);
      await wait(t, 200);
      await t.tap(f);
      await wait(t, ms);
    }
    Finder key(String k) => find.byKey(ValueKey(k));
    Finder text(String s) => find.text(s).last;
    Future<void> home() async {
      nav(t).popUntil((r) => r.isFirst);
      await wait(t);
    }

    Future<void> tab(String name) => tap(t, key('tab-$name'));
    Future<void> type(String digits) async {
      await tap(t, key('amount-field'));
      for (final k in digits.split('')) {
        await t.tap(key('key-$k'));
        await wait(t, 120);
      }
      await tap(t, text('Done'));
    }

    Future<void> confirm() async {
      await tap(t, key('confirm-payment'));
      await tap(t, key('authorise'), 3000);
    }

    void step(String s) => debugPrint('JOURNEY: $s');

    step('splash, onboarding, sign in');
    await wait(t, 4000);
    await tap(t, text('Next'), 1200);
    await tap(t, text('Next'), 1200);
    await tap(t, text('Sign in'));
    await t.enterText(find.byType(TextField).first, 'demo');
    await tap(t, key('signin-primary'));
    await t.enterText(find.byType(TextField).first, 'demo1234');
    await tap(t, key('signin-primary'), 1500);
    await t.enterText(key('otp'), '123456');
    await wait(t, 1500);
    if (!state.signedIn) await tap(t, key('signin-primary'), 1500);
    expect(state.signedIn, isTrue);
    await wait(t, 2000);

    step('hide balances');
    await tap(t, key('hide-balance'));
    expect(state.balancesHidden, isTrue);
    await tap(t, key('hide-balance'));

    step('home row to account, search, filter, transaction, share');
    await tap(t, text('Everyday Savings'), 1200);
    expect(find.text('Available to use'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'zzzz');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t);
    expect(find.text('No matching transactions'), findsOneWidget);
    await tap(t, text('Clear filters'));
    await tap(t, text('Money in'));
    await tap(t, text('All'));
    await home();

    step('own transfer');
    var before = repo.account('acc-cur').available;
    await tab('Pay');
    await tap(t, text('Between my accounts'));
    await type('100');
    await tap(t, key('continue'));
    await confirm();
    expect(find.text('Transfer complete'), findsOneWidget);
    expect(repo.account('acc-cur').available, isNot(before));
    await tap(t, key('receipt-done'), 1200);

    step('send to another bank');
    await tab('Pay');
    await tap(t, text('To someone'));
    await tap(t, key('payee-picker'), 1200);
    await tap(t, text('Amaya Jayasinghe'));
    await type('5000');
    await tap(t, key('purpose-picker'), 1200);
    await tap(t, text('Family support'));
    await tap(t, key('continue'));
    await confirm();
    expect(find.text('Money sent'), findsOneWidget);
    await tap(t, key('receipt-done'), 1200);

    step('bill payment');
    await tab('Pay');
    await tap(t, text('Bills'));
    await tap(t, text(repo.savedBillers.first.nickname));
    if (repo.savedBillers.first.due == 0) await type('500');
    await tap(t, key('continue'));
    await confirm();
    expect(find.text('Bill paid'), findsOneWidget);
    await tap(t, key('receipt-done'), 1200);

    step('QR payment with a code');
    await tab('Pay');
    await tap(t, text('Scan a QR code'), 600);
    if (find.text('Simulate a scan').evaluate().isNotEmpty) await tap(t, text('Simulate a scan'));
    await type('250');
    await tap(t, key('continue'));
    await tap(t, key('confirm-payment'));
    await tap(t, text('Use a code instead'));
    for (final k in '123456'.split('')) {
      await t.tap(key('key-$k'));
      await wait(t, 120);
    }
    await tap(t, text('Confirm'), 3000);
    expect(find.text('Payment complete'), findsOneWidget);
    await tap(t, key('receipt-done'), 1200);

    step('credit card payment');
    final owed = repo.cards.firstWhere((c) => c.isCredit).outstanding;
    await tab('Pay');
    await tap(t, text('Credit card'));
    await tap(t, text('Minimum'));
    await tap(t, key('continue'));
    await confirm();
    expect(repo.cards.firstWhere((c) => c.isCredit).outstanding, lessThan(owed));
    await tap(t, key('receipt-done'), 1200);

    step('new payee, cancel scheduled');
    await tab('Pay');
    await tap(t, text('Saved payees'));
    await tap(t, text('Add a new payee'), 1200);
    await t.enterText(find.descendant(of: key('payee-name'), matching: find.byType(TextField)), 'Sample Person');
    await t.enterText(find.descendant(of: key('payee-account'), matching: find.byType(TextField)), '1234567890');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t);
    await tap(t, text('Save payee'), 1500);
    expect(repo.payees.any((p) => p.name == 'Sample Person'), isTrue);
    await home();
    final scheduled = repo.scheduled.length;
    await tab('Pay');
    await tap(t, text('Scheduled and recurring'));
    await tap(t, find.text('Cancel payment').first, 1200);
    await tap(t, text('Cancel the payment'), 1500);
    expect(repo.scheduled.length, scheduled - 1);
    await home();

    step('cards: freeze from the popover, unfreeze, limits, reveal, expand, block');
    await tab('Cards');
    final card = repo.cards.first;
    await tap(t, find.byType(StatusPopover<CardStatus>));
    await tap(t, text('Frozen'), 1500);
    expect(card.frozen, isTrue);
    await tap(t, text('Unfreeze'), 1500);
    expect(card.frozen, isFalse);
    await tap(t, text('Limits'), 1200);
    await t.drag(find.byType(Slider), const Offset(60, 0));
    await wait(t);
    await tap(t, text('Save limit'), 1500);
    await tap(t, text('Details'), 1200);
    await tap(t, text('Show details with Face ID'), 1200);
    expect(find.text('Card number'), findsOneWidget);
    await tap(t, text('Hide'));
    await tap(t, find.byType(CardArt).first, 1200);
    expect(find.text('Card payments'), findsOneWidget);
    await tap(t, find.byTooltip('Back'), 1200);
    await t.fling(find.byType(PageView), const Offset(-300, 0), 900);
    await wait(t, 1500);
    await t.fling(find.byType(PageView), const Offset(300, 0), 900);
    await wait(t, 1500);
    await tap(t, text('Block'), 1200);
    await tap(t, text('Block card permanently'), 1500);
    expect(card.blocked, isTrue);

    step('more: deposit, loan, statement, notifications, security, password, limits');
    await tab('More');
    await tap(t, text('Deposits and loans'));
    final fds = repo.fixedDeposits.length;
    await tap(t, text('Open a fixed deposit'));
    await tap(t, text('Review deposit'), 1200);
    await tap(t, find.textContaining('Open deposit of').last, 1800);
    expect(repo.fixedDeposits.length, fds + 1);
    await tap(t, text('Done'));
    await tap(t, text('Loans'));
    await tap(t, text(repo.loans.first.label), 1500);
    expect(find.text('Repayment schedule'), findsOneWidget);
    await home();
    await tap(t, text('Statements'));
    await tap(t, text('Request statement'), 1800);
    expect(find.text('Statement requested'), findsOneWidget);
    await tap(t, text('Done'));
    await tap(t, find.text('Notifications').last);
    await tap(t, text('Mark all as read'), 1500);
    expect(repo.unreadCount, 0);
    await tap(t, text(repo.notifications.first.title), 1200);
    await tap(t, find.byTooltip('Close'));
    await home();
    final devices = repo.devices.length;
    await tap(t, text('Security'));
    await tap(t, text('Remove'), 1200);
    await tap(t, text('Remove device'), 1500);
    expect(repo.devices.length, devices - 1);
    await tap(t, text('Change password'));
    await t.enterText(find.byType(TextField).at(0), 'demo1234');
    await t.enterText(find.byType(TextField).at(1), 'newpass123');
    await t.enterText(find.byType(TextField).at(2), 'newpass123');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t);
    await tap(t, text('Save new password'), 1800);
    await home();
    await tap(t, text('Transaction limits'));
    await tap(t, text('Between my accounts'));
    await tap(t, key('amount-field'));
    for (var i = 0; i < 9; i++) {
      await t.tap(key('key-del'));
      await wait(t, 80);
    }
    for (final k in '200000'.split('')) {
      await t.tap(key('key-$k'));
      await wait(t, 120);
    }
    await tap(t, text('Done'));
    await tap(t, text('Save limit'), 1500);
    expect(repo.limits[PaymentKind.own], 20000000);
    await home();

    step('settings: theme, simple view; help, about, profile, insights');
    await tap(t, text('Appearance and accessibility'));
    await tap(t, text('Dark'));
    await tap(t, text('System'));
    await tap(t, key('simple-view'), 1200);
    expect(t.element(find.byKey(const ValueKey('simple-view'))).reduceMotion, isTrue);
    await tap(t, key('simple-view'), 1200);
    await home();
    for (final name in ['Help', 'About', 'View profile', 'Insights', 'Accounts']) {
      await tap(t, text(name));
      await home();
    }

    step('dock menu actions');
    for (final action in ['Send money', 'Own transfer', 'Pay bill', 'Scan QR', 'Pay card', 'Statement', 'Insights']) {
      await tap(t, key('dock-action'), 1200);
      await tap(t, text(action), 1200);
      await home();
    }
    await tap(t, key('dock-action'), 1200);
    await tap(t, text('Freeze card'), 1200);
    expect(state.tab, 2);

    step('unknown result');
    before = repo.account('acc-sav').available;
    await tab('Pay');
    await tap(t, text('Between my accounts'));
    await type('10');
    await t.enterText(find.byType(TextField).last, 'timeout');
    FocusManager.instance.primaryFocus?.unfocus();
    await wait(t);
    await tap(t, key('continue'));
    await confirm();
    expect(find.text('We can’t confirm this yet'), findsOneWidget);
    await tap(t, key('unknown-history'), 1500);
    expect(find.text('Available to use'), findsOneWidget);
    await tap(t, find.byTooltip('Back'), 1200);

    step('sign out');
    await tab('More');
    await tap(t, text('Sign out'), 1200);
    await tap(t, text('Sign out'), 1500);
    expect(state.signedIn, isFalse);
    expect(find.byType(BankApp), findsOneWidget);
  });
}
