import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../state/app_state.dart';
import '../accounts/accounts_page.dart';
import '../accounts/statement_page.dart';
import '../deposits/deposits_page.dart';
import '../insights/insights_page.dart';
import '../shell/shell.dart';
import 'about.dart';
import 'help.dart';
import 'limits.dart';
import 'notifications.dart';
import 'profile.dart';
import 'security.dart';
import 'settings.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    if (!repo.isLoaded) return const SizedBox();
    Widget row(IconData icon, String title, Widget Function() page, {String? subtitle}) => AppRow(
          title: title,
          subtitle: subtitle,
          leading: IconBadge(icon, size: 40),
          chevron: true,
          onTap: () => push(context, page()),
        );
    return SafeArea(
      bottom: false,
      child: ListView(
        key: const ValueKey('more-scroll'),
        padding: EdgeInsets.fromLTRB(S.lg, S.lg, S.lg, navSpace(context)),
        children: [
          Centered(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(header: true, child: Text('More', style: context.text.headlineMedium)),
                const SizedBox(height: S.md),
                AppCard(
                  padding: EdgeInsets.zero,
                  child: AppRow(
                    title: repo.user.fullName,
                    subtitle: 'View profile',
                    leading: Avatar(repo.user.fullName.replaceFirst('Dilrukshi ', '')),
                    chevron: true,
                    onTap: () => push(context, const ProfilePage()),
                  ),
                ),
                const SectionHeader('Money'),
                RowGroup(children: [
                  row(LucideIcons.wallet, 'Accounts', () => const AccountsPage()),
                  row(LucideIcons.vault, 'Deposits and loans', () => const DepositsPage()),
                  row(LucideIcons.chartColumn, 'Insights', () => const InsightsPage()),
                  row(LucideIcons.fileText, 'Statements', () => const StatementPage()),
                ]),
                const SectionHeader('Settings'),
                RowGroup(children: [
                  row(LucideIcons.bell, 'Notifications', () => const NotificationsPage(),
                      subtitle: repo.unreadCount == 0 ? null : '${repo.unreadCount} unread'),
                  row(LucideIcons.shieldCheck, 'Security', () => const SecurityPage()),
                  row(LucideIcons.gauge, 'Transaction limits', () => const LimitsPage()),
                  row(LucideIcons.settings, 'Appearance and accessibility', () => const SettingsPage()),
                  row(LucideIcons.circleQuestionMark, 'Help', () => const HelpPage()),
                  row(LucideIcons.info, 'About', () => const AboutPage()),
                ]),
                const SizedBox(height: S.lg),
                AppButton('Sign out', kind: ButtonKind.secondary, icon: LucideIcons.logOut, onPressed: () => signOutWithConfirm(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> signOutWithConfirm(BuildContext context) async {
  final app = context.app;
  final navigator = Navigator.of(context);
  final yes = await confirmSheet(context, title: 'Sign out?', message: 'You will need to sign in again.', confirmLabel: 'Sign out');
  if (yes) {
    navigator.popUntil((r) => r.isFirst);
    app.signOut();
  }
}
