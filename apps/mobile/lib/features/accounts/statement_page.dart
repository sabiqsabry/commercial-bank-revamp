import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/sheet.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';

class StatementPage extends StatefulWidget {
  const StatementPage({super.key, this.accountId});
  final String? accountId;
  @override
  State<StatementPage> createState() => _StatementPageState();
}

class _StatementPageState extends State<StatementPage> {
  late String? _account = widget.accountId;
  String? _period, _reference;
  String _format = 'PDF';
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    _account ??= repo.accounts.first.id;
    final account = repo.account(_account!);
    final now = toColombo(repo.now);
    final periods = [
      for (var i = 0; i < 6; i++)
        () {
          final d = DateTime(now.year, now.month - i);
          return '${monthName(d.month)} ${d.year}${i == 0 ? ' so far' : ''}';
        }(),
    ];
    _period ??= periods[1];
    if (_reference != null) {
      return PageFrame(
        title: 'Statement requested',
        footer: AppButton('Done', onPressed: () => Navigator.pop(context)),
        children: [
          const SizedBox(height: S.xl),
          const Center(child: SuccessMark()),
          const SizedBox(height: S.xl),
          AppCard(
            child: Column(children: [
              DetailLine('Reference', _reference!),
              DetailLine('Account', '${account.name} ${maskNumber(account.number)}'),
              DetailLine('Period', _period!),
              DetailLine('Format', _format),
            ]),
          ),
          const SizedBox(height: S.md),
          const Notice('This demo does not create a file. A live app would save it to your phone or send it to your email.'),
        ],
      );
    }
    return PageFrame(
      title: 'Request a statement',
      footer: AppButton('Request statement', busy: _busy, onPressed: () async {
        setState(() => _busy = true);
        final ref = await repo.requestStatement(accountId: _account!, period: _period!, format: _format);
        if (mounted) setState(() => _reference = ref);
      }),
      children: [
        PickerField(
          label: 'Account',
          value: '${account.name} ${maskNumber(account.number)}',
          onTap: () async {
            final v = await pickFrom<String>(context,
                title: 'Account',
                items: repo.accounts.map((a) => a.id).toList(),
                label: (id) => '${repo.account(id).name} ${maskNumber(repo.account(id).number)}',
                selected: _account);
            if (v != null) setState(() => _account = v);
          },
        ),
        PickerField(
          label: 'Period',
          value: _period,
          onTap: () async {
            final v = await pickFrom<String>(context, title: 'Period', items: periods, label: (p) => p, selected: _period);
            if (v != null) setState(() => _period = v);
          },
        ),
        const FieldLabel('File type'),
        Wrap(spacing: S.sm, children: [
          for (final f in const ['PDF', 'CSV'])
            Choice(f, icon: LucideIcons.fileText, selected: _format == f, onTap: () => setState(() => _format = f)),
        ]),
      ],
    );
  }
}
