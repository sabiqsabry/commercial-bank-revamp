/// A12: bottom sheet driven by a spring (300/34 in, 280/32 out) with a 23%
/// scrim, drag to dismiss, and a plain fade when motion is reduced.
library;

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

  /// Measures the sheet itself: it travels and dismisses by its own height.
  final _sheetKey = GlobalKey();
  double get _height => (_sheetKey.currentContext?.findRenderObject() as RenderBox?)?.size.height ?? 500;

  /// Release speed in sheet heights per second, handed to the next spring.
  double _velocity = 0;

  /// A finger is moving the sheet (not merely the entrance still running).
  bool _dragging = false;
  bool get pulled => _dragging && controller!.value < 1;

  /// Follows the finger; [dy] is positive downwards.
  void dragBy(double dy) {
    if (!isCurrent) return;
    _dragging = true;
    controller!.value = (controller!.value - dy / _height).clamp(.001, 1.0);
  }

  /// [velocity] in logical pixels per second, positive downwards.
  void release(double velocity) {
    if (!isCurrent || !_dragging) return;
    _dragging = false;
    _velocity = -velocity / _height;
    final pulledBy = 1 - controller!.value;
    if (velocity > 500 || (pulledBy > .4 && velocity > -500)) {
      navigator!.pop();
    } else if (controller!.value < 1) {
      controller!.animateWith(SpringSimulation(Springs.sheetIn, controller!.value, 1, _velocity, snapToEnd: true));
      _velocity = 0;
    }
  }

  @override
  Simulation? createSimulation({required bool forward}) => reduce
      ? null
      : SpringSimulation(forward ? Springs.sheetIn : Springs.sheetOut, controller!.value, forward ? 1 : 0,
          forward ? 0 : _velocity, snapToEnd: true);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    final media = MediaQuery.of(context);
    final sheet = ConstrainedBox(
      key: _sheetKey,
      constraints: BoxConstraints(maxWidth: 640, maxHeight: media.size.height - media.padding.top - 12),
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        label: title,
        explicitChildNodes: true,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(R.xl)),
          child: Material(
            color: context.c.surface,
            child: Padding(
              padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onVerticalDragUpdate: (d) => dragBy(d.primaryDelta!),
                    onVerticalDragEnd: (d) => release(d.primaryVelocity ?? 0),
                    onVerticalDragCancel: () => release(0),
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
                      // Dragging down from the top of the content pulls the sheet.
                      physics: _SheetPhysics(this),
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
    );
    return Align(
      alignment: Alignment.bottomCenter,
      child: reduce
          ? sheet
          : AnimatedBuilder(
              animation: animation,
              child: sheet,
              builder: (_, child) => FractionalTranslation(translation: Offset(0, 1 - animation.value), child: child),
            ),
    );
  }

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) =>
      reduce ? FadeTransition(opacity: animation, child: child) : child;
}

class _SheetPhysics extends ClampingScrollPhysics {
  const _SheetPhysics(this.route, {super.parent});
  final _SheetRoute<dynamic> route;

  @override
  _SheetPhysics applyTo(ScrollPhysics? ancestor) => _SheetPhysics(route, parent: buildParent(ancestor));

  // Short content must still take the drag.
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => true;

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (route.pulled || (offset > 0 && position.pixels <= position.minScrollExtent)) {
      route.dragBy(offset);
      return 0;
    }
    return super.applyPhysicsToUserOffset(position, offset);
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    if (route.pulled && route.isCurrent) {
      // Scroll velocity is positive when the finger moves up.
      WidgetsBinding.instance.addPostFrameCallback((_) => route.release(-velocity));
      WidgetsBinding.instance.scheduleFrame();
      return null;
    }
    return super.createBallisticSimulation(position, velocity);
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
