import 'package:combank_refresh/design/feedback.dart';
import 'package:combank_refresh/design/motion.dart';
import 'package:combank_refresh/design/sheet.dart';
import 'package:combank_refresh/design/theme.dart';
import 'package:combank_refresh/design/tokens.dart';
import 'package:combank_refresh/design/widgets.dart';
import 'package:combank_refresh/features/accounts/accounts_page.dart';
import 'package:combank_refresh/features/accounts/transaction_page.dart';
import 'package:combank_refresh/features/cards/card_art.dart';
import 'package:combank_refresh/features/cards/cards_page.dart';
import 'package:combank_refresh/features/pay/review.dart';
import 'package:combank_refresh/features/pay/scheduled_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'flows_test.dart' show settle, tap;
import 'helpers.dart';

void main() {
  setUpAll(loadFonts);

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1206, 2622);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }

  Widget host(Widget child) => MaterialApp(
        theme: buildTheme(DesignTokens.parse(tokensJson()), Brightness.light),
        home: Scaffold(body: Center(child: child)),
      );

  Future<(dynamic, NavigatorState)> signedIn(WidgetTester t) async {
    phone(t);
    final (state, app) = await makeApp();
    state.signIn();
    await t.pumpWidget(app);
    await settle(t, 2000);
    return (state, t.state<NavigatorState>(find.byType(Navigator).first));
  }

  Future<void> signOut(WidgetTester t, dynamic state) async {
    state.signOut();
    await settle(t, 2000);
  }

  testWidgets('M1/M2: an unknown result leaves only History and Home', (t) async {
    final (state, _) = await signedIn(t);
    final before = state.repo.account('acc-sav').available as int;
    await tap(t, find.byKey(const ValueKey('tab-Pay')));
    await tap(t, find.text('Between my accounts'));
    await tap(t, find.byKey(const ValueKey('amount-field')));
    await tap(t, find.byKey(const ValueKey('key-5')));
    await tap(t, find.text('Done'));
    await t.enterText(find.byType(TextField).last, ' Timeout ');
    await settle(t);
    await tap(t, find.byKey(const ValueKey('continue')));
    await tap(t, find.byKey(const ValueKey('confirm-payment')));
    await tap(t, find.byKey(const ValueKey('authorise')));
    await settle(t, 3000);

    expect(find.text('We can’t confirm this yet'), findsOneWidget);
    expect(find.text('Confirm it is you'), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byType(ReviewPage, skipOffstage: false), findsNothing);
    expect(state.repo.account('acc-sav').available, before - 500, reason: 'the money moved, as on the web');

    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.byType(ReviewPage, skipOffstage: false), findsNothing);
    expect(find.text('Available in rupees'), findsOneWidget);
    await signOut(t, state);
  });

  testWidgets('M3/M4: a short sheet travels and dismisses by its own height', (t) async {
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(Builder(
        builder: (c) => TextButton(
            onPressed: () => showAppSheet<void>(c, title: 'Short', builder: (_) => const Text('hi')), child: const Text('open')))));
    Future<void> open() async {
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
    }

    await t.tap(find.text('open'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 75));
    // Before the fix the title was still 500 px below the screen here.
    expect(t.getTopLeft(find.text('Short')).dy, lessThan(874), reason: 'on screen from the first frames');
    await t.pumpAndSettle();
    final rest = t.getTopLeft(find.text('Short')).dy;

    await t.timedDrag(find.text('Short'), const Offset(0, 35), const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text('Short')).dy, rest, reason: 'a small drag springs back');

    await t.timedDrag(find.text('Short'), const Offset(0, 90), const Duration(milliseconds: 800));
    await t.pumpAndSettle();
    expect(find.text('Short'), findsNothing, reason: 'past 40% of the sheet');

    await open();
    await t.fling(find.text('Short'), const Offset(0, 60), 900);
    await t.pumpAndSettle();
    expect(find.text('Short'), findsNothing, reason: 'a quick flick');

    // M22: from the content as well.
    await open();
    await t.timedDrag(find.text('hi'), const Offset(0, 100), const Duration(milliseconds: 800));
    await t.pumpAndSettle();
    expect(find.text('Short'), findsNothing);
  });

  testWidgets('M22: a long list scrolls first, then pulls the sheet', (t) async {
    t.view.physicalSize = const Size(402, 874);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(host(Builder(
        builder: (c) => TextButton(
            onPressed: () => showAppSheet<void>(c,
                title: 'Long', builder: (_) => Column(children: [for (var i = 0; i < 40; i++) SizedBox(height: 48, child: Text('row $i'))])),
            child: const Text('open')))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.drag(find.text('row 5'), const Offset(0, -500));
    await t.pumpAndSettle();
    await t.timedDrag(find.text('row 15'), const Offset(0, 300), const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(find.text('Long'), findsOneWidget, reason: 'scrolling back up must not close it');
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, 2000));
    await t.pumpAndSettle();
    await t.timedDrag(find.text('row 2'), const Offset(0, 500), const Duration(milliseconds: 600));
    await t.pumpAndSettle();
    expect(find.text('Long'), findsNothing);
  });

  testWidgets('a message never covers the floating bar', (t) async {
    final (state, _) = await signedIn(t);
    toast(t.element(find.text('Available in rupees')), 'Saved.');
    await settle(t);
    expect(t.getBottomLeft(find.text('Saved.')).dy, lessThan(t.getTopLeft(find.byKey(const ValueKey('tab-Home'))).dy));
    await tap(t, find.byKey(const ValueKey('tab-Pay')));
    expect(state.tab, 1);
    await settle(t, 6000);
    await signOut(t, state);
  });

  testWidgets('status bar icons turn dark again after the navy account header', (t) async {
    final (state, navigator) = await signedIn(t);
    SystemUiOverlayStyle? style() => SystemChrome.latestStyle;
    navigator.push(accountRoute('acc-sav'));
    await settle(t);
    expect(style()?.statusBarBrightness, Brightness.dark);
    navigator.pop();
    await settle(t);
    expect(style()?.statusBarBrightness, Brightness.light);
    await signOut(t, state);
  });

  testWidgets('M5: a button presses in on touch-down, however short the tap', (t) async {
    var taps = 0;
    await t.pumpWidget(host(AppButton('Go', onPressed: () => taps++)));
    final g = await t.startGesture(t.getCenter(find.text('Go')));
    await t.pump();
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, .97);
    await g.up();
    await t.pumpAndSettle();
    expect(t.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    expect(taps, 1);
  });

  testWidgets('M6: iOS Reduce Motion and the simple view both calm the app', (t) async {
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final (state, _) = await signedIn(t);
    bool calm() => t.element(find.text('Available in rupees')).reduceMotion;
    expect(calm(), isFalse);
    t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
    await settle(t);
    expect(calm(), isTrue, reason: 'a change while running is picked up');
    t.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await settle(t);
    expect(calm(), isFalse);
    state.setSimpleView(true);
    await settle(t);
    expect(calm(), isTrue);
    await signOut(t, state);
  });

  testWidgets('turning the simple view off with Home alive does not break the entrance', (t) async {
    phone(t);
    final (state, app) = await makeApp(prefs: {'onboarded': true, 'simple': true});
    state.signIn();
    await t.pumpWidget(app);
    await settle(t, 2000);
    state.setSimpleView(false);
    await settle(t, 2000);
    expect(t.takeException(), isNull);
    await signOut(t, state);
  });

  testWidgets('M7: a Home account row grows into the header', (t) async {
    final (state, _) = await signedIn(t);
    final row = find.text('Everyday Savings').last;
    await t.ensureVisible(row);
    await settle(t);
    await t.tap(row);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    // Mid-flight the shared surface is between white and navy.
    final colours = t.widgetList<DecoratedBox>(find.byType(DecoratedBox)).map((b) => (b.decoration is BoxDecoration) ? (b.decoration as BoxDecoration).color : null);
    final c = t.element(find.byType(AccountDetailPage)).c;
    expect(colours.any((x) => x != null && x != c.surface && x != c.navy && x.b > x.r && x.a == 1 && x.r > c.navy.r), isTrue);
    await settle(t);
    expect(find.byType(AccountDetailPage), findsOneWidget);
    await tap(t, find.byTooltip('Back').first);
    expect(t.takeException(), isNull);
    await signOut(t, state);
  });

  testWidgets('M8/M9: the card flies to its page, and both pages swipe back on iOS', (t) async {
    final (state, navigator) = await signedIn(t);
    await tap(t, find.byKey(const ValueKey('tab-Cards')));
    await t.tap(find.byType(CardArt).first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 200));
    expect(find.byType(CardArt), findsWidgets, reason: 'a flight is on screen');
    await settle(t);
    expect(find.byType(CardDetailPage), findsOneWidget);

    Future<void> swipeBack(Type page) async {
      final g = await t.startGesture(const Offset(5, 500));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(25, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      expect(navigator.userGestureInProgress, isTrue);
      expect(t.takeException(), isNull);
      for (var i = 0; i < 8; i++) {
        await g.moveBy(const Offset(25, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await settle(t);
      expect(find.byType(page), findsNothing);
      expect(t.takeException(), isNull);
    }

    await swipeBack(CardDetailPage);
    navigator.push(accountRoute('acc-sav'));
    await settle(t);
    await swipeBack(AccountDetailPage);
    await signOut(t, state);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('M10: the dock bar stays mounted and fades as the menu opens', (t) async {
    final (state, _) = await signedIn(t);
    final home = find.byKey(const ValueKey('tab-Home'));
    double opacity() => t.widget<Opacity>(find.ancestor(of: home, matching: find.byType(Opacity)).first).opacity;
    await t.tap(find.byKey(const ValueKey('dock-action')));
    await t.pump();
    await t.pump(const Duration(milliseconds: 40));
    expect(opacity(), inExclusiveRange(0, 1));
    await settle(t);
    expect(opacity(), 0);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(opacity(), 1);
    expect(state.tab, 0);
    await signOut(t, state);
  });

  testWidgets('M23: Back closes an open menu before changing tab', (t) async {
    final (state, _) = await signedIn(t);
    await tap(t, find.byKey(const ValueKey('tab-Cards')));
    await tap(t, find.byType(StatusPopover<CardStatus>));
    expect(find.text('Frozen'), findsOneWidget);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(find.text('Frozen'), findsNothing);
    expect(state.tab, 2);
    // Same for the dock menu.
    await tap(t, find.byKey(const ValueKey('dock-action')));
    await t.binding.handlePopRoute();
    await settle(t);
    expect(state.tab, 2);
    await t.binding.handlePopRoute();
    await settle(t);
    expect(state.tab, 0);
    await signOut(t, state);
  });

  testWidgets('M12: the keypad flashes on touch-down and types on release', (t) async {
    var typed = '';
    await t.pumpWidget(host(Keypad(onKey: (k) => typed += k, onDelete: () {})));
    final g = await t.startGesture(t.getCenter(find.byKey(const ValueKey('key-7'))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(typed, isEmpty);
    expect(t.widgetList<Opacity>(find.byType(Opacity)).any((o) => o.opacity == 1), isTrue);
    await g.up();
    await t.pumpAndSettle();
    expect(typed, '7');
  });

  testWidgets('M14: both share buttons send labelled plain text', (t) async {
    final shared = <String>[];
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      shared.add((call.arguments as Map)['text'] as String);
      return 'ok';
    });
    addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    final (state, navigator) = await signedIn(t);
    navigator.push(MaterialPageRoute<void>(builder: (_) => TransactionPage(txn: state.repo.transactions().first)));
    await settle(t);
    await tap(t, find.text('Share receipt'));
    expect(shared.single, startsWith('ComBank Digital — UNOFFICIAL concept receipt (demo data)'));
    expect(shared.single, contains('Reference: ${state.repo.transactions().first.reference}'));
    navigator.popUntil((r) => r.isFirst);
    await settle(t);

    await tap(t, find.byKey(const ValueKey('tab-Pay')));
    await tap(t, find.text('Between my accounts'));
    await tap(t, find.byKey(const ValueKey('amount-field')));
    await tap(t, find.byKey(const ValueKey('key-5')));
    await tap(t, find.text('Done'));
    await tap(t, find.byKey(const ValueKey('continue')));
    await tap(t, find.byKey(const ValueKey('confirm-payment')));
    await tap(t, find.byKey(const ValueKey('authorise')));
    await settle(t, 3000);
    await tap(t, find.text('Share'));
    expect(shared.length, 2);
    expect(shared.last, contains('Amount: LKR 5.00'));
    await tap(t, find.byKey(const ValueKey('receipt-done')));
    await signOut(t, state);
  });

  testWidgets('a cancelled scheduled payment collapses, then goes', (t) async {
    final (state, navigator) = await signedIn(t);
    navigator.push(MaterialPageRoute<void>(builder: (_) => const ScheduledPage()));
    await settle(t);
    final count = state.repo.scheduled.length as int;
    await tap(t, find.text('Cancel payment').first);
    await t.tap(find.text('Cancel the payment'));
    await settle(t);
    expect(find.text('Cancel payment'), findsNWidgets(count - 1));
    await signOut(t, state);
  });
}
