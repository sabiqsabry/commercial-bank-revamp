import 'package:combank_refresh/app.dart';
import 'package:combank_refresh/data/mock_repository.dart';
import 'package:combank_refresh/design/tokens.dart';
import 'package:combank_refresh/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void initLive() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
}

Future<AppState> start(WidgetTester t, {bool onboarded = true, bool splash = false}) async {
  SharedPreferences.setMockInitialValues({'onboarded': onboarded, 'theme': 'light'});
  final state = AppState(MockBankingRepository(latency: const Duration(milliseconds: 250)), await SharedPreferences.getInstance());
  await t.pumpWidget(BankApp(state: state, tokens: await DesignTokens.load(), showSplash: splash));
  return state;
}

Future<void> wait(WidgetTester t, [int ms = 900]) async {
  await Future<void>.delayed(Duration(milliseconds: ms));
  await t.pump();
}

Future<void> tap(WidgetTester t, Finder f, [int ms = 900]) async {
  await t.ensureVisible(f);
  await wait(t, 150);
  await t.tap(f);
  await wait(t, ms);
}

NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);
