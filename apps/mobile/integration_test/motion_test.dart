/// Plays the key animations while tool/record.sh records the simulator.
library;

import 'package:combank_refresh/features/cards/card_art.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  initLive();

  testWidgets('motion tour', (t) async {
    // ignore: avoid_print
    print('REC:start');
    await wait(t, 2500);
    // Splash capsule, then onboarding.
    final state = await start(t, onboarded: false, splash: true);
    await wait(t, 4500);
    await tap(t, find.text('Next'), 1800);
    await tap(t, find.text('Next'), 1800);
    await tap(t, find.text('Sign in'), 1500);
    state.signIn(); // staggered home entrance
    await wait(t, 2500);
    // Dock morph, open and close.
    await tap(t, find.byKey(const ValueKey('dock-action')), 1800);
    await tap(t, find.byKey(const ValueKey('dock-action')), 1500);
    await tap(t, find.byKey(const ValueKey('tab-Cards')), 1500);
    await t.fling(find.byType(PageView), const Offset(-300, 0), 900);
    await wait(t, 1500);
    await t.fling(find.byType(PageView), const Offset(300, 0), 900);
    await wait(t, 1500);
    // Card grows into its page, then an edge swipe brings it back.
    await tap(t, find.byType(CardArt).first, 1500);
    await t.timedDragFrom(const Offset(5, 500), const Offset(320, 0), const Duration(milliseconds: 700));
    await wait(t, 1500);
    await tap(t, find.byKey(const ValueKey('tab-Home')), 1200);
    await t.drag(find.byKey(const ValueKey('home-scroll')), const Offset(0, -250));
    await wait(t, 800);
    await tap(t, find.text('Everyday Savings').last, 2500);
    await t.tap(find.byTooltip('Back')); // no ensureVisible: it would scroll under the status bar
    await wait(t, 1200);
    // Transfer: sheet, keypad, authorise push, success and receipt.
    await tap(t, find.byKey(const ValueKey('tab-Pay')), 1200);
    await tap(t, find.text('To someone'), 1200);
    await tap(t, find.byKey(const ValueKey('payee-picker')), 1500);
    // A short drag springs back.
    await t.timedDrag(find.text('Choose a payee'), const Offset(0, 90), const Duration(milliseconds: 500));
    await wait(t, 1200);
    await tap(t, find.text('Kasun Fernando').last, 1200);
    await tap(t, find.byKey(const ValueKey('amount-field')), 1200);
    for (final k in ['2', '5', '0', '0']) {
      await t.tap(find.byKey(ValueKey('key-$k')));
      await wait(t, 350);
    }
    await tap(t, find.text('Done'), 1200);
    await tap(t, find.byKey(const ValueKey('continue')), 1500);
    await tap(t, find.byKey(const ValueKey('confirm-payment')), 2000);
    await tap(t, find.byKey(const ValueKey('authorise')), 4500);
    // ignore: avoid_print
    print('REC:stop');
    await wait(t, 3000);
  });
}
