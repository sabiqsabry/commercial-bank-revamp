import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';

/// Card face drawn at a fixed design size, then scaled as one piece.
class CardArt extends StatelessWidget {
  const CardArt(this.card, {super.key, this.number});
  final BankCard card;

  /// Full demo number when revealed.
  final String? number;

  @override
  Widget build(BuildContext context) {
    final base = card.isCredit ? Color.alphaBlend(Colors.black.withValues(alpha: .5), context.c.navy) : context.c.navy;
    final state = card.blocked ? 'Blocked' : (card.frozen ? 'Frozen' : null);
    const on = Colors.white;
    TextStyle s(double size, [FontWeight w = FontWeight.w500, double alpha = 1]) =>
        TextStyle(fontFamily: 'Inter', fontSize: size, fontWeight: w, color: on.withValues(alpha: alpha), fontFeatures: tabular);
    return Semantics(
      label: '${card.label} ${card.kind.name} card, ${card.network}, ending ${card.last4}${state == null ? '' : ', $state'}',
      image: true,
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: 1.586,
        child: FittedBox(
          child: MediaQuery.withNoTextScaling(
            child: Container(
              width: 340,
              height: 214,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: base, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white24)),
              child: Material(
                type: MaterialType.transparency,
                child: CustomPaint(
                  painter: _Face(context.c.accent),
                  child: Stack(
                    children: [
                      const Positioned(left: 16, top: 16, child: BankLogo(width: 132)),
                      Positioned(right: 20, top: 22, child: Text(card.isCredit ? 'Credit' : 'Debit', style: s(14, FontWeight.w600))),
                      Positioned(
                        left: 22,
                        top: 76,
                        child: Container(
                          width: 40,
                          height: 30,
                          decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), color: const Color(0xFFD8C27A)),
                        ),
                      ),
                      Positioned(left: 72, top: 80, child: Icon(LucideIcons.nfc, color: on.withValues(alpha: .8), size: 22)),
                      Positioned(left: 22, top: 124, child: Text(number ?? '•••• •••• •••• ${card.last4}', style: s(21, FontWeight.w600).copyWith(letterSpacing: 1.2))),
                      Positioned(
                        left: 22,
                        bottom: 18,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(card.label, style: s(12, FontWeight.w500, .75)),
                          Text(card.holder, style: s(14, FontWeight.w600)),
                        ]),
                      ),
                      Positioned(
                        left: 170,
                        bottom: 18,
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Expires', style: s(12, FontWeight.w500, .75)),
                          Text(card.expiry, style: s(14, FontWeight.w600)),
                        ]),
                      ),
                      Positioned(right: 20, bottom: 20, child: Text(card.network, style: s(15, FontWeight.w700))),
                      if (state != null)
                        Positioned.fill(
                          child: ColoredBox(
                            color: const Color(0xCC0B1622),
                            child: Center(
                              child: Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(card.blocked ? LucideIcons.ban : LucideIcons.snowflake, color: on, size: 26),
                                const SizedBox(width: S.sm),
                                Text(state, style: s(22, FontWeight.w700)),
                              ]),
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
      ),
    );
  }
}

class _Face extends CustomPainter {
  _Face(this.green);
  final Color green;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawPath(
      Path()
        ..moveTo(s.width * .72, 0)
        ..lineTo(s.width, 0)
        ..lineTo(s.width, s.height)
        ..lineTo(s.width * .56, s.height)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: .05),
    );
    canvas.drawRect(Rect.fromLTWH(0, s.height - 5, s.width, 5), Paint()..color = green);
  }

  @override
  bool shouldRepaint(_Face old) => false;
}
