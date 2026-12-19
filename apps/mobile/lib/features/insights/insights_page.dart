import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/motion.dart';
import '../../design/motion_widgets.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../accounts/txn_row.dart';

class MonthSummary {
  MonthSummary(this.month);
  final DateTime month;
  int moneyIn = 0, moneyOut = 0;
  final Map<String, int> byCategory = {};
}

/// Rupee money in and out per month, leaving out transfers between own accounts.
List<MonthSummary> summarise(List<Txn> txns, Set<String> rupeeAccounts, DateTime now, {int months = 6}) {
  final n = toColombo(now);
  final out = [for (var i = months - 1; i >= 0; i--) MonthSummary(DateTime(n.year, n.month - i))];
  for (final t in txns) {
    if (t.category == 'transfer' || !rupeeAccounts.contains(t.accountId)) continue;
    final d = toColombo(t.date);
    for (final m in out) {
      if (m.month.year != d.year || m.month.month != d.month) continue;
      if (t.amount > 0) {
        m.moneyIn += t.amount;
      } else {
        m.moneyOut -= t.amount;
        m.byCategory.update(t.category, (v) => v - t.amount, ifAbsent: () => -t.amount);
      }
    }
  }
  return out;
}

class InsightsPage extends StatefulWidget {
  const InsightsPage({super.key});
  @override
  State<InsightsPage> createState() => _InsightsPageState();
}

class _InsightsPageState extends State<InsightsPage> {
  int? _index;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final months = summarise(repo.transactions(), {for (final a in repo.accounts) if (a.currency == 'LKR') a.id}, repo.now);
    final i = _index ??= months.length - 1;
    final m = months[i];
    final categories = m.byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = categories.isEmpty ? 1 : categories.first.value;
    final net = m.moneyIn - m.moneyOut;

    Widget figure(String label, int value, IconData icon, Color color) => MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: S.sm),
            child: Row(children: [
              IconBadge(icon, size: 36, color: color),
              const SizedBox(width: S.md),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: context.text.bodySmall),
                  FittedBox(fit: BoxFit.scaleDown, child: CountUp(value: value, format: (v) => formatMoney(v), style: context.text.titleLarge)),
                ]),
              ),
            ]),
          ),
        );

    return PageFrame(
      title: 'Insights',
      subtitle: 'Rupee accounts. Transfers between your own accounts are left out.',
      children: [
        const SizedBox(height: S.md),
        Row(children: [
          CircleIconButton(icon: LucideIcons.chevronLeft, label: 'Previous month', onPressed: () => setState(() => _index = math.max(0, i - 1))),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Center(child: RollingText('${monthName(m.month.month)} ${m.month.year}', style: context.text.titleMedium)),
            ),
          ),
          CircleIconButton(icon: LucideIcons.chevronRight, label: 'Next month', onPressed: () => setState(() => _index = math.min(months.length - 1, i + 1))),
        ]),
        const SizedBox(height: S.md),
        AppCard(
          child: Column(children: [
            figure('Money in', m.moneyIn, LucideIcons.arrowDownLeft, context.c.success),
            figure('Money out', m.moneyOut, LucideIcons.arrowUpRight, context.c.ink),
            const Divider(),
            DetailLine(net >= 0 ? 'Left over' : 'Spent more than came in', formatMoney(net.abs())),
          ]),
        ),
        const SectionHeader('Spending by category'),
        if (categories.isEmpty)
          const EmptyState(icon: LucideIcons.chartColumn, title: 'No spending this month', message: 'Choose another month.')
        else
          AppCard(
            child: Column(
              children: [
                for (final e in categories)
                  MergeSemantics(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: S.sm),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          Icon(categoryIcon(e.key), size: 16, color: context.c.muted),
                          const SizedBox(width: S.sm),
                          Expanded(
                            child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: S.sm, children: [
                              Text(categoryLabels[e.key] ?? e.key, style: context.text.labelMedium),
                              Text(formatMoney(e.value), style: context.text.labelMedium!.num),
                            ]),
                          ),
                        ]),
                        const SizedBox(height: 6),
                        ProgressBar(key: ValueKey('${e.key}-$i'), value: e.value / top, label: '${categoryLabels[e.key]} share of largest category'),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        const SectionHeader('Six month trend'),
        AppCard(child: _Trend(months: months, selected: i, onSelect: (v) => setState(() => _index = v))),
      ],
    );
  }
}

class _Trend extends StatelessWidget {
  const _Trend({required this.months, required this.selected, required this.onSelect});
  final List<MonthSummary> months;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final top = months.fold<int>(1, (t, m) => math.max(t, math.max(m.moneyIn, m.moneyOut)));
    Widget bar(int v, Color color, bool solid) => Container(
          width: 12,
          height: math.max(2, 140 * v / top),
          decoration: BoxDecoration(
            color: solid ? color : Colors.transparent,
            border: Border.all(color: color, width: 2),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
          ),
        );
    Widget key(Color color, bool solid, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: solid ? color : null, border: Border.all(color: color, width: 2))),
          const SizedBox(width: S.xs),
          Flexible(child: Text(label, style: context.text.labelSmall)),
        ]);
    return Column(
      children: [
        Wrap(spacing: S.lg, children: [
          key(context.c.primary, true, 'Money in (solid)'),
          key(context.c.muted, false, 'Money out (outline)'),
        ]),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: S.sm),
          child: Align(alignment: Alignment.centerLeft, child: Text('Highest bar: ${formatMoney(top)}', style: context.text.labelSmall!.num)),
        ),
        Wipe(
          duration: const Duration(milliseconds: 550),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, m) in months.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    label: '${monthName(m.month.month)}: in ${formatMoney(m.moneyIn)}, out ${formatMoney(m.moneyOut)}',
                    excludeSemantics: true,
                    onTap: () => onSelect(i),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(R.sm),
                      onTap: () => onSelect(i),
                      child: AnimatedContainer(
                        duration: context.motion(const Duration(milliseconds: 180)),
                        padding: const EdgeInsets.symmetric(vertical: S.xs),
                        decoration: BoxDecoration(
                          color: i == selected ? context.c.primarySoft : Colors.transparent,
                          borderRadius: BorderRadius.circular(R.sm),
                        ),
                        child: Column(children: [
                          SizedBox(
                            height: 144,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [bar(m.moneyIn, context.c.primary, true), const SizedBox(width: 3), bar(m.moneyOut, context.c.muted, false)],
                            ),
                          ),
                          const SizedBox(height: S.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(monthShort(m.month.month), style: context.text.labelSmall!.tint(i == selected ? context.c.ink : context.c.muted)),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
