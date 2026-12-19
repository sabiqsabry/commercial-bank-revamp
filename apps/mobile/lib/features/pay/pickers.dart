import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';

IconData accountIcon(AccountType t) => switch (t) {
      AccountType.savings => LucideIcons.piggyBank,
      AccountType.current => LucideIcons.landmark,
      AccountType.fcy => LucideIcons.globe,
    };

/// "From" and "To account" selector. Only rupee accounts can fund payments.
class AccountPicker extends StatelessWidget {
  const AccountPicker({super.key, required this.label, required this.value, required this.onChanged, this.exclude});
  final String label;
  final String? value, exclude;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final account = value == null ? null : repo.account(value!);
    return PickerField(
      label: label,
      value: account == null ? null : '${account.name} ${maskNumber(account.number)}',
      caption: account == null ? null : 'Available ${formatMoney(account.available, currency: account.currency)}',
      onTap: () async {
        final picked = await pickFrom<Account>(
          context,
          title: label,
          items: repo.accounts.where((a) => a.currency == 'LKR' && a.id != exclude).toList(),
          label: (a) => '${a.name} ${maskNumber(a.number)}',
          caption: (a) => 'Available ${formatMoney(a.available)}',
          leading: (a) => IconBadge(accountIcon(a.type), size: 40),
          selected: account,
        );
        if (picked != null) onChanged(picked.id);
      },
    );
  }
}
