import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/motion.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';

class ScheduledPage extends StatefulWidget {
  const ScheduledPage({super.key});
  @override
  State<ScheduledPage> createState() => _ScheduledPageState();
}

class _ScheduledPageState extends State<ScheduledPage> {
  /// Cancelled rows kept on screen, at their old place, while they collapse.
  final _leaving = <String, (int, Scheduled)>{};
  final _collapsed = <String>{};

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final items = [...repo.scheduled];
    for (final (index, s) in _leaving.values) {
      if (!items.any((i) => i.id == s.id)) items.insert(index.clamp(0, items.length), s);
    }
    return PageFrame(
      title: 'Scheduled payments',
      subtitle: 'Money is checked and taken on the payment date.',
      children: [
        const SizedBox(height: S.sm),
        if (items.isEmpty)
          const EmptyState(icon: LucideIcons.calendarClock, title: 'Nothing scheduled', message: 'Choose a later date or a repeat when you send money.')
        else
          for (final s in items)
            ClipRect(
              key: ValueKey(s.id),
              child: AnimatedAlign(
              alignment: Alignment.topCenter,
              heightFactor: _collapsed.contains(s.id) ? 0 : 1,
              duration: context.motion(const Duration(milliseconds: 200)),
              curve: Curvez.press,
              onEnd: () {
                if (_collapsed.contains(s.id)) {
                  setState(() {
                    _leaving.remove(s.id);
                    _collapsed.remove(s.id);
                  });
                }
              },
              child: Padding(
              padding: const EdgeInsets.only(bottom: S.md),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppRow(
                      title: s.title,
                      subtitle: '${s.toLabel}\n${s.frequency} · next ${formatDate(s.next)}',
                      leading: const IconBadge(LucideIcons.repeat),
                      value: formatMoney(s.amount),
                    ),
                    const Divider(),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () async {
                        final yes = await confirmSheet(
                          context,
                          title: 'Cancel this payment?',
                          message: '${formatMoney(s.amount)} to ${s.toLabel} will not be sent on ${formatDate(s.next)} or later.',
                          confirmLabel: 'Cancel the payment',
                          destructive: true,
                        );
                        if (!yes || !mounted) return;
                        _leaving[s.id] = (repo.scheduled.indexWhere((i) => i.id == s.id), s);
                        await repo.cancelScheduled(s.id);
                        // Collapse only once the bank has confirmed. With reduced
                        // motion the row simply goes.
                        if (!mounted) return;
                        setState(() {
                          if (this.context.reduceMotion) {
                            _leaving.remove(s.id);
                          } else {
                            _collapsed.add(s.id);
                          }
                        });
                        toast(this.context, 'Scheduled payment cancelled.');
                      },
                      child: Text('Cancel payment', style: context.text.labelLarge!.tint(context.c.error)),
                    ),
                  ],
                ),
              ),
            ),
            ),
            ),
      ],
    );
  }
}
