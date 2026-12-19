import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _faqs = [
    ('I cannot sign in', 'In this demo use the username demo, the password demo1234 and the code 123456.'),
    ('I did not get my code', 'Wait for the timer, then choose Resend code. In this demo no message is sent; the code is 123456.'),
    ('My card is lost or stolen', 'Open Cards, choose the card and select Block. To pause it while you look, use Freeze.'),
    ('How long does a transfer take?', 'Within ComBank and CEFTS arrive in seconds. SLIPS arrives the next working day. RTGS arrives the same working day if sent early.'),
    ('What are the fees?', 'The fee is shown before you confirm. The amounts in this concept are illustrative; check the bank’s current tariff.'),
    ('How do I try the unknown-result screen?', 'Demo only: type “timeout” as the note on a transfer.'),
    ('Is this the bank’s app?', 'No. It is an unofficial redesign concept with made-up data. It is not connected to any bank.'),
  ];

  @override
  Widget build(BuildContext context) => PageFrame(
        title: 'Help',
        children: [
          const SizedBox(height: S.sm),
          RowGroup(children: [
            for (final (q, a) in _faqs)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  title: Text(q, style: context.text.titleSmall),
                  iconColor: context.c.primary,
                  childrenPadding: const EdgeInsets.fromLTRB(S.lg, 0, S.lg, S.md),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [Text(a, style: context.text.bodyMedium)],
                ),
              ),
          ]),
          const SizedBox(height: S.lg),
          const ConceptLabel(),
        ],
      );
}
