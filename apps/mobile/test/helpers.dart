import 'dart:io';

import 'package:combank_refresh/app.dart';
import 'package:combank_refresh/data/mock_repository.dart';
import 'package:combank_refresh/design/tokens.dart';
import 'package:combank_refresh/state/app_state.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String mockJson() => File('assets/shared/mock-data.json').readAsStringSync();
String tokensJson() => File('assets/shared/tokens.json').readAsStringSync();

MockBankingRepository testRepo() => MockBankingRepository(latency: Duration.zero, source: mockJson());

/// Real Inter metrics, so overflow checks mean something.
Future<void> loadFonts() async {
  final loader = FontLoader('Inter');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    loader.addFont(Future.value(ByteData.view(File('assets/fonts/Inter-$w.ttf').readAsBytesSync().buffer)));
  }
  await loader.load();
}

Future<(AppState, BankApp)> makeApp({Map<String, Object> prefs = const {'onboarded': true}, bool preload = true}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final repo = testRepo();
  if (preload) await repo.load();
  final state = AppState(repo, await SharedPreferences.getInstance());
  return (state, BankApp(state: state, tokens: DesignTokens.parse(tokensJson()), showSplash: false));
}
