import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/mock_repository.dart';
import 'design/tokens.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter (font)'], await rootBundle.loadString('assets/fonts/Inter-LICENSE.txt'));
  });
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(statusBarColor: Colors.transparent));
  final state = AppState(MockBankingRepository(), await SharedPreferences.getInstance());
  runApp(BankApp(state: state, tokens: await DesignTokens.load()));
}
