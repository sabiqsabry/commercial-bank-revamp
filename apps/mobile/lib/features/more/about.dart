import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'About',
        children: [
          const SizedBox(height: S.lg),
          const Center(child: BankLogo(width: 240)),
          const SizedBox(height: S.xl),
          AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Unofficial redesign concept · demo data', style: context.text.titleSmall),
              const SizedBox(height: S.sm),
              Text(
                'This app was made as a design proposal. It is not made, approved or run by Commercial Bank of Ceylon PLC, '
                'and it is not connected to any bank. Every name, number and amount is made up.\n\n'
                'The Commercial Bank name and logo are trademarks of Commercial Bank of Ceylon PLC, shown only to present this concept.',
                style: context.text.bodyMedium,
              ),
            ]),
          ),
          const SizedBox(height: S.md),
          AppButton('Open-source licences', kind: ButtonKind.secondary, onPressed: () => showLicensePage(context: context, applicationName: 'ComBank Refresh concept')),
          const SizedBox(height: S.xl),
          Text('Version 1.0.0', textAlign: TextAlign.center, style: context.text.bodySmall),
          Text('Developed by novusian', textAlign: TextAlign.center, style: context.text.bodySmall),
        ],
      );
}
