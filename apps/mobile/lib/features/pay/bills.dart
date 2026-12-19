import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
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

IconData billerIcon(String category) => switch (category) {
      'Telephone' => LucideIcons.smartphone,
      'Electricity' => LucideIcons.zap,
      'Water' => LucideIcons.droplet,
      'Insurance' => LucideIcons.shieldCheck,
      'Government' => LucideIcons.landmark,
      _ => LucideIcons.receiptText,
    };

String dueLabel(SavedBiller b, DateTime now) {
  if (b.due == 0 || b.dueDate == null) return 'Nothing due';
  final d = daysUntil(b.dueDate!, now);
  if (d < 0) return 'Overdue since ${formatShortDate(b.dueDate!)}';
  if (d == 0) return 'Due today';
  return 'Due in $d ${d == 1 ? 'day' : 'days'} · ${formatShortDate(b.dueDate!)}';
}

class BillsPage extends StatelessWidget {
  const BillsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    return PageFrame(
      title: 'Pay a bill',
      footer: AppButton('Pay another biller', icon: LucideIcons.plus, onPressed: () async {
        final b = await pickFrom<Biller>(
          context,
          title: 'Choose a biller',
          items: repo.billers,
          label: (b) => b.name,
          caption: (b) => b.category,
          leading: (b) => IconBadge(billerIcon(b.category), size: 40),
        );
        if (b != null && context.mounted) push(context, BillForm(biller: b));
      }),
      children: [
        const SectionHeader('Saved billers'),
        if (repo.savedBillers.isEmpty)
          const EmptyState(icon: LucideIcons.receiptText, title: 'No saved billers', message: 'Billers you save appear here with their due dates.')
        else
          RowGroup(children: [
            for (final s in repo.savedBillers)
              AppRow(
                title: s.nickname,
                subtitle: '${repo.biller(s.billerId).name}\n${dueLabel(s, repo.now)}',
                leading: IconBadge(billerIcon(repo.biller(s.billerId).category)),
                value: s.due > 0 ? formatMoney(s.due) : null,
                chevron: true,
                onTap: () => push(context, BillForm(biller: repo.biller(s.billerId), saved: s)),
              ),
          ]),
      ],
    );
  }
}

class BillForm extends StatefulWidget {
  const BillForm({super.key, required this.biller, this.saved});
  final Biller biller;
  final SavedBiller? saved;
  @override
  State<BillForm> createState() => _BillFormState();
}

class _BillFormState extends State<BillForm> {
  String? _from;
  int? _amount;
  bool _save = false, _busy = false;
  late final _ref = TextEditingController(text: widget.saved?.reference);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_from != null) return;
    _from = context.repo.accounts.firstWhere((a) => a.currency == 'LKR').id;
    final due = widget.saved?.due ?? 0;
    if (due > 0) _amount = due;
  }

  @override
  void dispose() {
    _ref.dispose();
    super.dispose();
  }

  PaymentRequest _request() => PaymentRequest(
        requestId: newRequestId(),
        kind: PaymentKind.bill,
        fromAccountId: _from!,
        billerId: widget.biller.id,
        toName: widget.biller.name,
        toDetail: _ref.text.trim(),
        amount: _amount ?? 0,
      );

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final error = _amount == null ? null : repo.validate(_request());
    final refOk = _ref.text.trim().length >= 4;
    return PageFrame(
      title: widget.biller.name,
      subtitle: widget.saved == null ? widget.biller.category : widget.saved!.nickname,
      footer: AppButton('Continue', key: const ValueKey('continue'), busy: _busy, onPressed: _amount != null && refOk && error == null
          ? () async {
              final request = _request();
              if (_save && widget.saved == null) {
                setState(() => _busy = true);
                await repo.addSavedBiller(widget.biller.id, '', _ref.text);
                if (!context.mounted) return;
                setState(() => _busy = false);
              }
              push(context, ReviewPage(request: request));
            }
          : null),
      children: [
        AccountPicker(label: 'From', value: _from, onChanged: (v) => setState(() => _from = v)),
        LabeledField(
          label: widget.biller.refLabel,
          controller: _ref,
          onChanged: (_) => setState(() {}),
          textInputAction: TextInputAction.done,
          keyboardType: widget.biller.refLabel.contains('Mobile') ? TextInputType.phone : TextInputType.text,
        ),
        AmountField(amount: _amount, onChanged: (v) => setState(() => _amount = v), error: error),
        if (widget.saved != null && widget.saved!.due > 0)
          Padding(
            padding: const EdgeInsets.only(top: S.sm),
            child: Text('Amount due ${formatMoney(widget.saved!.due)}. ${dueLabel(widget.saved!, repo.now)}.', style: context.text.bodySmall),
          ),
        if (widget.saved == null)
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text('Save this biller', style: context.text.titleSmall),
            value: _save,
            onChanged: (v) => setState(() => _save = v),
          ),
      ],
    );
  }
}
