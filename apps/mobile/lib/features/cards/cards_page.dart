import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/motion.dart';
import '../../design/motion_widgets.dart';
import '../../design/routes.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../accounts/txn_row.dart';
import '../auth/sign_in.dart';
import '../pay/card_payment.dart';
import '../shell/shell.dart';
import 'card_art.dart';

enum CardStatus { active, frozen }

class CardsPage extends StatefulWidget {
  const CardsPage({super.key});
  @override
  State<CardsPage> createState() => _CardsPageState();
}

class _CardsPageState extends State<CardsPage> {
  PageController? _page;
  double _fraction = 0;
  int _index = 0;
  String? _revealed;
  bool _busy = false;

  @override
  void dispose() {
    _page?.dispose();
    super.dispose();
  }

  Future<void> _guard(Future<void> Function() action, String done) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) toast(context, done);
    } on BankingException catch (e) {
      if (mounted) toast(context, e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    if (!repo.isLoaded) return const SizedBox();
    final cards = repo.cards;
    final card = cards[_index];
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = math.min(box.maxWidth, 480.0);
          final fraction = width * .86 / box.maxWidth;
          if (_page == null || (fraction - _fraction).abs() > .001) {
            final old = _page;
            _fraction = fraction;
            _page = PageController(viewportFraction: fraction, initialPage: _index);
            if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
          }
          final height = width * .86 / 1.586 + 8;
          return ListView(
            padding: EdgeInsets.only(top: S.lg, bottom: navSpace(context)),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: S.lg),
                child: Centered(
                  child: SizedBox(width: double.infinity, child: Semantics(header: true, child: Text('Cards', style: context.text.headlineMedium))),
                ),
              ),
              const SizedBox(height: S.md),
              SizedBox(
                height: height,
                child: PageView.builder(
                  controller: _page,
                  itemCount: cards.length,
                  physics: const _Snap(),
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _revealed = null;
                  }),
                  itemBuilder: (context, i) => AnimatedBuilder(
                    animation: _page!,
                    builder: (context, child) {
                      // B-D1: the art tilts as it arrives and follows the finger.
                      final off = _page!.hasClients && _page!.position.haveDimensions ? (_page!.page! - i) : (_index - i).toDouble();
                      return Transform.rotate(angle: context.reduceMotion ? 0 : off.clamp(-1, 1) * -.16, child: child);
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: MergeSemantics(
                        child: Semantics(
                          button: true,
                          hint: 'Card payments',
                          child: GestureDetector(
                            onTap: () => Navigator.push(context, _cardRoute(cards[i].id)),
                            child: Center(
                              child: PressScale(
                                scale: .98,
                                down: const Duration(milliseconds: 120),
                                child: _cardHero(context, cards[i].id, CardArt(cards[i], number: i == _index ? _revealed : null)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < cards.length; i++)
                    Semantics(
                      button: true,
                      selected: i == _index,
                      label: 'Show ${cards[i].label}',
                      excludeSemantics: true,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context.reduceMotion
                            ? _page!.jumpToPage(i)
                            : _page!.animateToPage(i, duration: Dur.carousel, curve: Curvez.move),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: AnimatedContainer(
                              duration: context.motion(const Duration(milliseconds: 240)),
                              width: i == _index ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i == _index ? context.c.primary : context.c.muted,
                                borderRadius: BorderRadius.circular(R.pill),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: S.lg),
                child: Centered(child: _controls(context, card)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _controls(BuildContext context, BankCard card) {
    final repo = context.repo;
    final account = card.accountId == null ? null : repo.account(card.accountId!);
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
          child: PressFlash(
            label: label,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: S.sm),
              child: Column(children: [
                IconBadge(icon, size: 52, background: context.c.surface),
                const SizedBox(height: S.xs),
                Text(label, textAlign: TextAlign.center, style: context.text.labelSmall!.tint(context.c.ink)),
              ]),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: card.blocked
              ? const Notice('This card is blocked. A replacement must be requested from the bank.', icon: LucideIcons.ban)
              : StatusPopover<CardStatus>(
                  semanticLabel: 'Card status',
                  options: CardStatus.values,
                  selected: card.frozen ? CardStatus.frozen : CardStatus.active,
                  label: (s) => s == CardStatus.active ? 'Active' : 'Frozen',
                  icon: (s) => s == CardStatus.active ? LucideIcons.circleCheck : LucideIcons.snowflake,
                  onSelected: (s) => _guard(() => repo.setCardFrozen(card.id, s == CardStatus.frozen),
                      s == CardStatus.frozen ? 'Card frozen. New payments will be declined.' : 'Card is active again.'),
                ),
        ),
        const SizedBox(height: S.sm),
        if (!card.blocked)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            action(
              card.frozen ? LucideIcons.sun : LucideIcons.snowflake,
              card.frozen ? 'Unfreeze' : 'Freeze',
              () {
                if (_busy) return;
                _guard(() => repo.setCardFrozen(card.id, !card.frozen),
                    card.frozen ? 'Card is active again.' : 'Card frozen. New payments will be declined.');
              },
            ),
            action(LucideIcons.gauge, 'Limits', () => _limits(card)),
            action(_revealed == null ? LucideIcons.eye : LucideIcons.eyeOff, _revealed == null ? 'Details' : 'Hide', () => _reveal(card)),
            action(LucideIcons.ban, 'Block', () => _block(card)),
          ]),
        if (_revealed != null)
          Padding(
            padding: const EdgeInsets.only(bottom: S.sm),
            child: AppCard(
              child: Column(children: [
                DetailLine('Card number', _revealed!),
                DetailLine('Expires', card.expiry),
                const DetailLine('CVV', '000'),
                Text('Demo details. Not a real card.', style: context.text.bodySmall),
              ]),
            ),
          ),
        const SizedBox(height: S.sm),
        AppCard(
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: S.xl,
                runSpacing: S.lg,
                children: [
                  RingGauge(
                    key: ValueKey(card.id),
                    value: card.isCredit
                        ? card.outstanding / card.creditLimit
                        : (card.dailyLimit == 0 ? 1 : card.spentToday / card.dailyLimit),
                    label: card.isCredit ? 'Credit used' : 'Daily limit used',
                    center: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(
                        '${((card.isCredit ? card.outstanding / card.creditLimit : (card.dailyLimit == 0 ? 1 : card.spentToday / card.dailyLimit)) * 100).round()}%',
                        style: context.text.titleLarge!.num,
                      ),
                      Text('used', style: context.text.labelSmall),
                    ]),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(card.isCredit ? 'Owed now' : 'Spent today', style: context.text.bodySmall),
                      Text(formatMoney(card.isCredit ? card.outstanding : card.spentToday), style: context.text.titleMedium!.num),
                      const SizedBox(height: S.md),
                      Text(card.isCredit ? 'Credit limit' : 'Daily limit', style: context.text.bodySmall),
                      Text(formatMoney(card.isCredit ? card.creditLimit : card.dailyLimit), style: context.text.titleMedium!.num),
                    ],
                  ),
                ],
              ),
              if (card.isCredit) ...[
                const Divider(height: S.xl),
                DetailLine('Available credit', formatMoney(card.creditLimit - card.outstanding)),
                DetailLine('Minimum due', formatMoney(card.minimumDue)),
                if (card.dueDate != null) DetailLine('Due date', formatDate(card.dueDate!)),
                const SizedBox(height: S.sm),
                AppButton('Pay this card', onPressed: card.outstanding > 0 ? () => push(context, const CardPaymentPage()) : null),
              ] else if (account != null) ...[
                const Divider(height: S.xl),
                DetailLine('Linked account', '${account.name} ${maskNumber(account.number)}'),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _reveal(BankCard card) async {
    if (_revealed != null) {
      setState(() => _revealed = null);
      return;
    }
    final ok = await showAppSheet<bool>(context, title: 'Show card details', builder: (_) => const BiometricPrompt(action: 'Show details'));
    if (ok == true && mounted) setState(() => _revealed = '4000 0000 0000 ${card.last4}');
  }

  Future<void> _limits(BankCard card) async {
    await showAppSheet<void>(context, title: 'Daily card limit', builder: (_) => _LimitSheet(card: card));
  }

  Future<void> _block(BankCard card) async {
    final yes = await confirmSheet(
      context,
      title: 'Block this card?',
      message: 'Use this if the card is lost or stolen. Blocking card ending ${card.last4} is permanent. To pause it for now, freeze it instead.',
      confirmLabel: 'Block card permanently',
      destructive: true,
    );
    if (yes && mounted) {
      setState(() => _revealed = null);
      await _guard(() => context.repo.blockCard(card.id), 'Card blocked.');
    }
  }
}

class _LimitSheet extends StatefulWidget {
  const _LimitSheet({required this.card});
  final BankCard card;
  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late double _value = widget.card.dailyLimit == 0 ? 10000000 : widget.card.dailyLimit.toDouble().clamp(0, 50000000);
  bool _busy = false;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: RollingText(formatMoney(_value.round()), style: context.text.headlineMedium)),
          Slider(
            value: _value,
            max: 50000000,
            divisions: 100,
            label: formatMoney(_value.round()),
            semanticFormatterCallback: (v) => formatMoney(v.round()),
            onChanged: (v) => setState(() => _value = v),
          ),
          Text('The most this card can spend in a day, up to LKR 500,000.00.', style: context.text.bodySmall),
          const SizedBox(height: S.lg),
          AppButton('Save limit', busy: _busy, onPressed: () async {
            setState(() => _busy = true);
            try {
              await context.repo.setCardLimit(widget.card.id, _value.round());
              if (!context.mounted) return;
              toast(context, 'Daily limit saved.');
              Navigator.pop(context);
            } on BankingException catch (e) {
              if (context.mounted) toast(context, e.message);
              if (mounted) setState(() => _busy = false);
            }
          }),
        ],
      );
}

/// B-D1: 500 ms snap on a critically damped-ish spring.
class _Snap extends PageScrollPhysics {
  const _Snap({super.parent});
  @override
  _Snap applyTo(ScrollPhysics? ancestor) => _Snap(parent: buildParent(ancestor));
  @override
  SpringDescription get spring => const SpringDescription(mass: 1, stiffness: 129, damping: 19.7);
}

Widget _cardHero(BuildContext context, String id, Widget child) => HeroMode(
      enabled: !context.reduceMotion,
      child: Hero(tag: 'card-$id', transitionOnUserGestures: true, child: child),
    );

Route<void> _cardRoute(String id) => ExpandRoute<void>(
      builder: (_) => CardDetailPage(cardId: id),
      enter: (_, a, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: const Interval(0, .7, curve: Curvez.move)), child: child),
    );

class CardDetailPage extends StatelessWidget {
  const CardDetailPage({super.key, required this.cardId});
  final String cardId;

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final card = repo.card(cardId);
    final txns = card.isCredit
        ? const <Txn>[]
        : repo.transactions(accountId: card.accountId).where((t) => t.method == 'Debit card').take(12).toList();
    return PageFrame(
      title: card.label,
      children: [
        const SizedBox(height: S.sm),
        _cardHero(context, card.id, CardArt(card)),
        const SectionHeader('Card payments'),
        if (txns.isEmpty)
          const EmptyState(icon: LucideIcons.creditCard, title: 'No payments to show', message: 'Payments made with this card will appear here.')
        else
          RowGroup(children: [for (final t in txns) TxnRow(t)]),
      ],
    );
  }
}
