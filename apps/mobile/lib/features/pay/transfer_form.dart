import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import 'amount_field.dart';
import 'payees.dart';
import 'pickers.dart';
import 'review.dart';

/// Own-account transfers and payments to saved or new payees.
class TransferForm extends StatefulWidget {
  const TransferForm.own({super.key, this.fromAccountId})
      : own = true,
        payee = null;
  const TransferForm.send({super.key, this.payee, this.fromAccountId}) : own = false;
  final bool own;
  final Payee? payee;
  final String? fromAccountId;

  @override
  State<TransferForm> createState() => _TransferFormState();
}

class _TransferFormState extends State<TransferForm> {
  String? _from, _to, _purpose;
  Payee? _payee;
  int? _amount;
  Rail _rail = Rail.cefts;
  DateTime? _date;
  Frequency _frequency = Frequency.once;
  final _note = TextEditingController();
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_init) return;
    _init = true;
    final rupee = context.repo.accounts.where((a) => a.currency == 'LKR').toList();
    _from = widget.fromAccountId != null && context.repo.account(widget.fromAccountId!).currency == 'LKR'
        ? widget.fromAccountId
        : rupee.first.id;
    if (widget.own) _to = rupee.firstWhere((a) => a.id != _from).id;
    _payee = widget.payee;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  PaymentKind get _kind => widget.own
      ? PaymentKind.own
      : (_payee?.isComBank ?? true ? PaymentKind.withinBank : PaymentKind.otherBank);

  bool get _complete =>
      (widget.own ? _to != null : _payee != null) && _amount != null && (_kind != PaymentKind.otherBank || _purpose != null);

  PaymentRequest _request([Rail? rail]) {
    final repo = context.repo;
    final to = widget.own ? repo.account(_to!) : null;
    return PaymentRequest(
      requestId: newRequestId(),
      kind: _kind,
      fromAccountId: _from!,
      toAccountId: _to,
      toName: to?.name ?? _payee?.name ?? '',
      toDetail: to != null ? maskNumber(to.number) : '${_payee?.bank} · ${_payee?.account}',
      amount: _amount ?? 0,
      rail: _kind == PaymentKind.otherBank ? (rail ?? _rail) : Rail.internal,
      date: _date,
      frequency: _frequency,
      purpose: _kind == PaymentKind.otherBank ? _purpose : null,
      note: _note.text.trim(),
    );
  }

  Future<void> _pickDate() async {
    final now = toColombo(context.repo.now);
    final first = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: first.add(const Duration(days: 1)),
      firstDate: first.add(const Duration(days: 1)),
      lastDate: first.add(const Duration(days: 365)),
      currentDate: first,
      helpText: 'Payment date',
    );
    if (picked != null) setState(() => _date = DateTime.utc(picked.year, picked.month, picked.day, 3));
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    // CEFTS cannot carry more than LKR 5M.
    if ((_amount ?? 0) > 500000000 && _rail == Rail.cefts) _rail = Rail.rtgs;
    final ready = (widget.own ? _to != null : _payee != null) && _amount != null;
    final error = ready ? repo.validate(_request()) : null;
    return PageFrame(
      title: widget.own ? 'Between my accounts' : 'Send money',
      footer: AppButton(
        'Continue',
        key: const ValueKey('continue'),
        onPressed: _complete && error == null ? () => push(context, ReviewPage(request: _request())) : null,
      ),
      children: [
        AccountPicker(
          label: 'From',
          value: _from,
          onChanged: (v) => setState(() {
            _from = v;
            if (_to == v) _to = null;
          }),
        ),
        if (widget.own)
          AccountPicker(label: 'To', value: _to, exclude: _from, onChanged: (v) => setState(() => _to = v))
        else
          PickerField(
            key: const ValueKey('payee-picker'),
            label: 'To',
            value: _payee?.name,
            caption: _payee == null ? null : '${_payee!.bank} · ${_payee!.account}',
            leading: _payee == null ? null : Avatar(_payee!.name, size: 40),
            onTap: () async {
              final p = await pickPayee(context, _payee);
              if (p != null) setState(() => _payee = p);
            },
          ),
        AmountField(amount: _amount, onChanged: (v) => setState(() => _amount = v), error: error),
        if (_kind == PaymentKind.otherBank && !widget.own && _payee != null) ...[
          const FieldLabel('How it is sent'),
          for (final rail in const [Rail.cefts, Rail.slips, Rail.rtgs]) _railTile(context, rail),
        ],
        if (_kind == PaymentKind.otherBank && _payee != null)
          PickerField(
            key: const ValueKey('purpose-picker'),
            label: 'Purpose of payment',
            value: _purpose,
            onTap: () async {
              final v = await pickPurpose(context, _purpose);
              if (v != null) setState(() => _purpose = v);
            },
          ),
        const FieldLabel('When'),
        Wrap(
          spacing: S.sm,
          runSpacing: S.sm,
          children: [
            Choice('Now', selected: _date == null, onTap: () => setState(() => _date = null)),
            Choice(_date == null ? 'Later date' : formatDate(_date!), icon: LucideIcons.calendar, selected: _date != null, onTap: _pickDate),
          ],
        ),
        const FieldLabel('Repeat'),
        Wrap(
          spacing: S.sm,
          runSpacing: S.sm,
          children: [
            for (final f in Frequency.values)
              Choice(f.label, selected: _frequency == f, onTap: () => setState(() => _frequency = f)),
          ],
        ),
        LabeledField(label: 'Note (optional)', controller: _note, textInputAction: TextInputAction.done, hint: 'For your records'),
      ],
    );
  }

  Widget _railTile(BuildContext context, Rail rail) {
    final repo = context.repo;
    final blocked = rail == Rail.cefts && (_amount ?? 0) > 500000000;
    final q = repo.quote(PaymentRequest(
      requestId: '', kind: PaymentKind.otherBank, fromAccountId: _from!, toName: '', toDetail: '', amount: _amount ?? 0, rail: rail, date: _date));
    final selected = _rail == rail && !blocked;
    return Padding(
      padding: const EdgeInsets.only(bottom: S.sm),
      child: MergeSemantics(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          selected: selected,
          button: true,
          enabled: !blocked,
          child: Material(
            color: context.c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(R.md),
              side: BorderSide(color: selected ? context.c.primary : context.c.line, width: selected ? 2 : 1),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(R.md),
              onTap: blocked ? null : () => setState(() => _rail = rail),
              child: Padding(
                padding: const EdgeInsets.all(S.md),
                child: Row(
                  children: [
                    Icon(selected ? LucideIcons.circleDot : LucideIcons.circle, size: 20, color: selected ? context.c.primary : context.c.muted),
                    const SizedBox(width: S.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: S.sm,
                            children: [
                              Text(rail.label, style: context.text.titleSmall),
                              Text('Fee ${formatMoney(q.fee)}', style: context.text.labelMedium!.num),
                            ],
                          ),
                          Text(blocked ? 'Up to LKR 5,000,000.00 only' : q.arrival, style: context.text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
