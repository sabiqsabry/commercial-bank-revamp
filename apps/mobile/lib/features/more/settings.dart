import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../state/app_state.dart';
import 'about.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return PageFrame(
      title: 'Appearance and accessibility',
      children: [
        const SectionHeader('Theme'),
        Wrap(spacing: S.sm, runSpacing: S.sm, children: [
          for (final (mode, label, icon) in const [
            (ThemeMode.system, 'System', LucideIcons.smartphone),
            (ThemeMode.light, 'Light', LucideIcons.sun),
            (ThemeMode.dark, 'Dark', LucideIcons.moon),
          ])
            Choice(label, icon: icon, selected: app.themeMode == mode, onTap: () => app.setTheme(mode)),
        ]),
        const SectionHeader('Easier to read'),
        RowGroup(children: [
          SwitchListTile.adaptive(
            key: const ValueKey('simple-view'),
            title: Text('Larger text & simple view', style: context.text.titleSmall),
            subtitle: Text('Bigger text, bigger buttons and fewer things on the home screen', style: context.text.bodySmall),
            value: app.simpleView,
            onChanged: app.setSimpleView,
          ),
          SwitchListTile.adaptive(
            title: Text('Hide balances', style: context.text.titleSmall),
            value: app.balancesHidden,
            onChanged: (_) => app.toggleBalances(),
          ),
        ]),
        const SizedBox(height: S.sm),
        Text('Text also follows your phone’s text size, and motion follows Reduce Motion.', style: context.text.bodySmall),
        const SectionHeader('Language'),
        RowGroup(children: const [
          AppRow(title: 'English', selected: true),
          AppRow(title: 'සිංහල', subtitle: 'Sinhala is coming'),
          AppRow(title: 'தமிழ்', subtitle: 'Tamil is coming'),
        ]),
        const SizedBox(height: S.lg),
        RowGroup(children: [
          AppRow(title: 'About', leading: const IconBadge(LucideIcons.info, size: 40), chevron: true, onTap: () => push(context, const AboutPage())),
        ]),
        const SizedBox(height: S.lg),
        Text('Developed by novusian', textAlign: TextAlign.center, style: context.text.labelSmall),
      ],
    );
  }
}
