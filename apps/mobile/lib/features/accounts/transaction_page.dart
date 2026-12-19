import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/share.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import 'txn_row.dart';

/// Transaction detail and receipt.
class TransactionPage extends StatelessWidget {
  const TransactionPage({super.key, required this.txn});
  final Txn txn;

  @override
  Widget build(BuildContext context) {
    final account = context.repo.account(txn.accountId);
    return PageFrame(
      title: 'Transaction',
      footer: Builder(
        builder: (context) => AppButton('Share receipt', icon: LucideIcons.share2, kind: ButtonKind.secondary, onPressed: () => shareReceipt(context, [
              (txn.isCredit ? 'Money in' : 'Money out', SignedAmount.text(txn.amount, currency: account.currency)),
              ('Name', txn.title),
              ('Status', txn.status == 'completed' ? 'Completed' : txn.status),
              ('Date and time', formatDateTime(txn.date)),
              (txn.isCredit ? 'Into' : 'From', '${account.name} ${maskNumber(account.number)}'),
              ('Method', txn.method),
              if (txn.fee > 0) ('Fee included', formatMoney(txn.fee)),
              ('Reference', txn.reference),
            ])),
      ),
      children: [
        const SizedBox(height: S.lg),
        Center(child: IconBadge(categoryIcon(txn.category), size: 64)),
        const SizedBox(height: S.md),
        Text(txn.title, textAlign: TextAlign.center, style: context.text.titleLarge),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(SignedAmount.text(txn.amount, currency: account.currency),
              style: context.text.displaySmall!.num.tint(SignedAmount.color(context, txn.amount))),
        ),
        Text(txn.isCredit ? 'Money in' : 'Money out', textAlign: TextAlign.center, style: context.text.bodySmall),
        const SizedBox(height: S.xl),
        AppCard(
          child: Column(children: [
            DetailLine('Status', txn.status == 'completed' ? 'Completed' : txn.status),
            DetailLine('Date and time', formatDateTime(txn.date)),
            DetailLine(txn.isCredit ? 'Into' : 'From', '${account.name} ${maskNumber(account.number)}'),
            DetailLine('Method', txn.method),
            DetailLine('Category', categoryLabels[txn.category] ?? txn.category),
            if (txn.fee > 0) DetailLine('Fee included', formatMoney(txn.fee)),
            if (txn.note?.isNotEmpty == true) DetailLine('Note', txn.note!),
            DetailLine('Reference', txn.reference),
          ]),
        ),
        Center(
          child: TextButton.icon(
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            icon: const Icon(LucideIcons.copy, size: 18),
            label: const Text('Copy reference'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: txn.reference));
              toast(context, 'Reference copied.');
            },
          ),
        ),
      ],
    );
  }
}
