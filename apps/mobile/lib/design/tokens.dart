import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Semantic colours from shared/tokens.json. Features read these through
/// `context.c`; they never hard-code values.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.navy,
    required this.onNavy,
    required this.accent,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.ink,
    required this.muted,
    required this.line,
    required this.success,
    required this.warning,
    required this.error,
  });

  final Color primary, onPrimary, primarySoft, navy, onNavy, accent, bg, surface,
      surfaceAlt, ink, muted, line, success, warning, error;

  factory AppColors.fromJson(Map<String, dynamic> j) {
    Color c(String k) => Color(0xFF000000 | int.parse((j[k] as String).substring(1), radix: 16));
    return AppColors(
      primary: c('primary'),
      onPrimary: c('onPrimary'),
      primarySoft: c('primarySoft'),
      navy: c('navy'),
      onNavy: c('onNavy'),
      accent: c('accent'),
      bg: c('bg'),
      surface: c('surface'),
      surfaceAlt: c('surfaceAlt'),
      ink: c('ink'),
      muted: c('muted'),
      line: c('line'),
      success: c('success'),
      warning: c('warning'),
      error: c('error'),
    );
  }

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      navy: l(navy, other.navy),
      onNavy: l(onNavy, other.onNavy),
      accent: l(accent, other.accent),
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
    );
  }
}

class DesignTokens {
  DesignTokens(this.light, this.dark, this.type);
  final AppColors light, dark;
  final Map<String, double> type;

  static DesignTokens parse(String source) {
    final j = jsonDecode(source) as Map<String, dynamic>;
    return DesignTokens(
      AppColors.fromJson(j['color']['light']),
      AppColors.fromJson(j['color']['dark']),
      {for (final e in (j['type'] as Map<String, dynamic>).entries) e.key: (e.value as num).toDouble()},
    );
  }

  static Future<DesignTokens> load() async =>
      parse(await rootBundle.loadString('assets/shared/tokens.json'));
}

/// Radii and spacing mirror shared/tokens.json.
abstract final class R {
  static const sm = 10.0, md = 14.0, lg = 20.0, xl = 28.0, pill = 999.0;
}

abstract final class S {
  static const xs = 4.0, sm = 8.0, md = 12.0, lg = 16.0, xl = 24.0, xxl = 32.0, xxxl = 48.0;
}
