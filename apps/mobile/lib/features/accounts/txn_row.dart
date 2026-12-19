import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import 'transaction_page.dart';

const categoryLabels = {
  'groceries': 'Groceries',
  'transport': 'Transport',
  'dining': 'Dining',
  'bills': 'Bills',
  'shopping': 'Shopping',
  'health': 'Health',
  'entertainment': 'Entertainment',
  'cash': 'Cash',
  'income': 'Income',
  'transfer': 'Own transfers',
  'transfer-out': 'Transfers',
};

IconData categoryIcon(String c) => switch (c) {
      'groceries' => LucideIcons.shoppingBasket,
      'transport' => LucideIcons.car,
      'dining' => LucideIcons.utensils,
      'bills' => LucideIcons.receiptText,
      'shopping' => LucideIcons.shoppingBag,
      'health' => LucideIcons.heartPulse,
      'entertainment' => LucideIcons.clapperboard,
      'cash' => LucideIcons.banknote,
      'income' => LucideIcons.arrowDownLeft,
      'transfer' => LucideIcons.arrowLeftRight,
      _ => LucideIcons.send,
    };

/// Lists drop the current year so the line stays on one row.
String _listDay(DateTime d, DateTime now) {
  final day = relativeDay(d, now);
  return day == formatDate(d) && toColombo(d).year == toColombo(now).year ? formatShortDate(d) : day;
}

class TxnRow extends StatelessWidget {
  const TxnRow(this.txn, {super.key, this.showDate = true, this.hideAmount = false});
  final Txn txn;
  final bool showDate, hideAmount;

  @override
  Widget build(BuildContext context) {
    final currency = context.repo.account(txn.accountId).currency;
    return AppRow(
      title: txn.title,
      subtitle: showDate ? '${_listDay(txn.date, context.repo.now)} · ${txn.method}' : txn.method,
      leading: IconBadge(categoryIcon(txn.category), size: 40),
      value: hideAmount ? '$currency ••••' : SignedAmount.text(txn.amount, currency: currency),
      valueColor: hideAmount ? null : SignedAmount.color(context, txn.amount),
      onTap: () => push(context, TransactionPage(txn: txn)),
    );
  }
}
