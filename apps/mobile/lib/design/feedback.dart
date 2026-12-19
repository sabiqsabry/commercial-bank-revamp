/// Payment feedback motion: keypad, line-drawn icons, success morph, confetti,
/// status popover, press flash and receipt build.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'motion.dart';
import 'theme.dart';
import 'tokens.dart';

/// A3: tile scales and flashes on press; 100 ms in, 550 ms out.
class PressFlash extends StatefulWidget {
  const PressFlash({super.key, required this.child, required this.onTap, required this.label, this.radius = R.lg});
  final Widget child;
  final VoidCallback onTap;
  final String label;
  final double radius;
  @override
  State<PressFlash> createState() => _PressFlashState();
}

class _PressFlashState extends State<PressFlash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 100), reverseDuration: const Duration(milliseconds: 550));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _release() => _c.forward().then((_) {
        if (mounted) _c.reverse();
      });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (_) => _c.forward(),
          onTapCancel: () => _c.reverse(),
          onTapUp: (_) => _release(),
          onTap: widget.onTap,
          child: AnimatedBuilder(
            animation: _c,
            child: widget.child,
            builder: (context, child) {
              final t = Curves.easeOut.transform(_c.value);
              return Transform.scale(
                scale: context.reduceMotion ? 1 : 1 + .10 * t,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.c.primary.withValues(alpha: .18 * t),
                    borderRadius: BorderRadius.circular(widget.radius),
                  ),
                  child: child,
                ),
              );
            },
          ),
        ),
      );
}

/// B-B9: numeric keypad. A circle grows behind each pressed key (120 ms in,
/// 250 ms out). PIN-like entry passes [flash] false.
class Keypad extends StatelessWidget {
  const Keypad({super.key, required this.onKey, required this.onDelete, this.decimal = true, this.flash = true});
  final ValueChanged<String> onKey;
  final VoidCallback onDelete;
  final bool decimal, flash;

  @override
  Widget build(BuildContext context) {
    final keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', decimal ? '.' : '', '0', 'del'];
    final height = MediaQuery.sizeOf(context).height < 700 ? 48.0 : 56.0;
    return Column(
      children: [
        for (var row = 0; row < 4; row++)
          Row(
            children: [
              for (final k in keys.sublist(row * 3, row * 3 + 3))
                Expanded(
                  child: k.isEmpty
                      ? SizedBox(height: height)
                      : _Key(
                          k,
                          height: height,
                          flash: flash,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            k == 'del' ? onDelete() : onKey(k);
                          },
                        ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Key extends StatefulWidget {
  const _Key(this.k, {required this.height, required this.flash, required this.onTap});
  final String k;
  final double height;
  final bool flash;
  final VoidCallback onTap;
  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 370));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: widget.k == 'del' ? 'Delete' : (widget.k == '.' ? 'Decimal point' : widget.k),
        excludeSemantics: true,
        onTap: widget.onTap,
        child: Listener(
          // The flash starts on touch-down; the digit still commits on tap.
          onPointerDown: (_) {
            if (widget.flash && !context.reduceMotion) _c.forward(from: 0);
          },
          child: GestureDetector(
          key: ValueKey('key-${widget.k}'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox(
            height: widget.height,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) {
                    final v = _c.value;
                    final grow = (v / .32).clamp(0.0, 1.0);
                    final opacity = v == 0 || v == 1 ? 0.0 : (v < .32 ? 1.0 : 1 - (v - .32) / .68);
                    return Opacity(
                      opacity: opacity,
                      child: Container(
                        width: widget.height * (.5 + .5 * grow),
                        height: widget.height * (.5 + .5 * grow),
                        decoration: BoxDecoration(color: context.c.primary.withValues(alpha: .18), shape: BoxShape.circle),
                      ),
                    );
                  },
                ),
                widget.k == 'del'
                    ? Icon(LucideIcons.delete, size: 24, color: context.c.ink)
                    : Text(widget.k, textScaler: TextScaler.noScaling, style: context.text.titleLarge!.copyWith(fontSize: 26, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ),
        ),
      );
}

/// B-B8: a card with an icon outline that draws itself (500 ms).
class DrawnIcon extends StatelessWidget {
  const DrawnIcon.fingerprint({super.key, this.size = 88, this.color}) : _shape = 0;
  const DrawnIcon.shield({super.key, this.size = 88, this.color}) : _shape = 1;
  final double size;
  final Color? color;
  final int _shape;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: context.motion(const Duration(milliseconds: 500)),
        builder: (_, t, _) => CustomPaint(size: Size.square(size), painter: _IconPainter(_shape, t, color ?? context.c.primary)),
      );
}

class _IconPainter extends CustomPainter {
  _IconPainter(this.shape, this.t, this.color);
  final int shape;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final paths = <Path>[];
    if (shape == 0) {
      final c = Offset(w / 2, w * .54);
      for (var i = 0; i < 4; i++) {
        final r = w * (.12 + i * .11);
        paths.add(Path()..addArc(Rect.fromCircle(center: c, radius: r), math.pi * (.95 - i * .03), math.pi * (1.1 + (i.isEven ? .35 : .15))));
      }
    } else {
      paths.add(Path()
        ..moveTo(w * .5, w * .08)
        ..lineTo(w * .85, w * .22)
        ..lineTo(w * .85, w * .5)
        ..cubicTo(w * .85, w * .72, w * .68, w * .86, w * .5, w * .93)
        ..cubicTo(w * .32, w * .86, w * .15, w * .72, w * .15, w * .5)
        ..lineTo(w * .15, w * .22)
        ..close());
      paths.add(Path()
        ..moveTo(w * .35, w * .5)
        ..lineTo(w * .46, w * .61)
        ..lineTo(w * .66, w * .40));
    }
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final path in paths) {
      for (final m in path.computeMetrics()) {
        canvas.drawPath(m.extractPath(0, m.length * t), p);
      }
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.t != t || old.color != color;
}

/// B-B10: double ring rotates into a rounded square, then the tick draws.
/// 600 ms. Shown only after the repository confirms.
class SuccessMark extends StatelessWidget {
  const SuccessMark({super.key, this.size = 96, this.scheduled = false});
  final double size;
  final bool scheduled;

  @override
  Widget build(BuildContext context) => Semantics(
        label: scheduled ? 'Scheduled' : 'Successful',
        image: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: context.reduceMotion ? 1 : 0, end: 1),
          duration: Dur.successMorph,
          builder: (_, t, _) => CustomPaint(size: Size.square(size), painter: _SuccessPainter(t, context.isDark ? context.c.success : context.c.success, context.c.surface)),
        ),
      );
}

class _SuccessPainter extends CustomPainter {
  _SuccessPainter(this.t, this.color, this.tickColor);
  final double t;
  final Color color, tickColor;

  @override
  void paint(Canvas canvas, Size s) {
    final centre = s.center(Offset.zero);
    final morph = Curves.easeOutCubic.transform((t / .55).clamp(0.0, 1.0));
    final rect = Rect.fromCircle(center: Offset.zero, radius: s.width * .44);
    final radius = Radius.circular(rect.width / 2 - morph * (rect.width / 2 - rect.width * .3));
    canvas.save();
    canvas.translate(centre.dx, centre.dy);
    canvas.rotate((morph - 1) * math.pi / 2);
    final rr = RRect.fromRectAndRadius(rect, radius);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = color;
    canvas.drawRRect(rr, stroke);
    canvas.drawRRect(rr.deflate(8 * (1 - morph)), Paint()..color = color.withValues(alpha: ((t - .4) / .3).clamp(0.0, 1.0)));
    if (t < .55) canvas.drawRRect(rr.deflate(8), stroke);
    canvas.restore();

    final tick = ((t - .55) / .45).clamp(0.0, 1.0);
    if (tick > 0) {
      final w = s.width;
      final path = Path()
        ..moveTo(w * .31, w * .51)
        ..lineTo(w * .44, w * .63)
        ..lineTo(w * .69, w * .38);
      final m = path.computeMetrics().first;
      canvas.drawPath(
        m.extractPath(0, m.length * tick),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * .07
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = tickColor,
      );
    }
  }

  @override
  bool shouldRepaint(_SuccessPainter old) => old.t != t || old.color != color;
}

/// B-B11: a small, short fall of flat shapes. Nothing with reduced motion.
class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && !context.reduceMotion) {
      _started = true;
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size.infinite,
              painter: _ConfettiPainter(_c, [context.c.accent, context.c.primary, context.c.warning, context.c.navy]),
            ),
          ),
        ),
      );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.a, this.colors) : super(repaint: a);
  final Animation<double> a;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (a.value == 0 || a.value == 1) return;
    final r = math.Random(4);
    for (var i = 0; i < 46; i++) {
      final x = r.nextDouble() * size.width;
      final delay = r.nextDouble() * .3;
      final speed = .55 + r.nextDouble() * .5;
      final t = (a.value - delay) / (1 - delay);
      if (t <= 0) continue;
      final y = -16 + t * size.height * speed;
      final fade = (1 - ((t - .65) / .35)).clamp(0.0, 1.0);
      canvas.save();
      canvas.translate(x + math.sin(t * 6 + i) * 14, y);
      canvas.rotate(t * (4 + r.nextDouble() * 6));
      canvas.drawRRect(
        RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -5, 6, 10), const Radius.circular(1.5)),
        Paint()..color = colors[i % colors.length].withValues(alpha: fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => false;
}

/// A9: anchored option popover. 200 ms in, 130 ms out.
class StatusPopover<T> extends StatefulWidget {
  const StatusPopover({super.key, required this.options, required this.selected, required this.onSelected, required this.label, required this.icon, required this.semanticLabel});
  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) label;
  final IconData Function(T) icon;
  final String semanticLabel;
  @override
  State<StatusPopover<T>> createState() => _StatusPopoverState<T>();
}

class _StatusPopoverState<T> extends State<StatusPopover<T>> with SingleTickerProviderStateMixin {
  final _portal = OverlayPortalController();
  final _link = LayerLink();
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    // Eager: the popover may never open, and a controller cannot be created
    // for the first time during dispose.
    _c = AnimationController(vsync: this, duration: Dur.fadeIn, reverseDuration: Dur.fadeOut);
  }

  bool _isOpen = false;

  @override
  void dispose() {
    openOverlays.remove(_close);
    _c.dispose();
    super.dispose();
  }

  void _open() {
    openOverlays.add(_close);
    setState(() => _isOpen = true);
    _portal.show();
    _c.forward();
  }

  Future<void> _close() async {
    openOverlays.remove(_close);
    setState(() => _isOpen = false);
    await _c.reverse().orCancel.catchError((_) {});
    if (mounted && !_isOpen) _portal.hide();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: !_isOpen,
        child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: (context) => Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  label: 'Close menu',
                  button: true,
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: _close),
                ),
              ),
              CompositedTransformFollower(
                link: _link,
                targetAnchor: Alignment.bottomCenter,
                followerAnchor: Alignment.topCenter,
                offset: const Offset(0, 6),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: FadeTransition(
                    opacity: _c,
                    child: Material(
                      elevation: 8,
                      shadowColor: Colors.black38,
                      color: context.c.surface,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(R.md), side: BorderSide(color: context.c.line)),
                      child: IntrinsicWidth(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final o in widget.options)
                              InkWell(
                                onTap: () {
                                  _close();
                                  if (o != widget.selected) widget.onSelected(o);
                                },
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(minHeight: 48, minWidth: 180),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
                                    child: Row(
                                      children: [
                                        Icon(widget.icon(o), size: 18, color: context.c.ink),
                                        const SizedBox(width: S.md),
                                        Expanded(child: Text(widget.label(o), style: context.text.labelLarge)),
                                        if (o == widget.selected) Icon(LucideIcons.check, size: 18, color: context.c.primary),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          child: Semantics(
            button: true,
            label: '${widget.semanticLabel}: ${widget.label(widget.selected)}',
            excludeSemantics: true,
            onTap: _open,
            child: Material(
              color: context.c.surface,
              shape: StadiumBorder(side: BorderSide(color: context.c.line)),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: _open,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: S.lg),
                    child: AnimatedSwitcher(
                      duration: context.motion(Dur.fadeOut),
                      child: Row(
                        key: ValueKey(widget.selected),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(widget.icon(widget.selected), size: 18, color: context.c.ink),
                          const SizedBox(width: S.sm),
                          Text(widget.label(widget.selected), style: context.text.labelLarge),
                          const SizedBox(width: S.sm),
                          Icon(LucideIcons.chevronDown, size: 16, color: context.c.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      );
}
