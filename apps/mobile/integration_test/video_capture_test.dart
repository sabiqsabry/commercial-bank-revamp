/// Plays the scripted shots for the demo videos while
/// videos/scripts/capture/record_ios.py records the simulator. Test code only.
///
/// Protocol (stdout): `REC:start <clip>`, `REC:tap <x> <y> <ms>` (x and y from
/// 0 to 1), `REC:stop <clip> <seconds>`. A magenta frame marks time zero.
/// `--dart-define=CLIPS=a,b` records only those clips.
library;

import 'package:combank_refresh/app.dart';
import 'package:combank_refresh/data/mock_repository.dart';
import 'package:combank_refresh/design/tokens.dart';
import 'package:combank_refresh/domain/models.dart';
import 'package:combank_refresh/features/cards/cards_page.dart';
import 'package:combank_refresh/design/feedback.dart';
import 'package:combank_refresh/features/insights/insights_page.dart';
import 'package:combank_refresh/features/more/security.dart';
import 'package:combank_refresh/features/more/settings.dart';
import 'package:combank_refresh/features/pay/review.dart';
import 'package:combank_refresh/features/pay/transfer_form.dart';
import 'package:combank_refresh/state/app_state.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

const _only = String.fromEnvironment('CLIPS');

class Shot {
  Shot(this.t, this.name, this.seconds, this.dark);
  final WidgetTester t;
  final String name;
  final double seconds;
  final bool dark;
  late AppState state;
  late DesignTokens _tokens;
  final _cover = ValueNotifier(false);
  final _clock = Stopwatch();
  int _pointer = 100;

  Widget _rig(Widget? app) => Directionality(
    textDirection: TextDirection.ltr,
    child: Stack(
      fit: StackFit.expand,
      children: [
        app ?? const SizedBox(),
        ValueListenableBuilder(
          valueListenable: _cover,
          builder: (_, on, _) => on ? const ColoredBox(color: Color(0xFFFF00FF)) : const SizedBox(),
        ),
      ],
    ),
  );

  Future<void> _delay(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  Future<void> _make({required bool onboarded}) async {
    SharedPreferences.setMockInitialValues({'onboarded': onboarded, 'theme': dark ? 'dark' : 'light'});
    state = AppState(MockBankingRepository(latency: const Duration(milliseconds: 250)), await SharedPreferences.getInstance());
    _tokens = await DesignTokens.load();
  }

  Future<void> _mark() async {
    // ignore: avoid_print
    print('REC:start $name');
    await _delay(2000);
    _cover.value = true;
    await _delay(700);
  }

  /// The app's first frame is time zero (launch and home entrance).
  Future<void> launch({bool onboarded = true, bool splash = false, bool signedIn = false}) async {
    await _make(onboarded: onboarded);
    if (signedIn) state.signIn();
    await t.pumpWidget(_rig(null));
    await _mark();
    _cover.value = false;
    await t.pumpWidget(_rig(BankApp(state: state, tokens: _tokens, showSplash: splash)));
    _clock.start();
  }

  /// Signed in and settled on Home before recording; [prepare] sets the screen.
  Future<void> home({Future<void> Function()? prepare}) async {
    await _make(onboarded: true);
    state.signIn();
    await t.pumpWidget(_rig(BankApp(state: state, tokens: _tokens, showSplash: false)));
    await _delay(2500);
    if (prepare != null) {
      await prepare();
      await _delay(1800);
    }
  }

  Future<void> roll() async {
    await _mark();
    _cover.value = false;
    await t.pump();
    _clock.start();
  }

  Future<void> at(double seconds) async {
    final left = (seconds * 1000).round() - _clock.elapsedMilliseconds;
    if (left > 0) await _delay(left);
  }

  /// A real touch: no test crosshair is painted, unlike WidgetTester.tap.
  Future<void> tap(double seconds, Finder f) async {
    await at(seconds);
    final p = t.getCenter(f);
    final size = t.view.physicalSize / t.view.devicePixelRatio;
    // ignore: avoid_print
    print('REC:tap ${(p.dx / size.width).toStringAsFixed(4)} ${(p.dy / size.height).toStringAsFixed(4)} ${_clock.elapsedMilliseconds}');
    final id = ++_pointer;
    final view = t.view.viewId;
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(viewId: view, pointer: id, position: p));
    await _delay(110);
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(viewId: view, pointer: id, position: p));
  }

  /// Smooth scroll of the first scrollable inside [within].
  Future<void> scroll(double seconds, Finder within, double to, [int ms = 900]) async {
    await at(seconds);
    final s = t.state<ScrollableState>(find.descendant(of: within, matching: find.byType(Scrollable)).first);
    s.position.animateTo(to.clamp(0, s.position.maxScrollExtent), duration: Duration(milliseconds: ms), curve: Curves.easeInOutCubic).ignore();
  }

  /// Brings an element to the middle of its scroll view.
  Future<void> reveal(double seconds, Finder f) async {
    await at(seconds);
    Scrollable.ensureVisible(t.element(f), alignment: .5, duration: const Duration(milliseconds: 400), curve: Curves.easeInOutCubic).ignore();
  }

  Future<void> end() async {
    await at(seconds);
    // ignore: avoid_print
    print('REC:stop $name $seconds');
    await _delay(2500);
  }
}

Finder k(String key) => find.byKey(ValueKey(key));
Finder txt(String s) => find.text(s).last;

void shot(String name, double seconds, Future<void> Function(Shot s) script, {bool slow = false, bool calm = false}) {
  if (_only.isNotEmpty && !_only.split(',').contains(name)) return;
  testWidgets(name, (t) async {
    final binding = t.binding as LiveTestWidgetsFlutterBinding;
    binding.shouldPropagateDevicePointerEvents = true;
    if (slow) timeDilation = 4;
    if (calm) {
      t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true, disableAnimations: true);
    }
    try {
      final s = Shot(t, name, seconds, name.endsWith('-dark'));
      await script(s);
      await s.end();
      await t.pumpWidget(const SizedBox());
    } finally {
      timeDilation = 1;
      binding.shouldPropagateDevicePointerEvents = false;
      t.platformDispatcher.clearAccessibilityFeaturesTestValue();
    }
  });
}

void main() {
  initLive();

  shot('M01-light', 10, (s) async {
    await s.launch(onboarded: false, splash: true);
    await s.tap(3.0, txt('Next'));
    await s.tap(4.3, txt('Skip'));
    await s.tap(5.4, txt('Use Face ID (simulated)'));
    await s.tap(6.8, txt('Sign in with Face ID'));
  });

  // Same script in both themes, so the wipe between them lines up.
  for (final theme in ['light', 'dark']) {
    shot('M02-$theme', 22, (s) async {
      await s.launch(signedIn: true);
      final home = k('home-scroll');
      await s.tap(2.8, k('hide-balance'));
      await s.tap(4.8, k('hide-balance'));
      await s.scroll(6.8, home, 330, 1400);
      await s.scroll(10.0, home, 640, 1400);
      await s.scroll(13.2, home, 0, 1200);
      await s.tap(15.6, txt('Pay bill'));
      await s.tap(18.4, find.byTooltip('Back'));
    });
  }

  for (final theme in ['light', 'dark']) {
    shot('M03-$theme', 8, (s) async {
      await s.home();
      await s.roll();
      await s.tap(0.4, k('dock-action'));
      await s.tap(2.6, k('dock-action'));
      await s.tap(4.0, k('dock-action'));
      await s.tap(5.8, k('dock-action'));
    });
  }
  shot('M03-slow-dark', 10, slow: true, (s) async {
    await s.home();
    await s.roll();
    await s.tap(0.4, k('dock-action'));
    await s.tap(5.0, k('dock-action'));
  });

  shot('M04-light', 10, (s) async {
    await s.home(prepare: () async => s.state.goTo(1));
    await s.roll();
    await s.tap(0.4, txt('To someone'));
    await s.tap(1.3, k('payee-picker'));
    await s.tap(2.2, txt('Amaya Jayasinghe'));
    await s.tap(3.1, k('amount-field'));
    for (final (i, key) in ['5', '0', '0', '0'].indexed) {
      await s.tap(3.9 + i * .3, k('key-$key'));
    }
    await s.tap(5.4, txt('Done'));
    await s.reveal(5.9, k('purpose-picker'));
    await s.tap(6.5, k('purpose-picker'));
    await s.tap(7.3, txt('Family support'));
  });

  Future<void> quickForm(Shot s) async {
    final payee = s.state.repo.payees.firstWhere((p) => p.name == 'Kasun Fernando');
    nav(s.t).push(MaterialPageRoute<void>(builder: (_) => TransferForm.send(payee: payee)));
  }

  shot('M04-dark', 8, (s) async {
    await s.home(prepare: () => quickForm(s));
    await s.roll();
    await s.tap(0.4, k('amount-field'));
    for (final (i, key) in ['2', '5', '0', '0'].indexed) {
      await s.tap(1.3 + i * .35, k('key-$key'));
    }
    await s.tap(3.0, txt('Done'));
    await s.tap(4.6, k('continue'));
  });
  shot('M04-slow-dark', 10, slow: true, (s) async {
    await s.home(prepare: () => quickForm(s));
    await s.roll();
    await s.tap(0.3, k('amount-field'));
    await s.tap(2.9, k('key-2'));
    await s.tap(3.7, k('key-5'));
    await s.tap(4.5, k('key-0'));
    await s.tap(5.3, k('key-0'));
    await s.tap(6.3, txt('Done'));
  });

  for (final (theme, seconds, confirm, authorise) in [('light', 11.0, 2.0, 3.9), ('dark', 13.0, 3.0, 5.5)]) {
    shot('M05-$theme', seconds, (s) async {
      await s.home(prepare: () async {
        final p = s.state.repo.payees.firstWhere((p) => p.name == 'Amaya Jayasinghe');
        nav(s.t).push(MaterialPageRoute<void>(
          builder: (_) => ReviewPage(
            request: PaymentRequest(
              requestId: newRequestId(),
              kind: PaymentKind.otherBank,
              fromAccountId: 'acc-sav',
              toName: p.name,
              toDetail: '${p.bank} · ${p.account}',
              amount: 500000,
              rail: Rail.cefts,
              purpose: 'Family support',
            ),
          ),
        ));
      });
      await s.roll();
      await s.tap(confirm, k('confirm-payment'));
      await s.tap(authorise, k('authorise'));
    });
  }

  shot('M06-light', 18, (s) async {
    await s.home();
    s.t.testTextInput.register();
    await s.roll();
    final page = find.byType(CustomScrollView);
    await s.tap(0.6, txt('Everyday Savings'));
    await s.scroll(2.4, page, 420, 1000);
    await s.tap(3.8, find.byType(TextField).first);
    const word = 'keells';
    for (var i = 1; i <= word.length; i++) {
      await s.at(4.4 + i * .16);
      s.t.testTextInput.enterText(word.substring(0, i));
    }
    await s.tap(7.0, find.byTooltip('Clear search'));
    FocusManager.instance.primaryFocus?.unfocus();
    await s.tap(8.0, txt('Money out'));
    await s.tap(9.2, txt('Filters'));
    await s.tap(10.5, txt('Dining'));
    await s.tap(11.6, txt('Show results'));
    await s.at(13.2);
    await s.tap(13.2, find.text('Uber Eats').first);
    await s.at(17);
    s.t.testTextInput.unregister();
  });

  shot('M07-light', 9, (s) async {
    await s.home(prepare: () async => s.state.goTo(2));
    await s.roll();
    await s.tap(0.8, find.byType(StatusPopover<CardStatus>));
    await s.tap(2.0, txt('Frozen'));
    await s.tap(5.8, txt('Unfreeze'));
  });

  shot('M10-dark', 6, (s) async {
    await s.home();
    await s.roll();
    await s.at(0.3);
    nav(s.t).push(MaterialPageRoute<void>(builder: (_) => const InsightsPage()));
    final list = find.byType(InsightsPage);
    await s.scroll(1.6, list, 460, 900);
    await s.tap(2.9, txt('Oct'));
  });

  shot('M11-light', 13, (s) async {
    await s.home(prepare: () async {
      s.state.goTo(3);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      nav(s.t).push(MaterialPageRoute<void>(builder: (_) => const SecurityPage()));
    });
    await s.roll();
    await s.tap(0.6, find.text('Remove').first);
    await s.tap(1.8, txt('Remove device'));
    await s.tap(3.4, find.byTooltip('Back'));
    await s.reveal(3.9, find.text('Appearance and accessibility'));
    await s.tap(4.5, txt('Appearance and accessibility'));
    await s.tap(5.3, txt('Hide balances'));
    await s.tap(6.6, txt('Dark'));
    await s.tap(8.2, k('simple-view'));
    await s.tap(10.0, find.byTooltip('Back'));
    await s.tap(10.9, k('tab-Home'));
  });

  shot('M11-dark', 6, (s) async {
    // A block body: awaiting push() would wait until the page is closed.
    await s.home(prepare: () async {
      nav(s.t).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
    });
    await s.roll();
    await s.tap(0.7, k('simple-view'));
    await s.tap(2.4, find.byTooltip('Back'));
  });

  Future<void> amountEntry(Shot s, double from, String digits) async {
    await s.tap(from, k('amount-field'));
    for (final (i, key) in digits.split('').indexed) {
      await s.tap(from + .7 + i * .18, k('key-$key'));
    }
    await s.tap(from + .9 + digits.length * .18, txt('Done'));
  }

  // Insufficient funds on the form, then the daily limit from a larger account.
  shot('M12-light', 10, (s) async {
    await s.home(prepare: () async {
      final payee = s.state.repo.payees.firstWhere((p) => p.name == 'Amaya Jayasinghe');
      nav(s.t).push(MaterialPageRoute<void>(builder: (_) => TransferForm.send(payee: payee)));
    });
    await s.roll();
    await amountEntry(s, 0.4, '600000');
    await s.tap(4.0, find.textContaining('Everyday Savings').first);
    await s.tap(5.2, find.textContaining('Current Account').last);
  });
  shot('M12-dark', 6, (s) async {
    await s.home(prepare: () => quickForm(s));
    await s.roll();
    await amountEntry(s, 0.4, '600000');
  });

  shot('W12-ios-dark', 6, calm: true, (s) async {
    await s.home();
    await s.roll();
    await s.tap(0.6, k('dock-action'));
    await s.tap(2.0, k('dock-action'));
    await s.tap(3.0, k('tab-Pay'));
    await s.tap(4.0, txt('To someone'));
  });
}
