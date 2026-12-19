import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import 'transfer_form.dart';

Future<String?> pickPurpose(BuildContext context, String? selected) => pickFrom<String>(context,
    title: 'Purpose of payment', items: context.repo.purposes, label: (p) => p, selected: selected);

Future<Payee?> pickPayee(BuildContext context, Payee? selected) =>
    showAppSheet<Payee>(context, title: 'Choose a payee', builder: (context) => _PayeeList(selected: selected));

class _PayeeList extends StatefulWidget {
  const _PayeeList({this.selected});
  final Payee? selected;
  @override
  State<_PayeeList> createState() => _PayeeListState();
}

class _PayeeListState extends State<_PayeeList> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final items = context.repo.payees
        .where((p) => '${p.name} ${p.nickname} ${p.bank}'.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppButton('Add a new payee', kind: ButtonKind.secondary, icon: LucideIcons.userPlus, onPressed: () async {
          final added = await addPayeeSheet(context);
          if (added != null && context.mounted) Navigator.pop(context, added);
        }),
        LabeledField(label: 'Search payees', onChanged: (v) => setState(() => _q = v)),
        const SizedBox(height: S.sm),
        for (final p in items)
          AppRow(
            title: p.name,
            subtitle: '${p.bank} · ${p.account}',
            leading: Avatar(p.name, size: 40),
            selected: p.id == widget.selected?.id,
            onTap: () => Navigator.pop(context, p),
          ),
        if (items.isEmpty) Padding(padding: const EdgeInsets.all(S.lg), child: Text('No payee matches that search.', style: context.text.bodySmall)),
      ],
    );
  }
}

Future<Payee?> addPayeeSheet(BuildContext context) =>
    showAppSheet<Payee>(context, title: 'New payee', builder: (_) => const _AddPayee());

class _AddPayee extends StatefulWidget {
  const _AddPayee();
  @override
  State<_AddPayee> createState() => _AddPayeeState();
}

class _AddPayeeState extends State<_AddPayee> {
  final _name = TextEditingController(), _nick = TextEditingController(), _account = TextEditingController();
  String _bank = 'Commercial Bank';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _nick.dispose();
    _account.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final p = await context.repo.addPayee(name: _name.text, nickname: _nick.text, bank: _bank, account: _account.text.trim());
      if (mounted) Navigator.pop(context, p);
    } on BankingException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LabeledField(key: const ValueKey('payee-name'), label: 'Account holder’s name', controller: _name, textInputAction: TextInputAction.next),
          PickerField(
            label: 'Bank',
            value: _bank,
            onTap: () async {
              final b = await pickFrom<String>(context, title: 'Bank', items: context.repo.banks, label: (b) => b, selected: _bank);
              if (b != null) setState(() => _bank = b);
            },
          ),
          LabeledField(
            key: const ValueKey('payee-account'),
            label: 'Account number',
            controller: _account,
            keyboardType: TextInputType.number,
            formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(16)],
          ),
          LabeledField(label: 'Nickname (optional)', controller: _nick, textInputAction: TextInputAction.done),
          if (_error != null) ErrorText(_error!),
          const SizedBox(height: S.xl),
          AppButton('Save payee', busy: _busy, onPressed: _save),
        ],
      );
}

class PayeesPage extends StatelessWidget {
  const PayeesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final payees = context.repo.payees;
    return PageFrame(
      title: 'Saved payees',
      footer: AppButton('Add a new payee', icon: LucideIcons.userPlus, onPressed: () async {
        final p = await addPayeeSheet(context);
        if (p != null && context.mounted) toast(context, '${p.name} saved.');
      }),
      children: [
        const SizedBox(height: S.sm),
        if (payees.isEmpty)
          const EmptyState(icon: LucideIcons.users, title: 'No saved payees', message: 'Save someone to pay them faster next time.')
        else
          RowGroup(children: [
            for (final p in payees)
              AppRow(
                title: p.name,
                subtitle: '${p.bank} · ${p.account}',
                leading: Avatar(p.name),
                chevron: true,
                onTap: () => push(context, TransferForm.send(payee: p)),
              ),
          ]),
      ],
    );
  }
}
