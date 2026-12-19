/// Walks every main screen in light and dark. Each `SHOT:` line is picked up by
/// tool/screenshots.sh, which captures the simulator.
library;

import 'package:combank_refresh/features/accounts/accounts_page.dart';
import 'package:combank_refresh/features/accounts/statement_page.dart';
import 'package:combank_refresh/features/accounts/transaction_page.dart';
import 'package:combank_refresh/features/auth/onboarding.dart';
import 'package:combank_refresh/features/cards/cards_page.dart';
import 'package:combank_refresh/features/deposits/deposits_page.dart';
import 'package:combank_refresh/features/insights/insights_page.dart';
import 'package:combank_refresh/design/feedback.dart';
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
import 'package:combank_refresh/features/pay/review.dart';
import 'package:combank_refresh/features/pay/qr_page.dart';
import 'package:combank_refresh/features/pay/scheduled_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const only = String.fromEnvironment('ONLY');

void main() {
  initLive();

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 1300);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2000);
  }

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('screens ${mode.name}', (t) async {
      if (only.isNotEmpty && only != mode.name) return;
      final m = mode.name;
      final state = await start(t);
      state.setTheme(mode);
      await wait(t, 1500);
      await shot(t, '$m-01-signin');
      await t.enterText(find.byType(TextField).first, 'demo');
      await tap(t, find.byKey(const ValueKey('signin-primary')));
      await t.enterText(find.byType(TextField).first, 'demo1234');
      await tap(t, find.byKey(const ValueKey('signin-primary')), 1500);
      FocusManager.instance.primaryFocus?.unfocus();
      await shot(t, '$m-02-otp');
      state.signIn();
      await wait(t, 2000);
      await shot(t, '$m-03-home');
      await t.drag(find.byKey(const ValueKey('home-scroll')), const Offset(0, -620));
      await shot(t, '$m-04-home-scrolled');
      await t.drag(find.byKey(const ValueKey('home-scroll')), const Offset(0, -700));
      await shot(t, '$m-05-home-end');
      await tap(t, find.byKey(const ValueKey('dock-action')));
      await shot(t, '$m-06-dock-menu');
      await tap(t, find.byKey(const ValueKey('dock-action')));
      for (final (i, tab) in ['Pay', 'Cards', 'More'].indexed) {
        await tap(t, find.byKey(ValueKey('tab-$tab')));
        await shot(t, '$m-1$i-${tab.toLowerCase()}');
      }
      await tap(t, find.byKey(const ValueKey('tab-Cards')));
      await t.fling(find.byType(PageView), const Offset(-300, 0), 900);
      await shot(t, '$m-13-credit-card');
      await tap(t, find.byKey(const ValueKey('tab-Home')));

      Future<void> page(String name, Widget p) async {
        nav(t).push(MaterialPageRoute<void>(builder: (_) => p));
        await shot(t, '$m-$name');
        nav(t).popUntil((r) => r.isFirst);
        await wait(t);
      }

      await page('20-accounts', const AccountsPage());
      await page('21-account-detail', const AccountDetailPage(accountId: 'acc-sav'));
      await page('22-transaction', TransactionPage(txn: state.repo.transactions().first));
      await page('23-statement', const StatementPage());
      await page('24-bills', const BillsPage());
      await page('25-qr', const QrPage());
      await page('26-scheduled', const ScheduledPage());
      await page('27-deposits', const DepositsPage());
      await page('28-open-deposit', const OpenDepositPage());
      await page('29-loan', const LoanPage(loanId: 'ln1'));
      await page('30-insights', const InsightsPage());
      await page('31-card-detail', const CardDetailPage(cardId: 'card-debit'));
      await page('32-notifications', const NotificationsPage());
      await page('33-profile', const ProfilePage());
      await page('34-security', const SecurityPage());
      await page('35-limits', const LimitsPage());
      await page('36-settings', const SettingsPage());
      await page('37-about', const AboutPage());
      await page('38-onboarding', Onboarding(onDone: () {}));
      await page('39-help', const HelpPage());
      await page('39b-payees', const PayeesPage());
      await page('39c-card-payment', const CardPaymentPage());
      await page('39d-password', const PasswordPage());
      await page('39e-unknown', const UnknownResultPage(accountId: 'acc-sav'));

      await tap(t, find.byKey(const ValueKey('tab-Cards')));
      await t.fling(find.byType(PageView), const Offset(300, 0), 900);
      await wait(t, 1200);
      await tap(t, find.byType(StatusPopover<CardStatus>));
      await shot(t, '$m-39f-popover');
      await t.tapAt(const Offset(20, 300));
      await wait(t);
      await tap(t, find.text('Limits'));
      await shot(t, '$m-39g-limit-sheet');
      await tap(t, find.byTooltip('Close'));
      await tap(t, find.byKey(const ValueKey('tab-Home')));

      // The full transfer.
      await tap(t, find.byKey(const ValueKey('tab-Pay')));
      await tap(t, find.text('To someone'));
      await tap(t, find.byKey(const ValueKey('payee-picker')));
      await shot(t, '$m-40-payee-sheet');
      await tap(t, find.text('Amaya Jayasinghe').last);
      await tap(t, find.byKey(const ValueKey('amount-field')));
      for (final k in ['5', '0', '0', '0']) {
        await t.tap(find.byKey(ValueKey('key-$k')));
        await wait(t, 120);
      }
      await shot(t, '$m-41-keypad');
      await tap(t, find.text('Done'));
      await tap(t, find.byKey(const ValueKey('purpose-picker')));
      await tap(t, find.text('Family support').last);
      await shot(t, '$m-42-transfer-form');
      await tap(t, find.byKey(const ValueKey('continue')));
      await shot(t, '$m-43-review');
      await tap(t, find.byKey(const ValueKey('confirm-payment')));
      await shot(t, '$m-44-authorise');
      await tap(t, find.byKey(const ValueKey('authorise')), 2500);
      expect(find.text('Money sent'), findsOneWidget);
      await shot(t, '$m-45-receipt');
      await tap(t, find.byKey(const ValueKey('receipt-done')));

      // Larger text and simple view.
      state.setSimpleView(true);
      await shot(t, '$m-50-simple-home');
      state.setSimpleView(false);
      state.signOut();
      await wait(t);
    });
  }
}
