import 'package:flutter/material.dart';

import '../../design/motion.dart';
import '../../design/theme.dart';
import '../../state/app_state.dart';
import '../cards/cards_page.dart';
import '../home/home_page.dart';
import '../more/more_page.dart';
import '../pay/pay_hub.dart';
import 'dock.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: context.app.tab == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          // An open menu closes first; the tab only changes on the next Back.
          if (openOverlays.isNotEmpty) {
            openOverlays.last();
          } else {
            context.app.goTo(0);
          }
        },
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              Positioned.fill(
                child: IndexedStack(
                  index: context.app.tab,
                  children: [
                    for (final (i, page) in const [HomePage(), PayHub(), CardsPage(), MorePage()].indexed)
                      TickerMode(enabled: i == context.app.tab, child: page),
                  ],
                ),
              ),
              // Status bar scrim so scrolled content never runs under the clock.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.paddingOf(context).top,
                child: ColoredBox(color: context.c.bg),
              ),
              Positioned.fill(child: NavDock(tab: context.app.tab, onTab: context.app.goTo)),
            ],
          ),
        ),
      );
}

/// Bottom padding tab pages need so content clears the floating bar.
double navSpace(BuildContext context) => 68 + 24 + MediaQuery.paddingOf(context).bottom;
