import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import 'amount_field.dart';
import 'pickers.dart';
import 'review.dart';

class CardPaymentPage extends StatefulWidget {
  const CardPaymentPage({super.key});
  @override
  State<CardPaymentPage> createState() => _CardPaymentPageState();
}

class _CardPaymentPageState extends State<CardPaymentPage> {
  String? _from;
  int? _amount;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final card = repo.cards.firstWhere((c) => c.isCredit);
    _from ??= repo.accounts.firstWhere((a) => a.currency == 'LKR').id;
    PaymentRequest request() => PaymentRequest(
          requestId: newRequestId(),
          kind: PaymentKind.card,
          fromAccountId: _from!,
          cardId: card.id,
          toName: card.label,
          toDetail: '${card.network} •••• ${card.last4}',
          amount: _amount ?? 0,
        );
    final error = _amount == null ? null : repo.validate(request());
    return PageFrame(
      title: 'Pay credit card',
      subtitle: '${card.label} •••• ${card.last4}',
      footer: AppButton('Continue', key: const ValueKey('continue'), onPressed: _amount != null && error == null ? () => push(context, ReviewPage(request: request())) : null),
      children: [
        const SizedBox(height: S.sm),
        AppCard(
          child: Column(
            children: [
              DetailLine('Owed now', formatMoney(card.outstanding)),
              DetailLine('Minimum due', formatMoney(card.minimumDue)),
              if (card.dueDate != null) DetailLine('Due date', formatDate(card.dueDate!)),
            ],
          ),
        ),
        AccountPicker(label: 'From', value: _from, onChanged: (v) => setState(() => _from = v)),
        const FieldLabel('How much'),
        Wrap(
          spacing: S.sm,
          runSpacing: S.sm,
          children: [
            if (card.minimumDue > 0)
              Choice('Minimum', selected: _amount == card.minimumDue, onTap: () => setState(() => _amount = card.minimumDue)),
            if (card.outstanding > 0)
              Choice('Full balance', selected: _amount == card.outstanding, onTap: () => setState(() => _amount = card.outstanding)),
          ],
        ),
        AmountField(amount: _amount, label: 'Amount', onChanged: (v) => setState(() => _amount = v), error: error),
        if (_amount != null && _amount! < card.outstanding)
          Padding(padding: const EdgeInsets.only(top: S.sm), child: Text('Interest applies to the part you do not pay.', style: context.text.bodySmall)),
      ],
    );
  }
}
