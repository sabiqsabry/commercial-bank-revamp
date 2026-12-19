import 'package:flutter/material.dart';

import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';

/// Launch. First run plays the capsule reveal (A5); returning users get a short
/// logo beat so their path to the balance is never delayed.
class Splash extends StatefulWidget {
  const Splash({super.key, required this.firstRun, required this.onDone});
  final bool firstRun;
  final VoidCallback onDone;
  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final full = widget.firstRun && !context.reduceMotion;
    _c.duration = Duration(milliseconds: full ? 2000 : 450);
    _c.forward().then((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final full = widget.firstRun && !context.reduceMotion;
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final ms = _c.value * _c.duration!.inMilliseconds;
            double seg(double a, double b, Curve curve) => curve.transform(((ms - a) / (b - a)).clamp(0.0, 1.0));
            final pop = context.reduceMotion ? 1.0 : seg(0, full ? 400 : 300, Curves.easeOutCubic);
            final w = box.maxWidth, h = box.maxHeight;

            // Capsule: rise, then exit the top while the column widens.
            final rise1 = seg(770, 1170, const Cubic(.65, .94, 1, .97));
            final rise2 = seg(1180, 1495, const Cubic(.52, .43, .63, .60));
            final widen = seg(1280, 1685, const Cubic(.88, .58, .72, .24));
            final top = h - (h * .42) * rise1 - (h * .58) * rise2;
            final width = 112 + (w - 112) * widen;
            final radius = width / 2 * (1 - widen);

            return Stack(
              children: [
                Center(
                  child: Opacity(
                    opacity: pop,
                    child: Transform.scale(scale: .25 + .75 * pop, child: const BankLogo(width: 260)),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24 + MediaQuery.paddingOf(context).bottom,
                  child: const Padding(padding: EdgeInsets.symmetric(horizontal: S.xl), child: ConceptLabel()),
                ),
                if (full && ms > 770)
                  Positioned(
                    top: top,
                    left: (w - width) / 2,
                    width: width,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: context.c.navy,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          margin: const EdgeInsets.only(top: 8),
                          width: 96,
                          height: 96,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.c.accent.withValues(alpha: 1 - widen),
                          ),
                        ),
                      ),
                    ),
                  ),
                // Cross-fade to the next page.
                if (full)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Opacity(opacity: seg(1800, 2000, Curves.linear), child: ColoredBox(color: context.c.bg)),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
