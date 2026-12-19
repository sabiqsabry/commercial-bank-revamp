import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/motion.dart';
import '../../design/motion_widgets.dart';
import '../../design/routes.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../pay/pickers.dart';
import '../pay/transfer_form.dart';
import 'statement_page.dart';
import 'txn_row.dart';

String balanceText(BuildContext context, int minor, String currency) =>
    context.app.balancesHidden ? '$currency ••••••' : formatMoney(minor, currency: currency);

/// B-D2: the card grows into the header (450 ms in, 350 ms back). [heroTag]
/// names the surface it grows from.
Route<void> accountRoute(String id, {String? heroTag}) => ExpandRoute<void>(
  builder: (_) => AccountDetailPage(accountId: id, heroTag: heroTag),
  // The page background covers the old screen first, then the content
  // arrives, so two screens of text are never legible on top of each other.
  enter: (context, a, child) => Stack(
    fit: StackFit.expand,
    children: [
      FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: const Interval(0, .25)),
        child: ColoredBox(color: context.c.bg),
      ),
      FadeTransition(
        opacity: CurvedAnimation(
          parent: a,
          curve: const Interval(.2, .7, curve: Curvez.move),
        ),
        child: child,
      ),
    ],
  ),
);

/// A list row on [surface] turning into the navy header, and back. The route
/// animation runs 0 to 1 on the way in and 1 to 0 on the way back.
Widget _rowFlight(BuildContext context, Animation<double> animation, HeroFlightDirection direction, BuildContext from, BuildContext to) {
  final c = context.c;
  return AnimatedBuilder(
    animation: animation,
    builder: (_, _) => DecoratedBox(
      decoration: BoxDecoration(
        color: Color.lerp(c.surface, c.navy, animation.value),
        borderRadius: BorderRadius.circular(lerpDouble(R.lg, R.xl, animation.value)!),
      ),
    ),
  );
}

/// The background shared between a list entry and the detail header.
class AccountHero extends StatelessWidget {
  const AccountHero({super.key, required this.tag, required this.color, this.radius = R.lg, this.fromRow = false});
  final String tag;
  final Color color;
  final double radius;

  /// True when the other end is a Home row rather than a navy card.
  final bool fromRow;

  @override
  Widget build(BuildContext context) => HeroMode(
    enabled: !context.reduceMotion,
    child: Hero(
      tag: tag,
      transitionOnUserGestures: true,
      createRectTween: (a, b) => RectTween(begin: a, end: b),
      flightShuttleBuilder: fromRow ? _rowFlight : null,
      child: DecoratedBox(
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
      ),
    ),
  );
}

/// The surface shared between the list card and the detail header.
class AccountSurface extends StatelessWidget {
  const AccountSurface({super.key, required this.account, required this.child, this.radius = R.lg, this.onTap, this.heroTag});
  final Account account;
  final Widget child;
  final double radius;
  final VoidCallback? onTap;
  final String? heroTag;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: AccountHero(
          tag: heroTag ?? 'account-${account.id}',
          color: context.c.navy,
          radius: radius,
          fromRow: heroTag != null,
        ),
      ),
      Material(
        type: MaterialType.transparency,
        child: onTap == null ? child : InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: child),
      ),
    ],
  );
}

class AccountsPage extends StatelessWidget {
  const AccountsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final on = context.c.onNavy;
    return PageFrame(
      title: 'Accounts',
      actions: [
        CircleIconButton(
          icon: context.app.balancesHidden ? LucideIcons.eyeOff : LucideIcons.eye,
          label: context.app.balancesHidden ? 'Show balances' : 'Hide balances',
          onPressed: context.app.toggleBalances,
        ),
      ],
      children: [
        const SizedBox(height: S.sm),
        for (final a in repo.accounts)
          Padding(
            padding: const EdgeInsets.only(bottom: S.md),
            child: MergeSemantics(
              child: AccountSurface(
                account: a,
                onTap: () => Navigator.push(context, accountRoute(a.id)),
                child: Padding(
                  padding: const EdgeInsets.all(S.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(accountIcon(a.type), color: on, size: 20),
                          const SizedBox(width: S.sm),
                          Expanded(child: Text(a.name, style: context.text.titleSmall!.tint(on))),
                          Icon(LucideIcons.chevronRight, color: on, size: 18),
                        ],
                      ),
                      Text('${a.typeLabel} ${maskNumber(a.number)}', style: context.text.bodySmall!.tint(on.withValues(alpha: .8))),
                      const SizedBox(height: S.lg),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(balanceText(context, a.available, a.currency), style: context.text.headlineMedium!.num.tint(on)),
                      ),
                      Text('Available', style: context.text.labelSmall!.tint(on.withValues(alpha: .8))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        AppButton('Request a statement', kind: ButtonKind.secondary, icon: LucideIcons.fileText, onPressed: () => push(context, const StatementPage())),
      ],
    );
  }
}

enum _Direction { all, moneyIn, moneyOut }

class AccountDetailPage extends StatefulWidget {
  const AccountDetailPage({super.key, required this.accountId, this.heroTag});
  final String accountId;
  final String? heroTag;
  @override
  State<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends State<AccountDetailPage> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  _Direction _direction = _Direction.all;
  int? _days;
  String? _category;
  int _limit = 20;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Closing balance after each of the last 30 days, oldest first.
  List<int> _trend(Account a, List<Txn> txns, DateTime now) {
    final out = <int>[];
    var balance = a.current;
    var i = 0;
    for (var d = 0; d < 30; d++) {
      out.add(balance);
      final cutoff = now.subtract(Duration(days: d + 1));
      while (i < txns.length && txns[i].date.isAfter(cutoff)) {
        balance -= txns[i].amount;
        i++;
      }
    }
    return out.reversed.toList();
  }

  List<Txn> _filtered(List<Txn> all, DateTime now) {
    final q = _search.text.trim().toLowerCase();
    return all.where((t) {
      if (_direction == _Direction.moneyIn && !t.isCredit) return false;
      if (_direction == _Direction.moneyOut && t.isCredit) return false;
      if (_days != null && now.difference(t.date).inDays >= _days!) return false;
      if (_category != null && t.category != _category) return false;
      if (q.isEmpty) return true;
      final amount = formatMoney(t.amount.abs()).toLowerCase();
      return '${t.title} ${t.reference} ${t.method}'.toLowerCase().contains(q) || amount.contains(q) || amount.replaceAll(',', '').contains(q);
    }).toList();
  }

  Future<void> _filters() async {
    await showAppSheet<void>(
      context,
      title: 'Filter',
      builder: (context) => StatefulBuilder(
        builder: (context, redraw) {
          void apply(VoidCallback f) {
            setState(f);
            redraw(() {});
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FieldLabel('Date'),
              Wrap(
                spacing: S.sm,
                runSpacing: S.sm,
                children: [
                  for (final (d, l) in const [(null, 'All'), (7, 'Last 7 days'), (30, 'Last 30 days'), (90, 'Last 90 days')])
                    Choice(l, selected: _days == d, onTap: () => apply(() => _days = d)),
                ],
              ),
              const FieldLabel('Category'),
              Wrap(
                spacing: S.sm,
                runSpacing: S.sm,
                children: [
                  Choice('All', selected: _category == null, onTap: () => apply(() => _category = null)),
                  for (final e in categoryLabels.entries)
                    Choice(e.value, icon: categoryIcon(e.key), selected: _category == e.key, onTap: () => apply(() => _category = e.key)),
                ],
              ),
              const SizedBox(height: S.xl),
              AppButton('Show results', onPressed: () => Navigator.pop(context)),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final a = repo.account(widget.accountId);
    final all = repo.transactions(accountId: a.id);
    final shown = _filtered(all, repo.now);
    final page = shown.take(_limit).toList();
    final on = context.c.onNavy;
    final hidden = context.app.balancesHidden;
    final active = (_days != null ? 1 : 0) + (_category != null ? 1 : 0);

    final days = <String, List<Txn>>{};
    for (final t in page) {
      days.putIfAbsent(relativeDay(t.date, repo.now), () => []).add(t);
    }

    // The status bar strip is navy in both themes, so its icons stay light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(
                  child: AccountSurface(
                    account: a,
                    radius: R.xl,
                    heroTag: widget.heroTag,
                    child: SafeArea(
                      bottom: false,
                      child: Centered(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(S.lg, S.sm, S.lg, S.xl),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  CircleIconButton(
                                    icon: LucideIcons.arrowLeft,
                                    label: 'Back',
                                    color: on,
                                    background: Colors.white12,
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  const Spacer(),
                                  CircleIconButton(
                                    icon: hidden ? LucideIcons.eyeOff : LucideIcons.eye,
                                    label: hidden ? 'Show balances' : 'Hide balances',
                                    color: on,
                                    background: Colors.white12,
                                    onPressed: context.app.toggleBalances,
                                  ),
                                ],
                              ),
                              const SizedBox(height: S.md),
                              Semantics(header: true, child: Text(a.name, style: context.text.titleLarge!.tint(on))),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text('${a.typeLabel} ${maskNumber(a.number)}', style: context.text.bodySmall!.tint(on.withValues(alpha: .8))),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy account number',
                                    icon: Icon(LucideIcons.copy, size: 16, color: on),
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: a.number));
                                      toast(context, 'Account number copied.');
                                    },
                                  ),
                                ],
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(balanceText(context, a.available, a.currency), style: context.text.displaySmall!.num.tint(on)),
                              ),
                              Text('Available to use', style: context.text.labelSmall!.tint(on.withValues(alpha: .8))),
                              const SizedBox(height: S.md),
                              if (!hidden) ...[
                                Sparkline(values: _trend(a, all, repo.now), color: context.c.accent, label: 'Balance over the last 30 days'),
                                Text('Balance, last 30 days', style: context.text.labelSmall!.tint(on.withValues(alpha: .8))),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(S.lg, S.md, S.lg, 130 + MediaQuery.paddingOf(context).bottom),
                  sliver: SliverToBoxAdapter(
                    child: Centered(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppCard(
                            child: Column(
                              children: [
                                DetailLine('Current balance', balanceText(context, a.current, a.currency)),
                                DetailLine('On hold', balanceText(context, a.holds, a.currency)),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text('Money on hold is set aside for card payments that have not finished.', style: context.text.bodySmall),
                                ),
                              ],
                            ),
                          ),
                          const SectionHeader('History'),
                          LabeledField(
                            label: 'Search by name, amount or reference',
                            controller: _search,
                            onChanged: (_) => setState(() => _limit = 20),
                            textInputAction: TextInputAction.search,
                            suffix: _search.text.isEmpty
                                ? const Icon(LucideIcons.search, size: 20)
                                : IconButton(tooltip: 'Clear search', icon: const Icon(LucideIcons.x, size: 20), onPressed: () => setState(_search.clear)),
                          ),
                          const SizedBox(height: S.md),
                          Wrap(
                            spacing: S.sm,
                            runSpacing: S.sm,
                            children: [
                              for (final (d, l) in const [(_Direction.all, 'All'), (_Direction.moneyIn, 'Money in'), (_Direction.moneyOut, 'Money out')])
                                Choice(l, selected: _direction == d, onTap: () => setState(() => _direction = d)),
                              Choice(active == 0 ? 'Filters' : 'Filters ($active)', icon: LucideIcons.slidersHorizontal, selected: active > 0, onTap: _filters),
                            ],
                          ),
                          if (shown.isEmpty)
                            EmptyState(
                              icon: LucideIcons.searchX,
                              title: 'No matching transactions',
                              message: 'Try a different word or clear the filters.',
                              action: 'Clear filters',
                              onAction: () => setState(() {
                                _search.clear();
                                _direction = _Direction.all;
                                _days = null;
                                _category = null;
                              }),
                            ),
                          for (final entry in days.entries) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: S.lg, bottom: S.sm),
                              child: Text(entry.key, style: context.text.labelSmall),
                            ),
                            RowGroup(children: [for (final t in entry.value) TxnRow(t, showDate: false)]),
                          ],
                          if (shown.length > _limit)
                            Padding(
                              padding: const EdgeInsets.only(top: S.md),
                              child: AppButton(
                                'Show more (${shown.length - _limit} left)',
                                kind: ButtonKind.secondary,
                                onPressed: () => setState(() => _limit += 20),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top,
              child: ColoredBox(color: context.c.navy),
            ),
            Positioned(
              left: S.lg,
              right: S.lg,
              bottom: MediaQuery.paddingOf(context).bottom + S.sm,
              child: ContextBar(
                actions: [
                  if (a.currency == 'LKR') (LucideIcons.send, 'Send', () => push(context, TransferForm.send(fromAccountId: a.id))),
                  if (a.currency == 'LKR') (LucideIcons.arrowLeftRight, 'Transfer', () => push(context, TransferForm.own(fromAccountId: a.id))),
                  (LucideIcons.fileText, 'Statement', () => push(context, StatementPage(accountId: a.id))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A8: the bottom bar morphs into actions for this page, spring 400/32 with
/// contents sharpening as it arrives.
class ContextBar extends StatefulWidget {
  const ContextBar({super.key, required this.actions});
  final List<(IconData, String, VoidCallback)> actions;
  @override
  State<ContextBar> createState() => _ContextBarState();
}

class _ContextBarState extends State<ContextBar> with SingleTickerProviderStateMixin {
  late final _c = AnimationController.unbounded(vsync: this);
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    if (context.reduceMotion) {
      _c.value = 1;
    } else {
      _c.animateWith(SpringSimulation(Springs.contextBar, 0, 1, 0, snapToEnd: true));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.3,
    child: Center(
      heightFactor: 1,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => FractionallySizedBox(
          widthFactor: (.55 + .45 * _c.value).clamp(0.0, 1.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              height: 68,
              decoration: BoxDecoration(
                color: context.c.surface,
                borderRadius: BorderRadius.circular(R.pill),
                border: Border.all(color: context.c.line),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: context.isDark ? .4 : .12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Opacity(
                opacity: ((_c.value - .4) / .6).clamp(0.0, 1.0),
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    children: [
                      for (final (icon, label, onTap) in widget.actions)
                        Expanded(
                          child: InkWell(
                            onTap: onTap,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(icon, size: 22, color: context.c.ink),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(label, style: context.text.labelSmall!.tint(context.c.ink)),
                                ),
                              ],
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
    ),
  );
}
