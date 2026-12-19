import 'package:combank_refresh/features/pay/review.dart';
import 'package:combank_refresh/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Pumps fixed frames: some screens have timers or repeating motion.
Future<void> settle(WidgetTester t, [int ms = 1200]) async {
  for (var i = 0; i < ms; i += 50) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await settle(t);
}

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1206, 2622);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  testWidgets('sign in with username, password and code', (t) async {
    phone(t);
    // Not preloaded: signing in must work from a cold start, as in the app.
    final (state, app) = await makeApp(preload: false);
    await t.pumpWidget(app);
    await settle(t);

    await t.enterText(find.byType(TextField).first, 'demo');
    await tap(t, find.byKey(const ValueKey('signin-primary')));
    await t.enterText(find.byType(TextField).first, 'wrong');
    await tap(t, find.byKey(const ValueKey('signin-primary')));
    expect(find.textContaining('do not match'), findsOneWidget);

    await t.enterText(find.byType(TextField).first, 'demo1234');
    await tap(t, find.byKey(const ValueKey('signin-primary')));
    expect(find.text('Enter the code'), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('otp')), '123456');
    await settle(t, 2000);

    // Completing the sixth digit does not submit by itself; the button does.
    if (!state.signedIn) await tap(t, find.byKey(const ValueKey('signin-primary')));
    expect(state.signedIn, isTrue);
    expect(find.byType(Shell), findsOneWidget);
    expect(find.text('Available in rupees'), findsOneWidget);
    state.signOut();
    await settle(t, 2000);
  });

  testWidgets('send money to a payee at another bank, end to end', (t) async {
    phone(t);
    final (state, app) = await makeApp();
    final before = state.repo.account('acc-sav').available;
    state.signIn();
    await t.pumpWidget(app);
    await settle(t, 2000);

    await tap(t, find.byKey(const ValueKey('tab-Pay')));
    await tap(t, find.text('To someone'));
    await tap(t, find.byKey(const ValueKey('payee-picker')));
    await tap(t, find.text('Amaya Jayasinghe').last);
    await tap(t, find.byKey(const ValueKey('amount-field')));
    for (final k in ['5', '0', '0', '0']) {
      await t.tap(find.byKey(ValueKey('key-$k')));
      await t.pump(const Duration(milliseconds: 60));
    }
    await tap(t, find.text('Done'));
    await tap(t, find.byKey(const ValueKey('purpose-picker')));
    await tap(t, find.text('Family support').last);
    await tap(t, find.byKey(const ValueKey('continue')));

    expect(find.byType(ReviewPage), findsOneWidget);
    expect(find.text('LKR 25.00'), findsOneWidget);
    expect(find.text('Send LKR 5,000.00'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('confirm-payment')));
    await tap(t, find.byKey(const ValueKey('authorise')));
    await settle(t, 3000);

    expect(find.text('Money sent'), findsOneWidget);
    expect(state.repo.account('acc-sav').available, before - 502500);
    expect(state.repo.transactions().first.title, 'Amaya Jayasinghe');
    await tap(t, find.byKey(const ValueKey('receipt-done')));
    expect(find.text('Available in rupees'), findsOneWidget);
    state.signOut();
    await settle(t, 2000);
  });

  testWidgets('not enough money blocks Continue with a reason', (t) async {
    phone(t);
    final (state, app) = await makeApp();
    state.signIn();
    await t.pumpWidget(app);
    await settle(t, 2000);
    await tap(t, find.byKey(const ValueKey('tab-Pay')));
    await tap(t, find.text('Between my accounts'));
    await tap(t, find.byKey(const ValueKey('amount-field')));
    for (final k in ['9', '9', '9', '9', '9', '9', '9']) {
      await t.tap(find.byKey(ValueKey('key-$k')));
      await t.pump(const Duration(milliseconds: 20));
    }
    await tap(t, find.text('Done'));
    expect(find.textContaining('Not enough money'), findsOneWidget);
    await tap(t, find.byKey(const ValueKey('continue')));
    expect(find.byType(ReviewPage), findsNothing);
    state.signOut();
    await settle(t, 2000);
  });

  testWidgets('an idle session warns, then signs out', (t) async {
    phone(t);
    final (state, app) = await makeApp();
    state.signIn();
    await t.pumpWidget(app);
    await settle(t, 2000);
    await t.pump(const Duration(minutes: 4));
    expect(find.text('Are you still there?'), findsOneWidget);
    for (var i = 0; i < 61; i++) {
      await t.pump(const Duration(seconds: 1));
    }
    expect(state.signedIn, isFalse);
    await settle(t, 2000);
  });
}
