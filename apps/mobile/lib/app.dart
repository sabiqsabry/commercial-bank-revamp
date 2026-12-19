import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design/motion.dart';
import 'design/theme.dart';
import 'design/tokens.dart';
import 'design/widgets.dart';
import 'features/auth/onboarding.dart';
import 'features/auth/sign_in.dart';
import 'features/auth/splash.dart';
import 'features/shell/shell.dart';
import 'state/app_state.dart';

class BankApp extends StatefulWidget {
  const BankApp({super.key, required this.state, required this.tokens, this.showSplash = true});
  final AppState state;
  final DesignTokens tokens;
  final bool showSplash;

  @override
  State<BankApp> createState() => _BankAppState();
}

class _BankAppState extends State<BankApp> with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // MediaQuery does not carry iOS Reduce Motion, so nothing else rebuilds us.
  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  Widget build(BuildContext context) => AppScope(
        state: widget.state,
        child: ListenableBuilder(
          listenable: widget.state,
          builder: (context, _) => MaterialApp(
            title: 'ComBank concept',
            debugShowCheckedModeBanner: false,
            navigatorKey: _navigator,
            theme: buildTheme(widget.tokens, Brightness.light),
            darkTheme: buildTheme(widget.tokens, Brightness.dark),
            themeMode: widget.state.themeMode,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              var scale = media.textScaler.scale(16) / 16;
              if (widget.state.simpleView) scale = scale * 1.15 < 1.2 ? 1.2 : scale * 1.15;
              // One flag for the whole app: Android's "remove animations", iOS
              // Reduce Motion, and the simple view (as on the web).
              final calm = media.disableAnimations ||
                  WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion ||
                  widget.state.simpleView;
              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(scale.clamp(.85, 2.0)), disableAnimations: calm),
                // Status bar icons follow the theme. Without this, pages with no
                // app bar keep the white icons left behind by the navy header.
                child: AnnotatedRegion<SystemUiOverlayStyle>(
                  value: Theme.of(context).brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
                  child: SessionGuard(
                    active: widget.state.signedIn,
                    onExpired: () {
                      _navigator.currentState?.popUntil((r) => r.isFirst);
                      widget.state.signOut();
                    },
                    child: child!,
                  ),
                ),
              );
            },
            home: _Root(showSplash: widget.showSplash),
          ),
        ),
      );
}

class _Root extends StatefulWidget {
  const _Root({required this.showSplash});
  final bool showSplash;
  @override
  State<_Root> createState() => _RootState();
}

class _RootState extends State<_Root> {
  late bool _splash = widget.showSplash;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final Widget page;
    if (app.signedIn) {
      page = const Shell(key: ValueKey('shell'));
    } else if (_splash) {
      page = Splash(key: const ValueKey('splash'), firstRun: !app.onboarded, onDone: () => setState(() => _splash = false));
    } else if (!app.onboarded) {
      page = Onboarding(key: const ValueKey('onboarding'), onDone: () => setState(app.finishOnboarding));
    } else {
      page = const SignIn(key: ValueKey('signin'));
    }
    return AnimatedSwitcher(duration: context.motion(const Duration(milliseconds: 240)), child: page);
  }
}

/// Hides content in the app switcher, and warns before signing out an idle
/// session.
class SessionGuard extends StatefulWidget {
  const SessionGuard({
    super.key,
    required this.active,
    required this.onExpired,
    required this.child,
    this.idle = const Duration(minutes: 4),
    this.warning = 60,
  });
  final bool active;
  final VoidCallback onExpired;
  final Widget child;
  final Duration idle;
  final int warning;

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard> with WidgetsBindingObserver {
  Timer? _idle, _countdown;
  int? _left;
  bool _covered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reset();
  }

  @override
  void didUpdateWidget(SessionGuard old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => setState(() => _covered = state != AppLifecycleState.resumed);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idle?.cancel();
    _countdown?.cancel();
    super.dispose();
  }

  void _reset() {
    _idle?.cancel();
    _countdown?.cancel();
    _left = null;
    if (!widget.active) return;
    _idle = Timer(widget.idle, _warn);
  }

  void _warn() {
    setState(() => _left = widget.warning);
    _countdown = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_left! <= 1) {
        _reset();
        widget.onExpired();
        setState(() {});
      } else {
        setState(() => _left = _left! - 1);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) {
          if (widget.active && _left == null) _reset();
        },
        child: Stack(
          children: [
            widget.child,
            if (_left != null && widget.active)
              Positioned.fill(
                child: Material(
                  color: Colors.black54,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(S.xl),
                      child: Semantics(
                        scopesRoute: true,
                        namesRoute: true,
                        label: 'Are you still there?',
                        explicitChildNodes: true,
                        child: AppCard(
                          padding: const EdgeInsets.all(S.xl),
                          child: SingleChildScrollView(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text('Are you still there?', style: context.text.titleLarge),
                              const SizedBox(height: S.sm),
                              Text('For your safety you will be signed out in $_left seconds.', textAlign: TextAlign.center),
                              const SizedBox(height: S.lg),
                              AppButton('Stay signed in', onPressed: () => setState(_reset)),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (_covered && widget.active)
              Positioned.fill(
                child: ColoredBox(color: context.c.bg, child: const Center(child: BankLogo(width: 220))),
              ),
          ],
        ),
      );
}
