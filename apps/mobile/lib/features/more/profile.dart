import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../state/app_state.dart';
import 'more_page.dart';
import 'security.dart';
import 'settings.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final u = context.repo.user;
    return PageFrame(
      title: 'Profile',
      footer: AppButton('Sign out', kind: ButtonKind.secondary, icon: LucideIcons.logOut, onPressed: () => signOutWithConfirm(context)),
      children: [
        const SizedBox(height: S.md),
        Center(child: Avatar(u.fullName.replaceFirst('Dilrukshi ', ''), size: 88)),
        const SizedBox(height: S.md),
        Text(u.fullName, textAlign: TextAlign.center, style: context.text.titleLarge),
        const SizedBox(height: S.lg),
        AppCard(
          child: Column(children: [
            DetailLine('Mobile', u.mobile),
            DetailLine('Email', u.email),
            DetailLine('Last sign-in', formatDateTime(u.lastLogin)),
          ]),
        ),
        const SizedBox(height: S.sm),
        Text('To change your mobile number or email, visit a branch. Not available in this demo.', style: context.text.bodySmall),
        const SizedBox(height: S.lg),
        RowGroup(children: [
          AppRow(title: 'Security', leading: const IconBadge(LucideIcons.shieldCheck, size: 40), chevron: true, onTap: () => push(context, const SecurityPage())),
          AppRow(title: 'Appearance and accessibility', leading: const IconBadge(LucideIcons.settings, size: 40), chevron: true, onTap: () => push(context, const SettingsPage())),
        ]),
      ],
    );
  }
}
