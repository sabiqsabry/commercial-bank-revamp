import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../state/app_state.dart';
import '../shell/shell.dart';
import 'bills.dart';
import 'card_payment.dart';
import 'payees.dart';
import 'qr_page.dart';
import 'scheduled_page.dart';
import 'transfer_form.dart';

class PayHub extends StatelessWidget {
  const PayHub({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    if (!repo.isLoaded) return const SizedBox();
    Widget row(IconData icon, String title, String subtitle, Widget Function() page) => AppRow(
          title: title,
          subtitle: subtitle,
          leading: IconBadge(icon),
          chevron: true,
          onTap: () => push(context, page()),
        );
    final favourites = repo.payees.where((p) => p.favourite).toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(S.lg, S.lg, S.lg, navSpace(context)),
        children: [
          Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text('Pay and transfer', style: context.text.headlineMedium)),
                const SectionHeader('Send again'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final p in favourites)
                        Semantics(
                          button: true,
                          label: 'Send money to ${p.name}',
                          excludeSemantics: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(R.md),
                            onTap: () => push(context, TransferForm.send(payee: p)),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 78),
                              child: Padding(
                                padding: const EdgeInsets.all(S.sm),
                                child: Column(children: [
                                  Avatar(p.name, size: 52),
                                  const SizedBox(height: S.xs),
                                  Text(p.nickname, style: context.text.labelSmall!.tint(context.c.ink)),
                                ]),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SectionHeader('Send money'),
                RowGroup(children: [
                  row(LucideIcons.arrowLeftRight, 'Between my accounts', 'Instant, no fee', () => const TransferForm.own()),
                  row(LucideIcons.send, 'To someone', 'ComBank or another bank', () => const TransferForm.send()),
                  row(LucideIcons.qrCode, 'Scan a QR code', 'Proposed LankaQR integration', () => const QrPage()),
                ]),
                const SectionHeader('Pay'),
                RowGroup(children: [
                  row(LucideIcons.receiptText, 'Bills', 'Phone, power, water, insurance', () => const BillsPage()),
                  row(LucideIcons.creditCard, 'Credit card', 'Pay what you owe', () => const CardPaymentPage()),
                ]),
                const SectionHeader('Manage'),
                RowGroup(children: [
                  row(LucideIcons.users, 'Saved payees', '${repo.payees.length} saved', () => const PayeesPage()),
                  row(LucideIcons.calendarClock, 'Scheduled and recurring', '${repo.scheduled.length} upcoming', () => const ScheduledPage()),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
