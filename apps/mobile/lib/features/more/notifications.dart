import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import 'security.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static IconData _icon(String kind) => switch (kind) {
        'bill' => LucideIcons.receiptText,
        'security' => LucideIcons.shieldAlert,
        _ => LucideIcons.banknote,
      };

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final items = repo.notifications;
    return PageFrame(
      title: 'Notifications',
      footer: repo.unreadCount == 0 ? null : AppButton('Mark all as read', kind: ButtonKind.secondary, onPressed: repo.markAllRead),
      children: [
        const SizedBox(height: S.sm),
        if (items.isEmpty)
          const EmptyState(icon: LucideIcons.bellOff, title: 'No notifications', message: 'Alerts about your money and security appear here.')
        else
          RowGroup(children: [
            for (final AppNotification n in items)
              AppRow(
                title: n.title,
                subtitle: '${n.body}\n${relativeDay(n.date, repo.now)}, ${formatTime(n.date)}',
                leading: IconBadge(_icon(n.kind), size: 40),
                trailing: n.read
                    ? null
                    : Container(
                        padding: const EdgeInsets.symmetric(horizontal: S.sm, vertical: 2),
                        decoration: BoxDecoration(color: context.c.primarySoft, borderRadius: BorderRadius.circular(R.pill)),
                        child: Text('New', style: context.text.labelSmall!.tint(context.c.ink)),
                      ),
                onTap: () async {
                  repo.markRead(n.id);
                  await showAppSheet<void>(
                    context,
                    title: n.title,
                    builder: (context) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(n.body, style: context.text.bodyLarge),
                        const SizedBox(height: S.sm),
                        Text(formatDateTime(n.date), style: context.text.bodySmall),
                        if (n.kind == 'security') ...[
                          const SizedBox(height: S.lg),
                          AppButton('Review your devices', onPressed: () {
                            Navigator.pop(context);
                            push(context, const SecurityPage());
                          }),
                        ],
                      ],
                    ),
                  );
                },
              ),
          ]),
      ],
    );
  }
}
