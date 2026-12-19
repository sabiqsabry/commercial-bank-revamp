import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/motion_widgets.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../pay/amount_field.dart';
import '../pay/pickers.dart';

class DepositsPage extends StatefulWidget {
  const DepositsPage({super.key});
  @override
  State<DepositsPage> createState() => _DepositsPageState();
}

class _DepositsPageState extends State<DepositsPage> {
  bool _loans = false;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    return PageFrame(
      title: 'Deposits and loans',
      footer: _loans ? null : AppButton('Open a fixed deposit', icon: LucideIcons.plus, onPressed: () => push(context, const OpenDepositPage())),
      children: [
        const SizedBox(height: S.sm),
        Wrap(spacing: S.sm, children: [
          Choice('Fixed deposits', selected: !_loans, onTap: () => setState(() => _loans = false)),
          Choice('Loans', selected: _loans, onTap: () => setState(() => _loans = true)),
        ]),
        const SizedBox(height: S.lg),
        if (!_loans)
          for (final d in repo.fixedDeposits) _deposit(context, d)
        else
          for (final l in repo.loans)
            AppCard(
              padding: EdgeInsets.zero,
              child: AppRow(
                title: l.label,
                subtitle: 'Next ${formatMoney(l.instalment)} on ${formatDate(l.nextDue)}',
                leading: const IconBadge(LucideIcons.handCoins),
                value: formatMoney(l.outstanding),
                valueCaption: 'still owed',
                chevron: true,
                onTap: () => push(context, LoanPage(loanId: l.id)),
              ),
            ),
      ],
    );
  }

  Widget _deposit(BuildContext context, FixedDeposit d) {
    final now = context.repo.now;
    final total = d.matures.difference(d.opened).inDays;
    final done = now.difference(d.opened).inDays.clamp(0, total);
    final months = (total / 30.4).round();
    final value = d.principal + (d.principal * d.rate * months / 1200).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: S.md),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(d.label, style: context.text.titleMedium),
            const SizedBox(height: S.md),
            Wrap(
              spacing: S.xl,
              runSpacing: S.md,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                RingGauge(
                  value: total == 0 ? 1 : done / total,
                  size: 104,
                  label: 'Term completed',
                  center: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${daysUntil(d.matures, now).clamp(0, 100000)}', style: context.text.titleLarge!.num),
                    Text('days left', style: context.text.labelSmall),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Deposited', style: context.text.bodySmall),
                  Text(formatMoney(d.principal), style: context.text.titleMedium!.num),
                  const SizedBox(height: S.sm),
                  Text('At maturity, before tax', style: context.text.bodySmall),
                  Text(formatMoney(value), style: context.text.titleMedium!.num),
                ]),
              ],
            ),
            const Divider(height: S.xl),
            DetailLine('Rate', '${d.rate.toStringAsFixed(2)}% a year'),
            DetailLine('Opened', formatDate(d.opened)),
            DetailLine('Matures', formatDate(d.matures)),
            DetailLine('Interest paid', d.interest),
          ],
        ),
      ),
    );
  }
}

class OpenDepositPage extends StatefulWidget {
  const OpenDepositPage({super.key});
  @override
  State<OpenDepositPage> createState() => _OpenDepositPageState();
}

class _OpenDepositPageState extends State<OpenDepositPage> {
  int _months = 12;
  int? _amount = 10000000;
  String? _from, _reference, _error;
  bool _busy = false;

  Future<void> _open() async {
    final repo = context.repo;
    final from = repo.account(_from!);
    final yes = await confirmSheet(
      context,
      title: 'Open this deposit?',
      message: '${formatMoney(_amount!)} moves from ${from.name} for $_months months at ${repo.fdRate(_months).toStringAsFixed(2)}% a year. '
          'Taking it out early usually earns less interest.',
      confirmLabel: 'Open deposit of ${formatMoney(_amount!)}',
    );
    if (!yes || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ref = await repo.openFixedDeposit(fromAccountId: _from!, principal: _amount!, months: _months);
      if (mounted) setState(() => _reference = ref);
    } on BankingException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    _from ??= repo.accounts.firstWhere((a) => a.type == AccountType.current).id;
    final amount = _amount ?? 0;
    final matures = addMonths(repo.now, _months);
    final value = repo.fdMaturityValue(amount, _months);
    if (_reference != null) {
      return PageFrame(
        title: 'Deposit opened',
        footer: AppButton('Done', onPressed: () => Navigator.pop(context)),
        children: [
          const SizedBox(height: S.xl),
          const Center(child: SuccessMark()),
          const SizedBox(height: S.xl),
          AppCard(
            child: Column(children: [
              DetailLine('Reference', _reference!),
              DetailLine('Amount', formatMoney(amount)),
              DetailLine('Term', '$_months months'),
              DetailLine('Matures', formatDate(matures)),
              DetailLine('At maturity, before tax', formatMoney(value)),
            ]),
          ),
        ],
      );
    }
    final below = amount < repo.fdMinimum(_months);
    final short = amount > repo.account(_from!).available;
    final error = _error ??
        (_amount == null
            ? null
            : below
                ? 'The minimum for this term is ${formatMoney(repo.fdMinimum(_months))}.'
                : short
                    ? 'Not enough money in this account.'
                    : null);
    return PageFrame(
      title: 'Open a fixed deposit',
      footer: AppButton('Review deposit', busy: _busy, onPressed: _amount != null && error == null ? _open : null),
      children: [
        AccountPicker(label: 'From', value: _from, onChanged: (v) => setState(() {
              _from = v;
              _error = null;
            })),
        AmountField(amount: _amount, error: error, onChanged: (v) => setState(() {
              _amount = v;
              _error = null;
            })),
        const FieldLabel('Term'),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          for (final m in const [1, 3, 6, 12, 24])
            Choice('$m ${m == 1 ? 'month' : 'months'}', selected: _months == m, onTap: () => setState(() {
                  _months = m;
                  _error = null;
                })),
        ]),
        const SizedBox(height: S.lg),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('At maturity, before tax', style: context.text.bodySmall),
              RollingText(formatMoney(value), style: context.text.headlineMedium),
              const Divider(height: S.xl),
              DetailLine('Rate', '${repo.fdRate(_months).toStringAsFixed(2)}% a year'),
              DetailLine('Interest earned', formatMoney(value - amount)),
              DetailLine('Matures', formatDate(matures)),
            ],
          ),
        ),
        const SizedBox(height: S.sm),
        Text('Sample rates for this concept, not the bank’s published rates.', style: context.text.bodySmall),
      ],
    );
  }
}

class LoanPage extends StatefulWidget {
  const LoanPage({super.key, required this.loanId});
  final String loanId;
  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> {
  int _shown = 6;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final l = repo.loans.firstWhere((x) => x.id == widget.loanId);
    final rows = repo.loanSchedule(l.id);
    return PageFrame(
      title: l.label,
      children: [
        const SizedBox(height: S.sm),
        AppCard(
          child: Column(
            children: [
              RingGauge(
                value: (l.principal - l.outstanding) / l.principal,
                size: 148,
                color: context.c.accent,
                label: 'Loan repaid',
                center: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${((l.principal - l.outstanding) * 100 / l.principal).round()}%', style: context.text.headlineMedium!.num),
                  Text('repaid', style: context.text.labelSmall),
                ]),
              ),
              const SizedBox(height: S.lg),
              DetailLine('Still owed', formatMoney(l.outstanding), strong: true),
              DetailLine('Borrowed', formatMoney(l.principal)),
              DetailLine('Monthly instalment', formatMoney(l.instalment)),
              DetailLine('Next payment', formatDate(l.nextDue)),
              DetailLine('Rate', '${l.rate.toStringAsFixed(2)}% a year'),
              DetailLine('Instalments paid', '${l.paid} of ${l.term}'),
            ],
          ),
        ),
        const SectionHeader('Repayment schedule'),
        Text('Estimated from the current balance and rate.', style: context.text.bodySmall),
        const SizedBox(height: S.sm),
        RowGroup(children: [
          for (final r in rows.take(_shown))
            AppRow(
              title: formatDate(r.date),
              subtitle: 'Instalment ${r.number}\nInterest ${formatMoney(r.interest)}',
              value: formatMoney(r.payment),
              valueCaption: 'then ${formatMoney(r.balance)}',
            ),
        ]),
        if (rows.length > _shown)
          Padding(
            padding: const EdgeInsets.only(top: S.md),
            child: AppButton('Show more', kind: ButtonKind.secondary, onPressed: () => setState(() => _shown += 12)),
          ),
      ],
    );
  }
}
