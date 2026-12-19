import 'package:combank_refresh/features/accounts/accounts_page.dart';
import 'package:combank_refresh/features/accounts/statement_page.dart';
import 'package:combank_refresh/features/accounts/transaction_page.dart';
import 'package:combank_refresh/features/auth/onboarding.dart';
import 'package:combank_refresh/features/auth/sign_in.dart';
import 'package:combank_refresh/features/cards/cards_page.dart';
import 'package:combank_refresh/features/deposits/deposits_page.dart';
import 'package:combank_refresh/features/insights/insights_page.dart';
import 'package:combank_refresh/features/more/about.dart';
import 'package:combank_refresh/features/more/help.dart';
import 'package:combank_refresh/features/more/limits.dart';
import 'package:combank_refresh/features/more/notifications.dart';
import 'package:combank_refresh/features/more/profile.dart';
import 'package:combank_refresh/features/more/security.dart';
import 'package:combank_refresh/features/more/settings.dart';
import 'package:combank_refresh/features/pay/bills.dart';
import 'package:combank_refresh/features/pay/card_payment.dart';
import 'package:combank_refresh/features/pay/payees.dart';
import 'package:combank_refresh/features/pay/qr_page.dart';
import 'package:combank_refresh/features/pay/review.dart';
import 'package:combank_refresh/features/pay/scheduled_page.dart';
import 'package:combank_refresh/features/pay/transfer_form.dart';
import 'package:combank_refresh/domain/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Every screen on a small phone at 200% text, and on a large phone, in light
/// and dark. Any overflow is an exception and fails the test.
void main() {
  setUpAll(loadFonts);

  final long = PaymentRequest(
    requestId: 'x',
    kind: PaymentKind.otherBank,
    fromAccountId: 'acc-cur',
    toName: 'Wickramasinghe Arachchilage Don Tharindu Lakshan Bandaranayake',
    toDetail: 'National Development Bank · 1234567890123456',
    amount: 49999999,
    rail: Rail.cefts,
    purpose: 'Goods and services',
  );

  final pages = <String, Widget Function()>{
    'accounts': () => const AccountsPage(),
    'account detail': () => const AccountDetailPage(accountId: 'acc-sav'),
    'statement': () => const StatementPage(),
    'send': () => const TransferForm.send(),
    'own': () => const TransferForm.own(),
    'review': () => ReviewPage(request: long),
    'authorise': () => AuthorisePage(request: long),
    'unknown result': () => const UnknownResultPage(accountId: 'acc-sav'),
    'bills': () => const BillsPage(),
    'card payment': () => const CardPaymentPage(),
    'qr': () => const QrPage(),
    'payees': () => const PayeesPage(),
    'scheduled': () => const ScheduledPage(),
    'deposits': () => const DepositsPage(),
    'open deposit': () => const OpenDepositPage(),
    'loan': () => const LoanPage(loanId: 'ln1'),
    'insights': () => const InsightsPage(),
    'notifications': () => const NotificationsPage(),
    'profile': () => const ProfilePage(),
    'security': () => const SecurityPage(),
    'password': () => const PasswordPage(),
    'limits': () => const LimitsPage(),
    'settings': () => const SettingsPage(),
    'help': () => const HelpPage(),
    'about': () => const AboutPage(),
    'card detail': () => const CardDetailPage(cardId: 'card-debit'),
    'sign in': () => const SignIn(),
    'onboarding': () => Onboarding(onDone: () {}),
  };

  const sizes = {'small 200%': (Size(320, 568), 2.0), 'large': (Size(440, 956), 1.0)};

  Future<void> frames(WidgetTester t) async {
    for (var i = 0; i < 24; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  }

  for (final size in sizes.entries) {
    for (final mode in ['light', 'dark']) {
      testWidgets('all screens fit: ${size.key}, $mode', (t) async {
        t.view.physicalSize = size.value.$1;
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = size.value.$2;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);

        final problems = <String>[];
        var current = '';
        final original = FlutterError.onError;
        FlutterError.onError = (d) => problems.add('$current: ${d.toString().split('\n').where((l) => l.contains('overflowed') || l.contains('.dart:') || l.contains('Looking up')).take(6).join(' | ')}');

        final (state, app) = await makeApp(prefs: {'onboarded': true, 'theme': mode});
        state.signIn();
        await t.pumpWidget(app);
        await frames(t);

        Future<void> scroll() async {
          for (var i = 0; i < 6; i++) {
            final list = find.byType(Scrollable).hitTestable();
            if (list.evaluate().isEmpty) break;
            await t.drag(list.first, const Offset(0, -450), warnIfMissed: false);
            await t.pump(const Duration(milliseconds: 100));
          }
        }

        for (final tab in ['Home', 'Pay', 'Cards', 'More']) {
          current = tab;
          await t.tap(find.byKey(ValueKey('tab-$tab')));
          await frames(t);
          await scroll();
        }
        current = 'dock menu';
        await t.tap(find.byKey(const ValueKey('dock-action')));
        await frames(t);
        await t.tap(find.byKey(const ValueKey('dock-action')));
        await frames(t);
        current = 'transaction';
        final navigator = t.state<NavigatorState>(find.byType(Navigator).first);
        final all = {...pages, 'transaction': () => TransactionPage(txn: state.repo.transactions().first)};
        for (final page in all.entries) {
          current = page.key;
          navigator.push(MaterialPageRoute<void>(builder: (_) => page.value()));
          await frames(t);
          await scroll();
          navigator.popUntil((r) => r.isFirst);
          await frames(t);
        }
        state.signOut();
        await frames(t);
        await t.pumpWidget(const SizedBox());
        FlutterError.onError = original;
        expect(problems.toSet().join('\n'), isEmpty);
      });
    }
  }
}
