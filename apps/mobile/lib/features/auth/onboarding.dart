import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';

/// Three short pages. Auto-advances every 6 s (A6), can be paused or skipped,
/// and stops as soon as the user touches it.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  final _page = PageController();
  Timer? _timer;
  int _index = 0;
  bool _playing = true;
  bool _inited = false;

  static const _pages = [
    ('Your money at a glance', 'Balances, bills and recent activity on one screen. Hide them with one tap.'),
    ('Know the fee before you send', 'See the route, the charge and the arrival time before you confirm.'),
    ('You stay in control', 'Freeze a card, set daily limits and remove old devices yourself.'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    _playing = !context.reduceMotion;
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    if (!_playing || _index >= _pages.length - 1) return;
    _timer = Timer(const Duration(seconds: 6), () => _go(_index + 1));
  }

  void _go(int i) {
    if (!mounted) return;
    if (context.reduceMotion) {
      _page.jumpToPage(i);
    } else {
      _page.animateToPage(i, duration: Dur.page, curve: Curvez.page);
    }
  }

  void _pause() {
    if (!_playing) return;
    setState(() => _playing = false);
    _timer?.cancel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(S.lg, S.sm, S.sm, 0),
              child: Row(
                children: [
                  const BankLogo(width: 132),
                  const Spacer(),
                  if (!context.reduceMotion && !last)
                    CircleIconButton(
                      icon: _playing ? LucideIcons.pause : LucideIcons.play,
                      label: _playing ? 'Pause slides' : 'Play slides',
                      background: Colors.transparent,
                      onPressed: () {
                        setState(() => _playing = !_playing);
                        _schedule();
                      },
                    ),
                  TextButton(
                    onPressed: widget.onDone,
                    style: TextButton.styleFrom(minimumSize: const Size(56, 48)),
                    child: Text('Skip', style: context.text.labelLarge!.tint(context.c.primary)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Listener(
                onPointerDown: (_) => _pause(),
                child: PageView.builder(
                  controller: _page,
                  itemCount: _pages.length,
                  onPageChanged: (i) {
                    setState(() => _index = i);
                    _schedule();
                  },
                  itemBuilder: (context, i) => LayoutBuilder(
                    builder: (context, box) {
                      final art = math.max(150.0, math.min(340.0, box.maxHeight * .58));
                      return SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: S.xl),
                        child: Centered(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: box.maxHeight),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  height: art,
                                  width: double.infinity,
                                  child: ExcludeSemantics(
                                    child: MediaQuery.withNoTextScaling(
                                      child: FittedBox(child: SizedBox(width: 340, height: 320, child: _Art(i))),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: S.xl),
                                Semantics(header: true, child: Text(_pages[i].$1, style: context.text.headlineMedium, textAlign: TextAlign.center)),
                                const SizedBox(height: S.sm),
                                Text(_pages[i].$2, style: context.text.bodyLarge!.tint(context.c.muted), textAlign: TextAlign.center),
                                const SizedBox(height: S.lg),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(S.xl, S.sm, S.xl, S.lg),
              child: Centered(
                child: Column(
                  children: [
                    // Stepped progress: one third per page.
                    Semantics(
                      label: 'Page ${_index + 1} of ${_pages.length}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(R.pill),
                        child: Container(
                          height: 4,
                          color: context.c.line,
                          alignment: Alignment.centerLeft,
                          child: AnimatedFractionallySizedBox(
                            duration: context.motion(Dur.page),
                            curve: Curvez.page,
                            widthFactor: (_index + 1) / _pages.length,
                            heightFactor: 1,
                            child: ColoredBox(color: context.c.primary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: S.lg),
                    AnimatedSwitcher(
                      duration: context.motion(Dur.page),
                      child: AppButton(
                        last ? 'Sign in' : 'Next',
                        key: ValueKey(last),
                        onPressed: last
                            ? widget.onDone
                            : () {
                                _pause();
                                _go(_index + 1);
                              },
                      ),
                    ),
                    const SizedBox(height: S.sm),
                    const ConceptLabel(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Art extends StatefulWidget {
  const _Art(this.page);
  final int page;
  @override
  State<_Art> createState() => _ArtState();
}

class _ArtState extends State<_Art> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 4));
  Timer? _typer;
  int _chars = 0, _word = 0;
  bool _deleting = false, _inited = false;
  static const _words = ['transfers', 'bills', 'receipts'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    if (context.reduceMotion) {
      _intro.value = 1;
      _chars = _words[0].length;
    } else {
      _intro.forward();
      _loop.repeat();
      if (widget.page == 1) _type();
    }
  }

  // C6, left-aligned: type 60 ms, delete 30 ms.
  void _type() {
    final word = _words[_word];
    var wait = _deleting ? 30 : 60;
    if (!_deleting && _chars == word.length) wait = 1200;
    _typer = Timer(Duration(milliseconds: wait), () {
      if (!mounted) return;
      setState(() {
        if (!_deleting && _chars == word.length) {
          _deleting = true;
        } else if (_deleting && _chars == 0) {
          _deleting = false;
          _word = (_word + 1) % _words.length;
        } else {
          _chars += _deleting ? -1 : 1;
        }
      });
      _type();
    });
  }

  @override
  void dispose() {
    _typer?.cancel();
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  /// C7: blur-in preview card, staggered 265 ms.
  Widget _float(int order, double x, double y, double angle, Widget child) => AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        child: child,
        builder: (context, child) {
          final start = order * 265 / 1600;
          final t = Curves.easeOut.transform(((_intro.value - start) / .45).clamp(0.0, 1.0));
          final drift = math.sin((_loop.value + order / 3) * math.pi * 2) * 4;
          final blur = 9 * (1 - t);
          Widget w = Transform.rotate(angle: angle, child: Transform.scale(scale: .8 + .2 * t, child: child));
          if (blur > .2) w = ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: blur, sigmaY: blur), child: w);
          return Positioned(left: x, top: y + drift, child: Opacity(opacity: t, child: w));
        },
      );

  Widget _tile(IconData icon, String title, String value, {double width = 210, bool navy = false}) => Container(
        width: width,
        padding: const EdgeInsets.all(S.lg),
        decoration: BoxDecoration(
          color: navy ? context.c.navy : context.c.surface,
          borderRadius: BorderRadius.circular(R.lg),
          border: Border.all(color: context.c.line),
          boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 18, offset: Offset(0, 8))],
        ),
        child: Row(
          children: [
            IconBadge(icon, size: 38),
            const SizedBox(width: S.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.labelSmall!.tint(navy ? context.c.onNavy : context.c.muted)),
                  Text(value, style: context.text.labelLarge!.num.tint(navy ? context.c.onNavy : context.c.ink)),
                ],
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final rings = Positioned.fill(
      child: RepaintBoundary(child: CustomPaint(painter: _Ripple(_loop, context.c.primary))),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        rings,
        ...switch (widget.page) {
          0 => [
              _float(1, 20, 36, -.05, _tile(LucideIcons.wallet, 'Everyday Savings', 'LKR 487,652.50', width: 250, navy: true)),
              _float(2, 92, 128, .04, _tile(LucideIcons.zap, 'Home power', 'Due in 3 days', width: 228)),
              _float(0, 34, 220, -.02, _tile(LucideIcons.arrowDownLeft, 'Salary', '+LKR 385,000.00', width: 240)),
            ],
          1 => [
              _float(
                0,
                40,
                40,
                0,
                Container(
                  width: 260,
                  padding: const EdgeInsets.all(S.lg),
                  decoration: BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(R.pill), border: Border.all(color: context.c.line)),
                  child: Row(children: [
                    Icon(LucideIcons.search, size: 18, color: context.c.muted),
                    const SizedBox(width: S.sm),
                    Text('Search ${_words[_word].substring(0, math.min(_chars, _words[_word].length))}', style: context.text.bodyLarge),
                    Container(width: 2, height: 18, color: context.c.primary),
                  ]),
                ),
              ),
              _float(1, 26, 128, -.03, _tile(LucideIcons.zap, 'CEFTS · seconds', 'Fee LKR 25.00', width: 230)),
              _float(2, 84, 216, .03, _tile(LucideIcons.clock, 'SLIPS · next working day', 'Fee LKR 25.00', width: 244)),
            ],
          _ => [
              const Positioned(left: 110, top: 50, child: DrawnIcon.shield(size: 120)),
              _float(1, 40, 214, -.03, _tile(LucideIcons.snowflake, 'World Credit', 'Freeze any time', width: 252)),
            ],
        },
      ],
    );
  }
}

/// C1: soft rings travelling outward.
class _Ripple extends CustomPainter {
  _Ripple(this.a, this.color) : super(repaint: a);
  final Animation<double> a;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    for (var i = 0; i < 4; i++) {
      final p = (i + (a.value * 4) % 1) / 4;
      canvas.drawCircle(
        centre,
        50 + p * 150,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = color.withValues(alpha: .18 * (1 - p)),
      );
    }
  }

  @override
  bool shouldRepaint(_Ripple old) => false;
}
