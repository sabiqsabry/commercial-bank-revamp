import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import 'amount_field.dart';
import 'pickers.dart';
import 'review.dart';

/// Simulated LankaQR scanner. No camera is used.
class QrPage extends StatefulWidget {
  const QrPage({super.key});
  @override
  State<QrPage> createState() => _QrPageState();
}

class _QrPageState extends State<QrPage> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  Timer? _timer;
  bool _found = false, _init = false;
  String? _from;
  int? _amount;
  static const _merchant = 'Sample Corner Café';
  static const _merchantRef = 'LankaQR · Demo merchant 0042';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    _from = context.repo.accounts.firstWhere((a) => a.currency == 'LKR').id;
    if (!context.reduceMotion) {
      _c.repeat();
      _timer = Timer(const Duration(milliseconds: 3200), _scan);
    }
  }

  void _scan() {
    if (!mounted || _found) return;
    _c.stop();
    setState(() => _found = true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    PaymentRequest request() => PaymentRequest(
          requestId: newRequestId(),
          kind: PaymentKind.qr,
          fromAccountId: _from!,
          toName: _merchant,
          toDetail: _merchantRef,
          amount: _amount ?? 0,
        );
    final error = _amount == null ? null : repo.validate(request());
    return PageFrame(
      title: 'Scan to pay',
      footer: _found
          ? AppButton('Continue', key: const ValueKey('continue'), onPressed: _amount != null && error == null ? () => push(context, ReviewPage(request: request())) : null)
          : AppButton('Simulate a scan', onPressed: _scan),
      children: [
        const Notice('Proposed integration. LankaQR is not part of ComBank Digital today. This scanner is simulated.', icon: LucideIcons.flaskConical),
        const SizedBox(height: S.lg),
        if (!_found)
          Center(
            child: Semantics(
              label: 'Looking for a QR code. Camera is simulated.',
              image: true,
              liveRegion: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(R.xl),
                    child: ColoredBox(
                      color: const Color(0xFF07111C),
                      child: CustomPaint(painter: _Scanner(_c, context.c.accent)),
                    ),
                  ),
                ),
              ),
            ),
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: AppCard(
              padding: EdgeInsets.zero,
              child: AppRow(title: _merchant, subtitle: _merchantRef, leading: const IconBadge(LucideIcons.store)),
            ),
          ),
          AccountPicker(label: 'From', value: _from, onChanged: (v) => setState(() => _from = v)),
          AmountField(amount: _amount, onChanged: (v) => setState(() => _amount = v), error: error),
          const SizedBox(height: S.sm),
          Text('Check the name matches the shop before you pay.', style: context.text.bodySmall),
        ],
      ],
    );
  }
}

/// Corner brackets, a QR stand-in, and ripples while searching.
class _Scanner extends CustomPainter {
  _Scanner(this.a, this.color) : super(repaint: a);
  final Animation<double> a;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.width * .62;
    final box = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side);
    if (a.isAnimating) {
      for (var i = 0; i < 3; i++) {
        final p = (a.value + i / 3) % 1;
        canvas.drawCircle(box.center, side * (.3 + p * .55),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = color.withValues(alpha: .35 * (1 - p)));
      }
    }
    // Deterministic stand-in modules, not a real code.
    final cell = side * .6 / 15;
    final origin = box.center - Offset(cell * 7.5, cell * 7.5);
    final dot = Paint()..color = Colors.white.withValues(alpha: .75);
    bool finder(int x, int y) => (x < 5 && y < 5) || (x > 9 && y < 5) || (x < 5 && y > 9);
    for (var x = 0; x < 15; x++) {
      for (var y = 0; y < 15; y++) {
        if (!finder(x, y) && (x * 7 + y * 13 + x * y) % 5 < 2) {
          canvas.drawRect((origin + Offset(x * cell, y * cell)) & Size(cell * .85, cell * .85), dot);
        }
      }
    }
    for (final (x, y) in const [(0, 0), (10, 0), (0, 10)]) {
      final r = (origin + Offset(x * cell, y * cell)) & Size(cell * 5, cell * 5);
      canvas.drawRect(r.deflate(cell / 2), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = cell
        ..color = dot.color);
      canvas.drawRect(r.deflate(cell * 1.7), dot);
    }
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..color = color;
    const l = 34.0;
    for (final (corner, dx, dy) in [(box.topLeft, 1.0, 1.0), (box.topRight, -1.0, 1.0), (box.bottomLeft, 1.0, -1.0), (box.bottomRight, -1.0, -1.0)]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx, corner.dy + l * dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx + l * dx, corner.dy),
        p,
      );
    }
    if (a.isAnimating) {
      final sweep = box.top + box.height * (1 - (2 * a.value - 1).abs());
      canvas.drawLine(Offset(box.left + 8, sweep), Offset(box.right - 8, sweep), p..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_Scanner old) => false;
}
