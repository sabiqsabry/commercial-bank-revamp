/// A12: bottom sheet driven by a spring (300/34 in, 280/32 out) with a 23%
/// scrim, drag to dismiss, and a plain fade when motion is reduced.
library;

import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'motion.dart';
import 'theme.dart';
import 'tokens.dart';
import 'widgets.dart';

Future<T?> showAppSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) =>
    Navigator.of(context, rootNavigator: true).push<T>(_SheetRoute<T>(title, builder, context.reduceMotion));

class _SheetRoute<T> extends PopupRoute<T> {
  _SheetRoute(this.title, this.builder, this.reduce);
  final String title;
  final WidgetBuilder builder;
  final bool reduce;

  @override
  Color get barrierColor => Colors.black.withValues(alpha: .23);
  @override
  bool get barrierDismissible => true;
  @override
  String get barrierLabel => 'Close $title';
  @override
  Duration get transitionDuration => Duration(milliseconds: reduce ? 150 : 470);
  @override
  Duration get reverseTransitionDuration => Duration(milliseconds: reduce ? 150 : 340);

  @override
  Simulation? createSimulation({required bool forward}) => reduce
      ? null
      : SpringSimulation(forward ? Springs.sheetIn : Springs.sheetOut, controller!.value, forward ? 1 : 0, 0,
          snapToEnd: true);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final media = MediaQuery.of(context);
    final sheet = Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 640, maxHeight: media.size.height - media.padding.top - 12),
        child: Semantics(
          scopesRoute: true,
          namesRoute: true,
          label: title,
          explicitChildNodes: true,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(R.xl)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
              child: Material(
                // Near-opaque so amounts stay legible.
                color: context.c.surface.withValues(alpha: .96),
                child: Padding(
                  padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onVerticalDragUpdate: (d) {
                          final h = context.size?.height ?? 500;
                          controller!.value -= d.primaryDelta! / h;
                        },
                        onVerticalDragEnd: (d) {
                          if (d.primaryVelocity! > 500 || controller!.value < .65) {
                            Navigator.of(context).pop();
                          } else {
                            controller!.forward();
                          }
                        },
                        child: Column(
                          children: [
                            const SizedBox(height: S.sm),
                            Container(width: 40, height: 5, decoration: BoxDecoration(color: context.c.line, borderRadius: BorderRadius.circular(R.pill))),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(S.xl, S.xs, S.md, S.xs),
                              child: Row(
                                children: [
                                  Expanded(child: Semantics(header: true, child: Text(title, style: context.text.titleLarge))),
                                  CircleIconButton(
                                    icon: LucideIcons.x,
                                    label: 'Close',
                                    background: Colors.transparent,
                                    onPressed: () => Navigator.of(context).pop(),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(S.xl, 0, S.xl, S.xl + media.padding.bottom),
                          child: Builder(builder: builder),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return sheet;
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (reduce) return FadeTransition(opacity: animation, child: child);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (_, child) => FractionalTranslation(translation: Offset(0, 1 - animation.value), child: child),
    );
  }
}

/// A picker list in a sheet.
Future<T?> pickFrom<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T) label,
  String Function(T)? caption,
  Widget Function(T)? leading,
  T? selected,
}) =>
    showAppSheet<T>(
      context,
      title: title,
      builder: (context) => Column(
        children: [
          for (final item in items)
            AppRow(
              title: label(item),
              subtitle: caption?.call(item),
              leading: leading?.call(item),
              selected: item == selected,
              onTap: () => Navigator.pop(context, item),
            ),
        ],
      ),
    );

/// Confirmation sheet. Cancel is as easy to find as continue.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async =>
    await showAppSheet<bool>(
      context,
      title: title,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(destructive ? LucideIcons.triangleAlert : LucideIcons.info,
                  color: destructive ? context.c.error : context.c.primary),
              const SizedBox(width: S.md),
              Expanded(child: Text(message, style: context.text.bodyLarge)),
            ],
          ),
          const SizedBox(height: S.xl),
          AppButton(confirmLabel,
              kind: destructive ? ButtonKind.danger : ButtonKind.primary, onPressed: () => Navigator.pop(context, true)),
          const SizedBox(height: S.sm),
          AppButton('Cancel', kind: ButtonKind.secondary, onPressed: () => Navigator.pop(context, false)),
        ],
      ),
    ) ??
    false;
