/// Data motion: count-up, digit roll, rings, bars, charts, staggered entrance.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';
import 'theme.dart';
import 'tokens.dart';

/// A10: sections fade in and rise 20 pt, 40 ms apart. Give every section of a
/// screen the same [play] flag so it runs once per session.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.index, required this.play, required this.child});
  final int index;
  final bool play;
  final Widget child;
  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: Duration(milliseconds: 860 + widget.index * 40));
  bool _started = false;
  // Fixed at the start: the stagger below must match the duration chosen here,
  // even if the motion setting changes while the screen is alive.
  late final bool _calm;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _calm = context.reduceMotion;
    if (!widget.play) {
      _c.value = 1;
    } else {
      if (_calm) _c.duration = const Duration(milliseconds: 150);
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _calm || !widget.play;
    final start = reduce ? 0.0 : widget.index * 40 / _c.duration!.inMilliseconds;
    final fade = CurvedAnimation(parent: _c, curve: Interval(start, 1, curve: Curvez.enter));
    final rise = CurvedAnimation(parent: _c, curve: Interval(start, math.min(1, start + .76), curve: Curvez.rise));
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => Opacity(
        opacity: fade.value,
        child: Transform.translate(offset: Offset(0, reduce ? 0 : 20 * (1 - rise.value)), child: child),
      ),
    );
  }
}

/// A11: for summaries only, never balances, fees or amounts being sent.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.format, this.style});
  final int value;
  final String Function(int) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Semantics(
        label: format(value),
        excludeSemantics: true,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.toDouble()),
          duration: context.motion(Dur.countUp),
          curve: Curvez.countUp,
          builder: (_, v, _) => Text(
            format(value >= 0 ? math.min(v.round(), value) : math.max(v.round(), value)),
            style: style?.num,
          ),
        ),
      );
}

/// A3 / A13 / A15: only changed characters roll. Keys count from the right so
/// unchanged digits stay still.
class RollingText extends StatelessWidget {
  const RollingText(this.value, {super.key, this.style});
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final s = (style ?? context.text.titleMedium!).num;
    if (context.reduceMotion) return Text(value, style: s);
    return Semantics(
      label: value,
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < value.length; i++)
              ClipRect(
                key: ValueKey(value.length - i),
                child: AnimatedSwitcher(
                  duration: Dur.roll,
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, a) {
                    final incoming = child.key == ValueKey(value[i]);
                    return SlideTransition(
                      position: Tween(begin: Offset(0, incoming ? 1 : -1), end: Offset.zero).animate(a),
                      child: child,
                    );
                  },
                  child: Text(value[i], key: ValueKey(value[i]), style: s),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// B-A2: progress fill with a leading cap.
class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.value, required this.label, this.color, this.track});
  final double value;
  final String label;
  final Color? color, track;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        value: '${(value * 100).round()} percent',
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
          duration: context.motion(const Duration(milliseconds: 800)),
          curve: Curvez.linearBar,
          builder: (_, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(R.pill),
            child: Container(
              height: 8,
              color: track ?? context.c.surfaceAlt,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(widthFactor: v, child: Container(color: color ?? context.c.primary)),
            ),
          ),
        ),
      );
}

/// B-A1: ring gauge with a text centre.
class RingGauge extends StatelessWidget {
  const RingGauge({super.key, required this.value, required this.label, required this.center, this.size = 132, this.color});
  final double value, size;
  final String label;
  final Widget center;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        value: '${(value * 100).round()} percent',
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
            duration: context.motion(Dur.ring),
            curve: Curvez.ring,
            builder: (_, v, _) => SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _RingPainter(v, context.c.surfaceAlt, color ?? context.c.primary),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: center)),
                ),
              ),
            ),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.track, this.color);
  final double value;
  final Color track, color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(6);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, p);
    if (value > 0) canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, p..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// A14: left-to-right clip reveal.
class Wipe extends StatelessWidget {
  const Wipe({super.key, required this.child, this.duration = Dur.wipe});
  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: context.motion(duration),
        curve: Curvez.wipe,
        child: child,
        builder: (_, t, child) => ClipRect(clipper: _WipeClipper(t), child: child),
      );
}

class _WipeClipper extends CustomClipper<Rect> {
  _WipeClipper(this.t);
  final double t;
  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * t, size.height);
  @override
  bool shouldReclip(_WipeClipper old) => old.t != t;
}

/// B-A4: a sparkline that draws once.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, required this.label, this.color, this.height = 56});
  final List<int> values;
  final String label;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        image: true,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: context.motion(Dur.spark),
            builder: (_, t, _) => CustomPaint(
              size: Size(double.infinity, height),
              painter: _SparkPainter(values, t, color ?? context.c.primary),
            ),
          ),
        ),
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values, this.t, this.color);
  final List<int> values;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final lo = values.reduce(math.min), hi = values.reduce(math.max);
    final range = hi == lo ? 1 : hi - lo;
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = 3 + (size.width - 6) * i / (values.length - 1);
      final y = size.height - 4 - (size.height - 8) * (values[i] - lo) / range;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * t),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    final end = metric.getTangentForOffset(metric.length * t)!.position;
    canvas.drawCircle(end, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t || old.color != color || old.values != values;
}
