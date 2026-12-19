import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import 'limits.dart';

class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final app = context.app;
    return PageFrame(
      title: 'Security',
      children: [
        const SectionHeader('Sign-in'),
        RowGroup(children: [
          SwitchListTile.adaptive(
            title: Text('Sign in with Face ID', style: context.text.titleSmall),
            subtitle: Text('Simulated in this demo', style: context.text.bodySmall),
            value: app.biometric,
            onChanged: app.setBiometric,
          ),
          AppRow(title: 'Change password', leading: const IconBadge(LucideIcons.keyRound, size: 40), chevron: true, onTap: () => push(context, const PasswordPage())),
          AppRow(title: 'Transaction limits', leading: const IconBadge(LucideIcons.gauge, size: 40), chevron: true, onTap: () => push(context, const LimitsPage())),
        ]),
        const SectionHeader('Your devices'),
        RowGroup(children: [
          for (final Device d in repo.devices)
            AppRow(
              title: d.name,
              subtitle: d.current ? 'This device' : 'Last used ${formatDate(d.lastUsed)}',
              leading: IconBadge(d.name.contains('Chrome') ? LucideIcons.monitor : LucideIcons.smartphone, size: 40),
              trailing: d.current
                  ? null
                  : TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: () async {
                        final yes = await confirmSheet(context,
                            title: 'Remove ${d.name}?', message: 'It will be signed out and must be registered again.', confirmLabel: 'Remove device', destructive: true);
                        if (!yes) return;
                        await repo.removeDevice(d.id);
                        if (context.mounted) toast(context, '${d.name} removed.');
                      },
                      child: Text('Remove', semanticsLabel: 'Remove ${d.name}', style: context.text.labelMedium!.tint(context.c.error)),
                    ),
            ),
        ]),
        const SizedBox(height: S.lg),
        const Notice('For your safety you are signed out after five minutes without use. You will be warned first.', icon: LucideIcons.timer),
      ],
    );
  }
}

class PasswordPage extends StatefulWidget {
  const PasswordPage({super.key});
  @override
  State<PasswordPage> createState() => _PasswordPageState();
}

class _PasswordPageState extends State<PasswordPage> {
  final _current = TextEditingController(), _next = TextEditingController(), _confirm = TextEditingController();
  bool _busy = false, _show = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_next.text != _confirm.text) {
      setState(() => _error = 'The two new passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.repo.changePassword(_current.text, _next.text);
      if (!mounted) return;
      TextInput.finishAutofillContext();
      toast(context, 'Password changed.');
      Navigator.pop(context);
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
  Widget build(BuildContext context) => PageFrame(
        title: 'Change password',
        subtitle: 'At least 8 characters, with a letter and a number.',
        footer: AppButton('Save new password', busy: _busy, onPressed: _save),
        children: [
          AutofillGroup(
            child: Column(
              children: [
                LabeledField(label: 'Current password', controller: _current, obscure: !_show, autofillHints: const [AutofillHints.password]),
                LabeledField(label: 'New password', controller: _next, obscure: !_show, autofillHints: const [AutofillHints.newPassword]),
                LabeledField(label: 'New password again', controller: _confirm, obscure: !_show, autofillHints: const [AutofillHints.newPassword]),
              ],
            ),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text('Show passwords', style: context.text.titleSmall),
            value: _show,
            onChanged: (v) => setState(() => _show = v),
          ),
          if (_error != null) ErrorText(_error!),
        ],
      );
}
