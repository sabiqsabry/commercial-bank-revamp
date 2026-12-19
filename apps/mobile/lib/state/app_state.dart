import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/repository.dart';

/// App-wide preferences and session. Bank data lives in the repository.
class AppState extends ChangeNotifier {
  AppState(this.repo, this.prefs) {
    themeMode = ThemeMode.values.byName(prefs.getString('theme') ?? 'system');
    simpleView = prefs.getBool('simple') ?? false;
    onboarded = prefs.getBool('onboarded') ?? false;
    biometric = prefs.getBool('biometric') ?? true;
    balancesHidden = prefs.getBool('hidden') ?? false;
  }

  final BankingRepository repo;
  final SharedPreferences prefs;

  late ThemeMode themeMode;
  late bool simpleView, onboarded, biometric, balancesHidden;
  bool signedIn = false;

  /// Selected bottom tab.
  int tab = 0;
  void goTo(int i) {
    tab = i;
    notifyListeners();
  }

  /// A10 plays once per session.
  bool homeEntrancePlayed = false;

  void signIn() {
    signedIn = true;
    tab = 0;
    homeEntrancePlayed = false;
    notifyListeners();
  }

  void signOut() {
    signedIn = false;
    notifyListeners();
  }

  void setTheme(ThemeMode mode) {
    themeMode = mode;
    prefs.setString('theme', mode.name);
    notifyListeners();
  }

  void setSimpleView(bool v) {
    simpleView = v;
    prefs.setBool('simple', v);
    notifyListeners();
  }

  void setBiometric(bool v) {
    biometric = v;
    prefs.setBool('biometric', v);
    notifyListeners();
  }

  void toggleBalances() {
    balancesHidden = !balancesHidden;
    prefs.setBool('hidden', balancesHidden);
    notifyListeners();
  }

  void finishOnboarding() {
    onboarded = true;
    prefs.setBool('onboarded', true);
  }
}

/// Rebuilds dependants when preferences or bank data change.
class AppScope extends InheritedNotifier<Listenable> {
  AppScope({super.key, required this.state, required super.child})
      : super(notifier: Listenable.merge([state, state.repo]));
  final AppState state;

  static AppState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.state;
}

extension AppContext on BuildContext {
  AppState get app => AppScope.of(this);
  BankingRepository get repo => AppScope.of(this).repo;
}
