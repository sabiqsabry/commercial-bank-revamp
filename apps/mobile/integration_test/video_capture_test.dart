/// Plays the customer workflows for the film while
/// videos/scripts/capture/record_ios.py records the simulator. Test code only.
///
/// Protocol (stdout), times in ms from time zero, positions from 0 to 1:
/// `REC:start <clip>`, `REC:ev <type> <ms> <x> <y> <x2> <y2> <label>`,
/// `REC:stop <clip> <seconds>`. A magenta frame marks time zero.
/// `--dart-define=CLIPS=a,b` records only those clips.
library;

import 'package:combank_refresh/app.dart';
import 'package:combank_refresh/data/mock_repository.dart';
import 'package:combank_refresh/design/tokens.dart';
import 'package:combank_refresh/domain/models.dart';
import 'package:combank_refresh/state/app_state.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

const _only = String.fromEnvironment('CLIPS');

/// The bank that does not answer: the demo's own "timeout" hook, without
/// typing the trigger word on screen.
class _NoAnswer extends MockBankingRepository {
  _NoAnswer() : super(latency: const Duration(milliseconds: 250));
  @override
  Future<Receipt> submit(PaymentRequest r) => super.submit(PaymentRequest(
        requestId: r.requestId,
        kind: r.kind,
        fromAccountId: r.fromAccountId,
        toName: r.toName,
        toDetail: r.toDetail,
        amount: r.amount,
        toAccountId: r.toAccountId,
        note: 'timeout',
      ));
}

class Shot {
  Shot(this.t, this.name);
  final WidgetTester t;
  final String name;
  late AppState state;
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

  Future<void> wait(int ms) => Future<void>.delayed(Duration(milliseconds: ms));
  Size get _size => t.view.physicalSize / t.view.devicePixelRatio;

  void log(String type, String label, [Offset? a, Offset? b]) {
    String f(double v, double of) => (v / of).toStringAsFixed(4);
    final p = a ?? Offset.zero, q = b ?? Offset.zero;
    // ignore: avoid_print
    print('REC:ev $type ${_clock.elapsedMilliseconds} ${f(p.dx, _size.width)} ${f(p.dy, _size.height)} '
        '${f(q.dx, _size.width)} ${f(q.dy, _size.height)} $label');
  }

  void screen(String label) => log('screen', label);

  /// Logs a result moment and holds on it.
  Future<void> result(String label, [int hold = 2800]) async {
    log('result', label);
    await wait(hold);
  }

  /// Starts recording on [first] frame of the app (launch) or on a settled Home.
  Future<void> begin({bool dark = false, bool launch = false, MockBankingRepository? repo}) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'theme': dark ? 'dark' : 'light'});
    state = AppState(repo ?? MockBankingRepository(latency: const Duration(milliseconds: 250)), await SharedPreferences.getInstance());
    final tokens = await DesignTokens.load();
    if (launch) {
      await t.pumpWidget(_rig(null));
    } else {
      state.signIn();
      await t.pumpWidget(_rig(BankApp(state: state, tokens: tokens, showSplash: false)));
      await wait(3000);
    }
    // ignore: avoid_print
    print('REC:start $name');
    await wait(2000);
    _cover.value = true;
    await wait(700);
    _cover.value = false;
    if (launch) await t.pumpWidget(_rig(BankApp(state: state, tokens: tokens, showSplash: true)));
    await t.pump();
    _clock.start();
  }

  /// `.last` finders throw instead of being empty while nothing matches.
  bool _found(Finder f) {
    try {
      return f.evaluate().isNotEmpty;
    } on StateError {
      return false;
    }
  }

  Future<void> waitFor(Finder f) async {
    for (var i = 0; i < 80 && !_found(f); i++) {
      await wait(100);
    }
    if (!_found(f)) throw StateError('not found: ${f.describeMatch(Plurality.one)}');
  }

  /// Scrolls so that [f] is comfortably on screen, if it is not already.
  Future<void> reveal(Finder f, {double at = .55, bool always = false}) async {
    await waitFor(f);
    final y = t.getCenter(f).dy;
    if (!always && y > 90 && y < _size.height - 150) return;
    log('scroll', 'scroll');
    await Scrollable.ensureVisible(t.element(f), alignment: at, duration: const Duration(milliseconds: 800), curve: Curves.easeInOutCubic);
    await wait(500);
  }

  /// A real touch: no test crosshair is painted, unlike WidgetTester.tap.
  Future<void> tap(Finder f, String label, {int after = 1100, bool scroll = true}) async {
    await waitFor(f);
    if (scroll) await reveal(f);
    final p = t.getCenter(f);
    log('tap', label, p);
    final id = ++_pointer;
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(viewId: t.view.viewId, pointer: id, position: p));
    await wait(120);
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(viewId: t.view.viewId, pointer: id, position: p));
    await wait(after);
  }

  Future<void> drag(Offset from, Offset to, String label, {int ms = 800, int after = 900}) async {
    log('drag', label, from, to);
    final id = ++_pointer, view = t.view.viewId;
    GestureBinding.instance.handlePointerEvent(PointerDownEvent(viewId: view, pointer: id, position: from));
    var last = from;
    final steps = ms ~/ 16;
    for (var i = 1; i <= steps; i++) {
      await wait(16);
      final p = Offset.lerp(from, to, Curves.easeInOut.transform(i / steps))!;
      GestureBinding.instance.handlePointerEvent(PointerMoveEvent(viewId: view, pointer: id, position: p, delta: p - last));
      last = p;
    }
    await wait(120);
    GestureBinding.instance.handlePointerEvent(PointerUpEvent(viewId: view, pointer: id, position: to));
    await wait(after);
  }

  /// Smooth scroll of the first scrollable inside [within].
  Future<void> scroll(Finder within, double to, {int ms = 1200, int after = 1200}) async {
    final s = t.state<ScrollableState>(find.descendant(of: within, matching: find.byType(Scrollable)).first);
    log('scroll', 'scroll');
    await s.position.animateTo(to.clamp(0, s.position.maxScrollExtent), duration: Duration(milliseconds: ms), curve: Curves.easeInOutCubic);
    await wait(after);
  }

  Future<void> type(Finder field, String word, String label, {int after = 1200}) async {
    log('type', label, t.getCenter(field));
    t.testTextInput.register();
    for (var i = 1; i <= word.length; i++) {
      await wait(190);
      t.testTextInput.enterText(word.substring(0, i));
    }
    await wait(after);
    t.testTextInput.unregister();
  }

  Future<void> keys(String digits) async {
    for (final d in digits.split('')) {
      await tap(k('key-$d'), 'key $d', after: 250, scroll: false);
    }
  }

  Future<void> amount(String digits, {int after = 1400}) async {
    await tap(k('amount-field'), 'Amount', after: 900);
    await keys(digits);
    await wait(500);
    await tap(txt('Done'), 'Done', after: after, scroll: false);
  }

  /// Review screen to receipt.
  Future<void> authorise() async {
    await tap(k('confirm-payment'), 'Confirm payment', after: 1600);
    screen('Authorise (Face ID, simulated)');
    await tap(k('authorise'), 'Confirm with Face ID', after: 300);
  }

  Future<void> end() async {
    final seconds = (_clock.elapsedMilliseconds / 1000 * 60).round() / 60;
    // ignore: avoid_print
    print('REC:stop $name ${seconds.toStringAsFixed(3)}');
    await wait(2500);
  }
}

Finder k(String key) => find.byKey(ValueKey(key));
Finder txt(String s) => find.text(s).last;
Finder tip(String s) => find.byTooltip(s);

final search = find.byType(TextField).first;

void shot(String name, Future<void> Function(Shot s) script) {
  if (_only.isNotEmpty && !_only.split(',').contains(name)) return;
  testWidgets(name, (t) async {
    final binding = t.binding as LiveTestWidgetsFlutterBinding;
    binding.shouldPropagateDevicePointerEvents = true;
    try {
      final s = Shot(t, name);
      await script(s);
      await s.end();
      await t.pumpWidget(const SizedBox());
    } finally {
      binding.shouldPropagateDevicePointerEvents = false;
    }
  });
}

void main() {
  initLive();

  shot('I01-signin-home', (s) async {
    await s.begin(launch: true);
    await s.waitFor(txt('Use Face ID (simulated)'));
    await s.wait(1500);
    s.screen('Sign in');
    await s.tap(txt('Use Face ID (simulated)'), 'Use Face ID (simulated)', after: 1800);
    await s.tap(txt('Sign in with Face ID'), 'Sign in with Face ID', after: 400);
    await s.waitFor(k('hide-balance'));
    s.screen('Home');
    await s.wait(3000);
    await s.tap(k('hide-balance'), 'Hide balances', after: 1800);
    await s.tap(k('hide-balance'), 'Show balances', after: 1800);
    await s.scroll(k('home-scroll'), 330, ms: 1400, after: 400);
    await s.result('Bill due under Coming up', 3500);
  });

  shot('I02-pay-bill', (s) async {
    await s.begin();
    s.screen('Home (balance before)');
    await s.wait(2200);
    await s.scroll(k('home-scroll'), 330, after: 1300);
    s.screen('Home > Coming up');
    await s.tap(txt(s.state.repo.savedBillers.firstWhere((b) => b.due == 842000).nickname), 'Electricity bill in Coming up', after: 1800, scroll: false);
    s.screen('Pay bill form');
    await s.wait(700);
    await s.tap(k('continue'), 'Continue', after: 2200);
    s.screen('Review');
    await s.wait(800);
    await s.authorise();
    await s.waitFor(k('receipt-done'));
    await s.result('Receipt: Bill paid', 3500);
    await s.tap(k('receipt-done'), 'Done', after: 1200);
    s.screen('Home');
    await s.scroll(k('home-scroll'), 0, ms: 900, after: 300);
    await s.result('Home balance has changed', 4000);
  });

  shot('I04-send-amma', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(1000);
    await s.tap(k('dock-action'), 'Quick actions', after: 1700);
    s.screen('Quick-action menu');
    await s.tap(txt('Send money'), 'Send money', after: 1500);
    s.screen('Send money form');
    await s.tap(k('payee-picker'), 'To', after: 1500);
    s.screen('Choose a payee');
    final payeeSearch = find.byType(TextField).last;
    await s.tap(payeeSearch, 'Search payees', after: 300, scroll: false);
    await s.type(payeeSearch, 'amma', 'amma', after: 1400);
    await s.tap(txt('Dinithi Perera'), 'Saved payee Dinithi Perera (nickname Amma)', after: 1400, scroll: false);
    await s.amount('25000', after: 1200);
    await s.reveal(find.textContaining('Fee LKR').last, at: .6, always: true);
    await s.result('Fee and arrival for each rail', 2500);
    await s.tap(k('purpose-picker'), 'Purpose of payment', after: 1300);
    await s.tap(txt('Family support'), 'Family support', after: 1200, scroll: false);
    await s.tap(k('continue'), 'Continue', after: 2500);
    s.screen('Review');
    await s.wait(800);
    await s.authorise();
    await s.waitFor(k('receipt-done'));
    await s.result('Receipt: Money sent', 3800);
  });

  shot('I05a-not-enough', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(800);
    await s.tap(txt('Send'), 'Send', after: 1500);
    s.screen('Send money form');
    await s.tap(k('payee-picker'), 'To', after: 1300);
    await s.tap(txt('Kasun Fernando'), 'Kasun Fernando', after: 1200, scroll: false);
    await s.amount('495000', after: 600);
    await s.result('Not enough money: caught on the form, Continue is off', 3500);
  });

  shot('I05b-unknown-result', (s) async {
    await s.begin(repo: _NoAnswer());
    s.screen('Home');
    await s.wait(800);
    await s.tap(txt('Transfer'), 'Transfer', after: 1500);
    s.screen('Between my accounts');
    await s.amount('5000', after: 1000);
    await s.tap(k('continue'), 'Continue', after: 2000);
    s.screen('Review');
    await s.authorise();
    await s.waitFor(k('unknown-history'));
    await s.result("We can't confirm this yet. Do not send it again.", 4000);
    await s.tap(k('unknown-history'), 'Open transaction history', after: 800);
    await s.result('Transaction history', 2800);
  });

  shot('I06a-card-freeze-limit', (s) async {
    await s.begin();
    await s.wait(800);
    await s.tap(k('tab-Cards'), 'Cards tab', after: 1800);
    s.screen('Cards');
    await s.tap(txt('Freeze'), 'Freeze', after: 800);
    await s.result('Card frozen', 2600);
    await s.tap(txt('Unfreeze'), 'Unfreeze', after: 800);
    await s.result('Card active again', 2400);
    await s.tap(txt('Limits'), 'Limits', after: 1500);
    s.screen('Daily card limit');
    final slider = find.byType(Slider);
    await s.waitFor(slider);
    final r = s.t.getRect(slider);
    final x = r.left + 24 + (r.width - 48) * .4;
    await s.drag(Offset(x, r.center.dy), Offset(x - (r.width - 48) * .2, r.center.dy), 'Lower daily limit', ms: 1100, after: 1300);
    await s.tap(txt('Save limit'), 'Save limit', after: 800, scroll: false);
    await s.result('Daily limit saved', 3000);
  });

  shot('I06b-pay-card', (s) async {
    await s.begin();
    await s.wait(800);
    await s.tap(k('tab-Cards'), 'Cards tab', after: 1700);
    s.screen('Cards');
    final credit = s.state.repo.cards.firstWhere((c) => c.isCredit);
    await s.tap(find.bySemanticsLabel('Show ${credit.label}'), 'Credit card', after: 1600);
    await s.reveal(txt('Pay this card'), at: .7, always: true);
    await s.wait(1000);
    await s.tap(txt('Pay this card'), 'Pay this card', after: 1600);
    s.screen('Pay credit card');
    await s.tap(txt('Minimum'), 'Minimum', after: 1400);
    await s.tap(k('continue'), 'Continue', after: 2000);
    s.screen('Review');
    await s.authorise();
    await s.waitFor(k('receipt-done'));
    await s.result('Receipt: Payment complete', 3200);
    await s.tap(k('receipt-done'), 'Done', after: 1200);
  });

  shot('I06c-scan-qr', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(900);
    await s.tap(txt('Scan QR'), 'Scan QR', after: 600);
    s.screen('Scan to pay (simulated, proposed integration)');
    await s.waitFor(txt('Sample Corner Café'));
    await s.result('Code found: Sample Corner Café', 1800);
    await s.amount('850', after: 1200);
    await s.tap(k('continue'), 'Continue', after: 1900);
    s.screen('Review');
    await s.authorise();
    await s.waitFor(k('receipt-done'));
    await s.result('Receipt: Payment complete', 3200);
  });

  shot('I08a-insights', (s) async {
    await s.begin();
    await s.wait(600);
    await s.reveal(txt('Insights'), at: .5, always: true);
    await s.wait(900);
    await s.tap(txt('Insights'), 'Insights', after: 2200);
    s.screen('Insights: this month');
    await s.tap(tip('Previous month').evaluate().isEmpty ? find.bySemanticsLabel('Previous month') : tip('Previous month'), 'Previous month', after: 2000);
    await s.result('Previous month by category', 1500);
    final page = find.byType(Scaffold).last;
    await s.scroll(page, 300, after: 2000);
    await s.scroll(page, 700, after: 2500);
  });

  shot('I08b-open-fd', (s) async {
    await s.begin();
    await s.wait(600);
    await s.reveal(txt('Deposits and loans'), at: .5, always: true);
    await s.wait(800);
    await s.tap(txt('Deposits and loans'), 'Deposits and loans', after: 2000);
    s.screen('Deposits and loans');
    await s.tap(txt('Open a fixed deposit'), 'Open a fixed deposit', after: 1800);
    s.screen('Open a fixed deposit');
    await s.tap(txt('6 months'), '6 months', after: 1500);
    await s.reveal(find.textContaining('Sample rates'), at: .8, always: true);
    await s.result('Maturity preview, 6 months', 2000);
    await s.tap(txt('12 months'), '12 months', after: 800);
    await s.result('Maturity preview, 12 months', 2200);
    await s.tap(txt('Review deposit'), 'Review deposit', after: 2500);
    s.screen('Confirm sheet');
    await s.tap(find.textContaining('Open deposit of').last, 'Open deposit', after: 800, scroll: false);
    await s.waitFor(txt('Deposit opened'));
    await s.result('Deposit opened', 3500);
  });

  shot('I08c-loan-schedule', (s) async {
    await s.begin();
    await s.wait(600);
    await s.reveal(txt('Deposits and loans'), at: .5, always: true);
    await s.wait(800);
    await s.tap(txt('Deposits and loans'), 'Deposits and loans', after: 1800);
    await s.tap(txt('Loans'), 'Loans', after: 1500);
    await s.tap(txt(s.state.repo.loans.first.label), 'Personal loan', after: 2200);
    s.screen('Loan');
    await s.reveal(txt('Repayment schedule'), at: .08, always: true);
    await s.result('Repayment schedule', 3500);
  });

  shot('I09a-theme-switch', (s) async {
    await s.begin();
    s.screen('Home (light)');
    await s.wait(1200);
    await s.tap(k('tab-More'), 'More tab', after: 1500);
    await s.tap(txt('Appearance and accessibility'), 'Appearance and accessibility', after: 1800);
    s.screen('Appearance and accessibility (light)');
    await s.tap(txt('Dark'), 'Dark', after: 300);
    await s.result('The app is dark', 2500);
    await s.tap(tip('Back'), 'Back', after: 1400);
    await s.tap(k('tab-Home'), 'Home tab', after: 500);
    await s.result('Home (dark)', 3000);
  });

  shot('I09b-notifications', (s) async {
    await s.begin(dark: true);
    s.screen('Home');
    await s.wait(1000);
    await s.tap(find.bySemanticsLabel(RegExp('^Notifications')).first, 'Bell', after: 2200);
    s.screen('Notifications');
    await s.tap(txt('New sign-in on this device'), 'New sign-in alert', after: 2400);
    s.screen('Alert detail');
    await s.tap(txt('Review your devices'), 'Review your devices', after: 800, scroll: false);
    await s.result('Security: your devices', 3000);
  });

  shot('I09c-security', (s) async {
    await s.begin(dark: true);
    await s.wait(700);
    await s.tap(k('tab-More'), 'More tab', after: 1400);
    await s.tap(txt('Security'), 'Security', after: 2000);
    s.screen('Security');
    await s.tap(find.text('Remove').first, 'Remove Chrome on MacBook', after: 1800);
    await s.tap(txt('Remove device'), 'Remove device', after: 500, scroll: false);
    await s.result('Device removed', 2600);
    await s.tap(txt('Transaction limits'), 'Transaction limits', after: 2000);
    s.screen('Transaction limits');
    await s.tap(txt('To other banks'), 'To other banks', after: 1700);
    s.screen('Edit limit');
    await s.tap(k('amount-field'), 'Daily limit', after: 900);
    for (var i = 0; i < 9 && find.byKey(const ValueKey('key-del')).evaluate().isNotEmpty; i++) {
      await s.tap(k('key-del'), 'delete', after: 90, scroll: false);
    }
    await s.keys('200000');
    await s.wait(500);
    await s.tap(txt('Done'), 'Done', after: 1400, scroll: false);
    await s.tap(txt('Save limit'), 'Save limit', after: 500);
    await s.result('Lower limit saved', 3000);
  });

  shot('I09d-large-text-simple', (s) async {
    await s.begin(dark: true);
    s.screen('Home');
    await s.wait(900);
    await s.tap(k('tab-More'), 'More tab', after: 1400);
    await s.tap(txt('Appearance and accessibility'), 'Appearance and accessibility', after: 1800);
    await s.tap(k('simple-view'), 'Larger text & simple view', after: 500);
    await s.result('Larger text on', 2200);
    await s.tap(tip('Back'), 'Back', after: 1300);
    await s.tap(k('tab-Home'), 'Home tab', after: 600);
    await s.result('Home in simple view', 2600);
    await s.scroll(k('home-scroll'), 300, after: 2200);
  });

  // Last: the system share sheet stays open until the app is closed.
  shot('I03-find-payment', (s) async {
    await s.begin();
    s.screen('Home');
    await s.wait(900);
    await s.tap(txt('Everyday Savings'), 'Everyday Savings', after: 2000);
    s.screen('Account');
    await s.reveal(search, at: .12, always: true);
    await s.wait(600);
    await s.tap(search, 'Search transactions', after: 400, scroll: false);
    await s.type(search, 'keells', 'keells', after: 800);
    FocusManager.instance.primaryFocus?.unfocus();
    await s.result('Search results', 1600);
    await s.tap(find.textContaining('Keells').first, 'Keells transaction', after: 2200);
    s.screen('Transaction receipt');
    await s.wait(800);
    await s.tap(txt('Share receipt'), 'Share receipt', after: 600);
    await s.result('System share sheet with the receipt', 3800);
  });
}
