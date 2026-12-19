import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/motion_widgets.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../pay/amount_field.dart';

const _labels = {
  PaymentKind.own: 'Between my accounts',
  PaymentKind.withinBank: 'To ComBank accounts',
  PaymentKind.otherBank: 'To other banks',
  PaymentKind.bill: 'Bill payments',
  PaymentKind.qr: 'QR payments',
};

class LimitsPage extends StatelessWidget {
  const LimitsPage({super.key});
  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    return PageFrame(
      title: 'Transaction limits',
      subtitle: 'The most you can send in a day. These are sample limits.',
      children: [
        const SizedBox(height: S.sm),
        for (final e in _labels.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: S.md),
            child: MergeSemantics(
              child: AppCard(
                onTap: () => push(context, _EditLimit(kind: e.key)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Expanded(child: Text(e.value, style: context.text.titleSmall)),
                      Icon(LucideIcons.pencil, size: 16, color: context.c.muted),
                    ]),
                    Text(formatMoney(repo.limits[e.key]!), style: context.text.titleLarge!.num),
                    const SizedBox(height: S.sm),
                    ProgressBar(
                      value: repo.limits[e.key] == 0 ? 1 : repo.usedToday(e.key) / repo.limits[e.key]!,
                      label: '${e.value} used today',
                    ),
                    const SizedBox(height: S.xs),
                    Text('${formatMoney(repo.usedToday(e.key))} used today', style: context.text.bodySmall!.num),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _EditLimit extends StatefulWidget {
  const _EditLimit({required this.kind});
  final PaymentKind kind;
  @override
  State<_EditLimit> createState() => _EditLimitState();
}

class _EditLimitState extends State<_EditLimit> {
  int? _amount;
  bool _init = false, _busy = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    if (!_init) {
      _init = true;
      _amount = repo.limits[widget.kind];
    }
    final max = repo.maxLimits[widget.kind]!;
    final over = (_amount ?? 0) > max;
    return PageFrame(
      title: _labels[widget.kind]!,
      footer: AppButton('Save limit', busy: _busy, onPressed: _amount == null || over || _amount == repo.limits[widget.kind]
          ? null
          : () async {
              setState(() => _busy = true);
              await repo.setLimit(widget.kind, _amount!);
              if (!context.mounted) return;
              toast(context, 'Limit saved.');
              Navigator.pop(context);
            }),
      children: [
        AmountField(label: 'Daily limit', amount: _amount, onChanged: (v) => setState(() => _amount = v), error: over ? 'Choose up to ${formatMoney(max)}.' : null),
        const SizedBox(height: S.sm),
        Text('The bank maximum in this demo is ${formatMoney(max)}. A live app would ask you to confirm a higher limit.', style: context.text.bodySmall),
      ],
    );
  }
}
