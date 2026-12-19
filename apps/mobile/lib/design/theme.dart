import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'tokens.dart';

extension ThemeContext on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Effective text scale, used to reflow rows at large sizes.
  double get textScale => MediaQuery.textScalerOf(this).scale(16) / 16;
}

const tabular = [FontFeature.tabularFigures()];

extension Money on TextStyle {
  TextStyle get num => copyWith(fontFeatures: tabular);
  TextStyle tint(Color color) => copyWith(color: color);
}

ThemeData buildTheme(DesignTokens t, Brightness brightness) {
  final c = brightness == Brightness.light ? t.light : t.dark;
  TextStyle s(String size, FontWeight w, {double height = 1.3, double ls = 0, Color? color}) =>
      TextStyle(
        fontFamily: 'Inter',
        fontSize: t.type[size],
        fontWeight: w,
        height: height,
        letterSpacing: ls,
        color: color ?? c.ink,
      );

  final text = TextTheme(
    displaySmall: s('display', FontWeight.w700, height: 1.15, ls: -0.9),
    headlineMedium: s('h1', FontWeight.w700, height: 1.2, ls: -0.6),
    titleLarge: s('h2', FontWeight.w600, height: 1.25, ls: -0.3),
    titleMedium: s('h3', FontWeight.w600, ls: -0.1),
    bodyLarge: s('body', FontWeight.w400, height: 1.4),
    bodyMedium: s('body', FontWeight.w400, height: 1.4),
    titleSmall: s('body', FontWeight.w600),
    labelLarge: s('body', FontWeight.w600),
    labelMedium: s('label', FontWeight.w500),
    bodySmall: s('label', FontWeight.w400, height: 1.4, color: c.muted),
    labelSmall: s('caption', FontWeight.w500, color: c.muted),
  );

  OutlineInputBorder border(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(R.md),
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Inter',
    extensions: [c],
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: c.primary, brightness: brightness).copyWith(
      primary: c.primary,
      onPrimary: c.onPrimary,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.muted,
      error: c.error,
      outline: c.muted,
      outlineVariant: c.line,
    ),
    textTheme: text,
    splashFactory: InkSparkle.constantTurbulenceSeedSplashFactory,
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.lg),
      hintStyle: text.bodyLarge!.tint(c.muted),
      errorStyle: text.bodySmall!.tint(c.error),
      errorMaxLines: 4,
      helperMaxLines: 4,
      helperStyle: text.bodySmall,
      // Control boundaries need 3:1, so the resting border uses `muted`.
      border: border(c.muted.withValues(alpha: .85)),
      enabledBorder: border(c.muted.withValues(alpha: .85)),
      focusedBorder: border(c.primary, 2),
      errorBorder: border(c.error),
      focusedErrorBorder: border(c.error, 2),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.ink,
      contentTextStyle: text.labelMedium!.tint(c.bg),
      behavior: SnackBarBehavior.floating,
      // Sits above the floating bar, so a message never blocks a tab.
      insetPadding: const EdgeInsets.fromLTRB(S.lg, 0, S.lg, 84),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md)),
    ),
    switchTheme: SwitchThemeData(
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.primary : c.surfaceAlt),
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.onPrimary : c.muted),
      trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.primary : c.muted),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: c.primary, inactiveTrackColor: c.surfaceAlt, thumbColor: c.primary),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.iOS: _CalmCupertino(),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.android: _PushFade(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: brightness == Brightness.light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
    ),
  );
}

/// B4: horizontal push with a content fade. Cross-fade only with reduced motion.
class _PushFade extends PageTransitionsBuilder {
  const _PushFade();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 350);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final a = CurvedAnimation(parent: animation, curve: Curvez.push);
    return SlideTransition(
      // Same tree either way, so switching the setting keeps the page's state.
      position: Tween(begin: Offset(context.reduceMotion ? 0 : .25, 0), end: Offset.zero).animate(a),
      child: FadeTransition(opacity: a, child: child),
    );
  }
}

/// The iOS push, reduced to a cross-fade when motion is reduced. A back swipe
/// still follows the finger.
class _CalmCupertino extends CupertinoPageTransitionsBuilder {
  const _CalmCupertino();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final calm = context.reduceMotion && !route.popGestureInProgress;
    return super.buildTransitions<T>(
      route,
      context,
      calm ? kAlwaysCompleteAnimation : animation,
      calm ? kAlwaysDismissedAnimation : secondaryAnimation,
      FadeTransition(opacity: calm ? animation : kAlwaysCompleteAnimation, child: child),
    );
  }
}
