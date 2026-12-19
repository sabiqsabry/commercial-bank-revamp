/// The floating pill bar. Its surface morphs into the quick-action menu
/// (A1–A3) and a sprung lens marks the selected tab (A4).
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../accounts/statement_page.dart';
import '../insights/insights_page.dart';
import '../pay/bills.dart';
import '../pay/card_payment.dart';
import '../pay/qr_page.dart';
import '../pay/transfer_form.dart';

const _tabs = [
  (LucideIcons.house, 'Home'),
  (LucideIcons.arrowLeftRight, 'Pay'),
  (LucideIcons.creditCard, 'Cards'),
  (LucideIcons.menu, 'More'),
];

const double _dockHeight = 68, _fab = 60;

class NavDock extends StatefulWidget {
  const NavDock({super.key, required this.tab, required this.onTab});
  final int tab;
  final ValueChanged<int> onTab;
  @override
  State<NavDock> createState() => _NavDockState();
}

class _NavDockState extends State<NavDock> with TickerProviderStateMixin {
  static const _pinch = Duration(milliseconds: 80);
  late final _w = AnimationController.unbounded(vsync: this);
  late final _h = AnimationController.unbounded(vsync: this, value: _dockHeight);
  late final _content = AnimationController(vsync: this, duration: const Duration(milliseconds: 215), reverseDuration: const Duration(milliseconds: 60));
  late final _lens = AnimationController.unbounded(vsync: this, value: widget.tab.toDouble());
  late final _press = AnimationController.unbounded(vsync: this, value: 1);
  bool _open = false;
  double _lensFrom = 0;
  double _dockW = 0;
  Size _menu = Size.zero;

  @override
  void didUpdateWidget(NavDock old) {
    super.didUpdateWidget(old);
    if (old.tab != widget.tab) {
      _lensFrom = _lens.value;
      if (context.reduceMotion) {
        _lens.value = widget.tab.toDouble();
      } else {
        _spring(_lens, widget.tab.toDouble(), Springs.tabLens);
      }
    }
  }

  void _close() => _setOpen(false);

  @override
  void dispose() {
    openOverlays.remove(_close);
    for (final c in [_w, _h, _content, _lens, _press]) {
      c.dispose();
    }
    super.dispose();
  }

  void _spring(AnimationController c, double to, SpringDescription s) =>
      c.animateWith(SpringSimulation(s, c.value, to, c.velocity, snapToEnd: true));

  Future<void> _toggle() => _setOpen(!_open);

  Future<void> _setOpen(bool open) async {
    if (open == _open) return;
    setState(() => _open = open);
    open ? openOverlays.add(_close) : openOverlays.remove(_close);
    if (context.reduceMotion) {
      _w.value = open ? _menu.width : _dockW;
      _h.value = open ? _menu.height : _dockHeight;
      open ? _content.animateTo(1, duration: const Duration(milliseconds: 150)) : _content.animateBack(0, duration: const Duration(milliseconds: 150));
      return;
    }
    final squash = math.min(160.0, _dockW);
    if (open) {
      // Width pinches to a rounded square, then both springs release.
      _content.forward();
      // Moves at once: no hesitation after the tap.
      _h.animateTo(150, duration: _pinch, curve: Curvez.push);
      await _w.animateTo(squash, duration: _pinch, curve: Curvez.push).orCancel.catchError((_) {});
      if (!mounted || !_open) return;
      _spring(_h, _menu.height, Springs.morphHeight);
      _spring(_w, _menu.width, Springs.morphWidth);
    } else {
      _content.reverse();
      _spring(_h, _dockHeight, Springs.closeHeight);
      await _w.animateTo(squash, duration: const Duration(milliseconds: 110), curve: Curves.easeOut).orCancel.catchError((_) {});
      if (!mounted || _open) return;
      _spring(_w, _dockW, Springs.closeWidth);
    }
  }

  void _run(Widget Function() page) {
    _setOpen(false);
    push(context, page());
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: LayoutBuilder(
        builder: (context, box) {
          final dockW = math.min(box.maxWidth - 24, 440.0);
          final columns = box.maxWidth < 340 || context.textScale > 1.15 ? 3 : 4;
          final actions = <(IconData, String, VoidCallback)>[
            (LucideIcons.send, 'Send money', () => _run(() => const TransferForm.send())),
            (LucideIcons.arrowLeftRight, 'Own transfer', () => _run(() => const TransferForm.own())),
            (LucideIcons.receiptText, 'Pay bill', () => _run(() => const BillsPage())),
            (LucideIcons.qrCode, 'Scan QR', () => _run(() => const QrPage())),
            (LucideIcons.creditCard, 'Pay card', () => _run(() => const CardPaymentPage())),
            (LucideIcons.snowflake, 'Freeze card', () {
              _setOpen(false);
              widget.onTab(2);
            }),
            (LucideIcons.fileText, 'Statement', () => _run(() => const StatementPage())),
            (LucideIcons.chartColumn, 'Insights', () => _run(() => const InsightsPage())),
          ];
          final rows = (actions.length / columns).ceil();
          final tileH = 84.0 + (context.textScale - 1) * 40;
          final menuW = math.min(box.maxWidth - 32, 380.0);
          final menuH = rows * tileH + 24;
          final menu = Size(menuW, menuH);
          if (_dockW != dockW || _menu != menu) {
            final first = _dockW == 0;
            _dockW = dockW;
            _menu = menu;
            void settle() {
              _w.value = _open ? menu.width : dockW;
              _h.value = _open ? menu.height : _dockHeight;
            }

            // Setting a controller during build is only safe before the first
            // frame has subscribed to it.
            if (first) {
              settle();
            } else {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) settle();
              });
            }
          }
          final dockBottom = media.padding.bottom > 0 ? media.padding.bottom - 8 : 12.0;
          final menuBottom = dockBottom + _dockHeight + 12;

          // Back is handled by the shell, through openOverlays.
          return PopScope(
            canPop: !_open,
            child: AnimatedBuilder(
              animation: Listenable.merge([_w, _h, _content]),
              builder: (context, _) {
                final p = ((_h.value - _dockHeight) / (menuH - _dockHeight)).clamp(0.0, 1.0);
                final bottom = lerpDouble(dockBottom, menuBottom, p)!;
                // Content resolves between 115 and 215 ms.
                final shown = _open ? const Interval(.53, 1).transform(_content.value) : _content.value;
                final reduce = context.reduceMotion;
                final blur = reduce ? 0.0 : 10 * (1 - shown);
                // A2: the icons blur and fade out over the first 80 ms, and
                // return as the surface settles back to the bar.
                final gone = (_content.value * _content.duration!.inMilliseconds / _pinch.inMilliseconds).clamp(0.0, 1.0);
                final dockFade = _open ? (reduce ? 1 - _content.value : 1 - gone) : (_content.value > 0 ? (1 - p * 3).clamp(0.0, 1.0) : 1.0);
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (_open)
                      Positioned.fill(
                        child: Semantics(
                          label: 'Close quick actions',
                          button: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _setOpen(false),
                            child: ColoredBox(color: Colors.black.withValues(alpha: .23 * (reduce ? _content.value : p))),
                          ),
                        ),
                      ),
                    Positioned(
                      left: (box.maxWidth - _w.value) / 2,
                      bottom: reduce && _open ? menuBottom : bottom,
                      width: math.max(0, _w.value),
                      height: math.max(0, _h.value),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.c.surface,
                          borderRadius: BorderRadius.circular(lerpDouble(_dockHeight / 2, R.xl, p)!),
                          border: Border.all(color: context.c.line),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? .4 : .12), blurRadius: 24, offset: const Offset(0, 8))],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(lerpDouble(_dockHeight / 2, R.xl, p)!),
                          child: Material(
                            type: MaterialType.transparency,
                            child: Stack(
                              children: [
                                if (_open || _content.value > 0)
                                  Positioned.fill(
                                    child: _filtered(
                                      blur,
                                      Opacity(
                                        opacity: shown.clamp(0.0, 1.0),
                                        // Laid out at final size and clipped, so text is never squashed.
                                        child: OverflowBox(
                                          minWidth: menuW,
                                          maxWidth: menuW,
                                          minHeight: menuH,
                                          maxHeight: menuH,
                                          child: _grid(context, actions, columns, tileH),
                                        ),
                                      ),
                                    ),
                                  ),
                                // Stays mounted; inert and unread while the menu is open.
                                Positioned.fill(
                                  child: IgnorePointer(
                                    ignoring: _open,
                                    child: ExcludeSemantics(
                                      excluding: _open,
                                      child: Opacity(
                                        opacity: dockFade,
                                        child: _filtered(
                                          reduce || !_open ? 0 : 8 * gone,
                                          OverflowBox(maxWidth: dockW, minWidth: dockW, maxHeight: _dockHeight, minHeight: _dockHeight, child: _bar(context, dockW)),
                                        ),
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
                    Positioned(
                      left: (box.maxWidth - _fab) / 2,
                      bottom: dockBottom + (_dockHeight - _fab) / 2,
                      child: _button(context),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  // [enabled] rather than removing the filter keeps the subtree's state.
  Widget _filtered(double sigma, Widget child) => ImageFiltered(
        enabled: sigma >= .3,
        imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal),
        child: child,
      );

  Widget _grid(BuildContext context, List<(IconData, String, VoidCallback)> actions, int columns, double tileH) => Semantics(
        explicitChildNodes: true,
        label: 'Quick actions',
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              for (var r = 0; r < (actions.length / columns).ceil(); r++)
                SizedBox(
                  height: tileH,
                  child: Row(
                    children: [
                      for (var c = r * columns; c < (r + 1) * columns; c++)
                        Expanded(
                          child: c >= actions.length
                              ? const SizedBox()
                              : PressFlash(
                                  label: actions[c].$2,
                                  onTap: actions[c].$3,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      IconBadge(actions[c].$1, size: 42),
                                      const SizedBox(height: 4),
                                      Text(actions[c].$2, textAlign: TextAlign.center, maxLines: 2, style: context.text.labelSmall!.tint(context.c.ink)),
                                    ],
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );

  Widget _bar(BuildContext context, double width) {
    const pad = 6.0;
    final gap = _fab + 12;
    final item = (width - pad * 2 - gap) / 4;
    double x(double i) => pad + i * item + (i > 1 ? gap * (i - 1).clamp(0.0, 1.0) : 0);
    return Stack(
      children: [
        AnimatedBuilder(
          animation: _lens,
          builder: (context, _) {
            final span = widget.tab - _lensFrom;
            final progress = span == 0 ? 1.0 : ((_lens.value - _lensFrom) / span).clamp(0.0, 1.0);
            final lift = 1 + .25 * math.sin(progress * math.pi);
            return Positioned(
              left: x(_lens.value),
              top: 8,
              width: item,
              height: _dockHeight - 18,
              child: Transform.scale(
                scaleY: lift,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: context.c.primarySoft, borderRadius: BorderRadius.circular(R.pill)),
                ),
              ),
            );
          },
        ),
        for (var i = 0; i < 4; i++)
          Positioned(
            left: x(i.toDouble()),
            top: 0,
            bottom: 2,
            width: item,
            child: Semantics(
              button: true,
              selected: widget.tab == i,
              label: _tabs[i].$2,
              excludeSemantics: true,
              onTap: () => widget.onTab(i),
              child: GestureDetector(
                key: ValueKey('tab-${_tabs[i].$2}'),
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTab(i);
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(_tabs[i].$1, size: 22, color: widget.tab == i ? (context.isDark ? context.c.primary : context.c.navy) : context.c.muted),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _tabs[i].$2,
                        style: context.text.labelSmall!.copyWith(
                          color: widget.tab == i ? context.c.ink : context.c.muted,
                          fontWeight: widget.tab == i ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _button(BuildContext context) => Semantics(
        button: true,
        expanded: _open,
        label: _open ? 'Close quick actions' : 'Pay or scan',
        excludeSemantics: true,
        onTap: _toggle,
        child: GestureDetector(
          key: const ValueKey('dock-action'),
          onTapDown: (_) {
            if (!context.reduceMotion) _press.animateTo(1.29, duration: Dur.press, curve: const Cubic(.60, .12, .46, .51));
          },
          onTapUp: (_) {
            if (!context.reduceMotion) _spring(_press, 1, Springs.pressRelease);
          },
          onTapCancel: () => _spring(_press, 1, Springs.pressRelease),
          onTap: () {
            HapticFeedback.mediumImpact();
            _toggle();
          },
          child: AnimatedBuilder(
            animation: _press,
            builder: (context, _) {
              final swell = ((_press.value - 1) / .29).clamp(0.0, 1.0);
              return Transform.scale(
                scale: _press.value,
                child: Container(
                  width: _fab,
                  height: _fab,
                  decoration: BoxDecoration(
                    color: Color.lerp(context.c.primary, Colors.white, .3 * swell),
                    shape: BoxShape.circle,
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 12, offset: Offset(0, 4))],
                  ),
                  child: AnimatedRotation(
                    turns: _open ? .125 : 0,
                    duration: context.motion(const Duration(milliseconds: 170)),
                    child: Icon(LucideIcons.plus, color: context.c.onPrimary, size: 28),
                  ),
                ),
              );
            },
          ),
        ),
      );
}
