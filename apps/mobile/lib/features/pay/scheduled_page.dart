import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';

class ScheduledPage extends StatelessWidget {
  const ScheduledPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final items = repo.scheduled;
    return PageFrame(
      title: 'Scheduled payments',
      subtitle: 'Money is checked and taken on the payment date.',
      children: [
        const SizedBox(height: S.sm),
        if (items.isEmpty)
          const EmptyState(icon: LucideIcons.calendarClock, title: 'Nothing scheduled', message: 'Choose a later date or a repeat when you send money.')
        else
          for (final s in items)
            Padding(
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
                        if (!yes) return;
                        await repo.cancelScheduled(s.id);
                        if (context.mounted) toast(context, 'Scheduled payment cancelled.');
                      },
                      child: Text('Cancel payment', style: context.text.labelLarge!.tint(context.c.error)),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }
}
