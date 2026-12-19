import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/motion_widgets.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../accounts/accounts_page.dart';
import '../accounts/txn_row.dart';
import '../deposits/deposits_page.dart';
import '../insights/insights_page.dart';
import '../more/notifications.dart';
import '../more/profile.dart';
import '../pay/bills.dart';
import '../pay/pickers.dart';
import '../pay/qr_page.dart';
import '../pay/scheduled_page.dart';
import '../pay/transfer_form.dart';
import '../shell/shell.dart';

/// What do I have, what can I do, what just happened.
class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Object? _error;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!context.repo.isLoaded && !_loading && _error == null) _load();
  }

  Future<void> _load() async {
    _loading = true;
    try {
      await context.repo.load();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
    _loading = false;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final repo = context.repo;
    final padding = EdgeInsets.fromLTRB(S.lg, S.md, S.lg, navSpace(context));
    if (_error != null) {
      return Center(
        child: EmptyState(
          icon: LucideIcons.wifiOff,
          title: 'We could not load your accounts',
          message: 'Nothing has been changed. Try again.',
          action: 'Try again',
          onAction: () => setState(() {
            _error = null;
            _load();
          }),
        ),
      );
    }
    if (!repo.isLoaded) {
      return SafeArea(
        child: Semantics(
          label: 'Loading your accounts',
          child: ListView(padding: padding, children: const [
            Skeleton(height: 48, width: 200),
            SizedBox(height: S.lg),
            Skeleton(height: 180, radius: R.lg),
            SizedBox(height: S.lg),
            Skeleton(height: 84),
            SizedBox(height: S.xl),
            Skeleton(height: 220),
          ]),
        ),
      );
    }

    final play = !app.homeEntrancePlayed;
    // Mark after this frame so all sections of the first build animate.
    if (play) WidgetsBinding.instance.addPostFrameCallback((_) => app.homeEntrancePlayed = true);

    final hour = toColombo(repo.now).hour;
    final greeting = hour < 12 ? 'Good morning' : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final recent = repo.transactions().take(app.simpleView ? 3 : 4).toList();

    final sections = <Widget>[
      _Header(greeting: greeting),
      const Padding(padding: EdgeInsets.only(top: S.lg), child: _Hero()),
      Padding(padding: const EdgeInsets.only(top: S.lg), child: _QuickActions(big: app.simpleView)),
      _accounts(context),
      if (!app.simpleView) _upcoming(context),
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionHeader('Recent activity', action: 'See all', onAction: () => Navigator.push(context, accountRoute(repo.accounts.first.id))),
        RowGroup(children: [for (final t in recent) TxnRow(t, hideAmount: app.balancesHidden)]),
      ]),
      if (!app.simpleView) ...[_more(context), _rates(context)],
    ];

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        key: const ValueKey('home-scroll'),
        padding: padding,
        child: Centered(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final (i, s) in sections.indexed) Entrance(index: i, play: play, child: s)],
          ),
        ),
      ),
    );
  }

  Widget _accounts(BuildContext context) {
    final repo = context.repo;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader('Accounts', action: 'See all', onAction: () => push(context, const AccountsPage())),
      RowGroup(children: [
        for (final a in repo.accounts)
          Stack(children: [
            // The row's surface grows into the account header.
            Positioned.fill(child: AccountHero(tag: 'home-account-${a.id}', color: context.c.surface, radius: 0, fromRow: true)),
            Material(
              type: MaterialType.transparency,
              child: AppRow(
                title: a.name,
                subtitle: maskNumber(a.number),
                leading: IconBadge(accountIcon(a.type), size: 40),
                value: balanceText(context, a.available, a.currency),
                chevron: true,
                onTap: () => Navigator.push(context, accountRoute(a.id, heroTag: 'home-account-${a.id}')),
              ),
            ),
          ]),
      ]),
    ]);
  }

  Widget _upcoming(BuildContext context) {
    final repo = context.repo;
    final items = <(DateTime, Widget)>[
      for (final b in repo.savedBillers.where((b) => b.due > 0 && b.dueDate != null))
        (
          b.dueDate!,
          AppRow(
            title: b.nickname,
            subtitle: dueLabel(b, repo.now),
            leading: IconBadge(billerIcon(repo.biller(b.billerId).category), size: 40),
            value: formatMoney(b.due),
            onTap: () => push(context, BillForm(biller: repo.biller(b.billerId), saved: b)),
          ),
        ),
      for (final s in repo.scheduled)
        (
          s.next,
          AppRow(
            title: s.title,
            subtitle: 'Scheduled · ${formatShortDate(s.next)}',
            leading: const IconBadge(LucideIcons.repeat, size: 40),
            value: formatMoney(s.amount),
            onTap: () => push(context, const ScheduledPage()),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SectionHeader('Coming up', action: 'Bills', onAction: () => push(context, const BillsPage())),
      if (items.isEmpty)
        const AppCard(child: Text('Nothing due soon.'))
      else
        RowGroup(children: [for (final i in items.take(3)) i.$2]),
    ]);
  }

  Widget _more(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SectionHeader('Plan ahead'),
        RowGroup(children: [
          AppRow(
            title: 'Insights',
            subtitle: 'Where your money goes',
            leading: const IconBadge(LucideIcons.chartColumn, size: 40),
            chevron: true,
            onTap: () => push(context, const InsightsPage()),
          ),
          AppRow(
            title: 'Deposits and loans',
            subtitle: 'Fixed deposits, repayments',
            leading: const IconBadge(LucideIcons.vault, size: 40),
            chevron: true,
            onTap: () => push(context, const DepositsPage()),
          ),
        ]),
      ]);

  Widget _rates(BuildContext context) {
    final num = context.text.bodyMedium!.num;
    TableRow row(List<String> cells, {TextStyle? style}) => TableRow(children: [
          for (final (i, c) in cells.indexed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: S.sm),
              child: Text(c, textAlign: i == 0 ? TextAlign.left : TextAlign.right, style: style ?? num),
            ),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SectionHeader('Exchange rates'),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Table(children: [
            row(['Currency', 'Buy (LKR)', 'Sell (LKR)'], style: context.text.labelSmall),
            for (final Rate r in context.repo.rates) row([r.code, r.buy.toStringAsFixed(2), r.sell.toStringAsFixed(2)]),
          ]),
          const SizedBox(height: S.xs),
          Text('Sample rates, as of ${formatDate(context.repo.now)}.', style: context.text.bodySmall),
        ]),
      ),
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.greeting});
  final String greeting;
  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Profile',
          excludeSemantics: true,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => push(context, const ProfilePage()),
            child: Avatar(repo.user.fullName.replaceFirst('Dilrukshi ', ''), size: 48),
          ),
        ),
        const SizedBox(width: S.md),
        Expanded(
          child: Semantics(
            header: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(greeting, style: context.text.bodySmall),
                Text(repo.user.firstName, style: context.text.titleLarge),
              ],
            ),
          ),
        ),
        CircleIconButton(
          icon: LucideIcons.bell,
          label: repo.unreadCount == 0 ? 'Notifications' : 'Notifications, ${repo.unreadCount} unread',
          badge: repo.unreadCount > 0,
          onPressed: () => push(context, const NotificationsPage()),
        ),
      ],
    );
  }
}

/// The one navy surface on the screen. The slant and green edge echo the logo's
/// shape without redrawing it.
class _Hero extends StatelessWidget {
  const _Hero();
  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final app = context.app;
    final on = context.c.onNavy;
    final rupee = repo.accounts.where((a) => a.currency == 'LKR');
    final total = rupee.fold<int>(0, (s, a) => s + a.available);
    final foreign = repo.accounts.where((a) => a.currency != 'LKR');
    return ClipRRect(
      borderRadius: BorderRadius.circular(R.lg),
      child: CustomPaint(
        painter: _Slant(context.c.navy, context.c.accent),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(S.xl, S.lg, S.md, S.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(child: Text('Available in rupees', style: context.text.labelMedium!.tint(on.withValues(alpha: .85)))),
                CircleIconButton(
                  key: const ValueKey('hide-balance'),
                  icon: app.balancesHidden ? LucideIcons.eyeOff : LucideIcons.eye,
                  label: app.balancesHidden ? 'Show balances' : 'Hide balances',
                  color: on,
                  background: Colors.white12,
                  onPressed: app.toggleBalances,
                ),
              ]),
              // Balances are never counted up.
              Padding(
                padding: const EdgeInsets.only(right: S.md),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 130),
                    child: Text(
                      balanceText(context, total, 'LKR'),
                      key: ValueKey('total-${app.balancesHidden}'),
                      style: context.text.displaySmall!.num.tint(on),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: S.sm),
              for (final a in foreign)
                Text('Plus ${balanceText(context, a.available, a.currency)} in ${a.name}', style: context.text.bodySmall!.num.tint(on.withValues(alpha: .85))),
              Text('As of ${formatTime(repo.now)} today', style: context.text.bodySmall!.tint(on.withValues(alpha: .85))),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slant extends CustomPainter {
  _Slant(this.navy, this.green);
  final Color navy, green;
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = navy);
    Path slant(double x) => Path()
      ..moveTo(s.width, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(x, s.height)
      ..lineTo(x + s.height * .28, 0)
      ..close();
    canvas.drawPath(slant(s.width * .62), Paint()..color = Colors.white.withValues(alpha: .04));
    canvas.drawRect(Rect.fromLTWH(0, s.height - 4, s.width, 4), Paint()..color = green);
  }

  @override
  bool shouldRepaint(_Slant old) => old.navy != navy;
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.big});
  final bool big;

  @override
  Widget build(BuildContext context) {
    final actions = <(IconData, String, VoidCallback)>[
      (LucideIcons.send, 'Send', () => push(context, const TransferForm.send())),
      (LucideIcons.arrowLeftRight, 'Transfer', () => push(context, const TransferForm.own())),
      (LucideIcons.receiptText, 'Pay bill', () => push(context, const BillsPage())),
      (LucideIcons.qrCode, 'Scan QR', () => push(context, const QrPage())),
    ];
    Widget tile((IconData, String, VoidCallback) a) => PressFlash(
          label: a.$2,
          onTap: a.$3,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: big ? S.lg : S.sm, horizontal: 2),
            decoration: big
                ? BoxDecoration(color: context.c.surface, borderRadius: BorderRadius.circular(R.lg), border: Border.all(color: context.c.line))
                : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconBadge(a.$1, size: big ? 60 : 56, background: big ? context.c.primarySoft : context.c.surface),
                const SizedBox(height: S.sm),
                Text(a.$2, textAlign: TextAlign.center, style: big ? context.text.titleSmall : context.text.labelMedium),
              ],
            ),
          ),
        );
    final two = big || context.textScale > 1.3;
    if (two) {
      return Column(
        children: [
          for (var r = 0; r < 2; r++)
            Padding(
              padding: const EdgeInsets.only(bottom: S.sm),
              child: IntrinsicHeight(
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: tile(actions[r * 2])),
                  const SizedBox(width: S.sm),
                  Expanded(child: tile(actions[r * 2 + 1])),
                ]),
              ),
            ),
        ],
      );
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final a in actions) Expanded(child: tile(a))]);
  }
}
