/// Review, authorise and receipt: the second half of every money movement.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/code_field.dart';
import '../../design/feedback.dart';
import '../../design/motion.dart';
import '../../design/motion_widgets.dart';
import '../../design/share.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/dates.dart';
import '../../domain/models.dart';
import '../../domain/money.dart';
import '../../state/app_state.dart';
import '../accounts/accounts_page.dart';

int _sequence = 0;

/// Unique per confirmed intent, so a resubmission cannot pay twice.
String newRequestId() => 'req-${DateTime.now().microsecondsSinceEpoch}-${_sequence++}';

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key, required this.request});
  final PaymentRequest request;

  String get _verb => switch (request.kind) {
        PaymentKind.own => 'Transfer',
        PaymentKind.bill || PaymentKind.qr || PaymentKind.card => 'Pay',
        _ => 'Send',
      };

  @override
  Widget build(BuildContext context) {
    final repo = context.repo;
    final r = request;
    final from = repo.account(r.fromAccountId);
    final q = repo.quote(r);
    final error = repo.validate(r);
    final later = r.date != null && daysUntil(r.date!, repo.now) > 0;
    return PageFrame(
      title: 'Check the details',
      footer: AppButton(
        later ? 'Schedule ${formatMoney(r.amount)}' : '$_verb ${formatMoney(r.amount)}',
        key: const ValueKey('confirm-payment'),
        onPressed: error != null ? null : () => Navigator.push(context, VerticalPush(AuthorisePage(request: r))),
      ),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('To', style: context.text.bodySmall),
              Text(r.toName, style: context.text.titleLarge),
              Text(r.toDetail, style: context.text.bodySmall),
              const Divider(height: S.xl),
              DetailLine('From', '${from.name} ${maskNumber(from.number)}'),
              DetailLine('Amount', formatMoney(r.amount)),
              DetailLine('Fee', q.fee == 0 ? 'No fee' : formatMoney(q.fee)),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: MergeSemantics(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: S.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Total from your account', style: context.text.bodySmall),
                            RollingText(formatMoney(q.total), style: context.text.headlineMedium),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: S.md),
        AppCard(
          child: Column(
            children: [
              if (r.kind == PaymentKind.otherBank) DetailLine('Sent by', q.rail.label),
              DetailLine('Arrives', q.arrival),
              DetailLine('Date', later ? formatDate(r.date!) : 'Today, ${formatDate(repo.now)}'),
              if (r.frequency != Frequency.once) DetailLine('Repeats', r.frequency.label),
              if (r.purpose != null) DetailLine('Purpose', r.purpose!),
              if (r.note?.isNotEmpty == true) DetailLine('Note', r.note!),
            ],
          ),
        ),
        if (error != null) ErrorText(error),
        if (r.kind == PaymentKind.otherBank) ...[
          const SizedBox(height: S.md),
          const Notice('Money sent to another bank cannot be recalled from the app. Check the account number.'),
        ],
      ],
    );
  }
}

/// B7: the authorise step pushes up and the review screen leaves with it.
class VerticalPush<T> extends PageRouteBuilder<T> {
  VerticalPush(Widget page)
      : super(
          transitionDuration: Dur.push,
          reverseTransitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, _, _) => page,
          transitionsBuilder: (context, animation, _, child) {
            final a = CurvedAnimation(parent: animation, curve: Curvez.push);
            if (context.reduceMotion) return FadeTransition(opacity: a, child: child);
            return SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a), child: child);
          },
        );
}

class AuthorisePage extends StatefulWidget {
  const AuthorisePage({super.key, required this.request});
  final PaymentRequest request;
  @override
  State<AuthorisePage> createState() => _AuthorisePageState();
}

class _AuthorisePageState extends State<AuthorisePage> {
  final _code = TextEditingController();
  bool _useCode = false, _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit({String? code}) async {
    if (_busy) return; // No double submission.
    final repo = context.repo;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (code != null) await repo.verifyOtp(code);
      final receipt = await repo.submit(widget.request);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.of(context).pushAndRemoveUntil(VerticalPush(ReceiptPage(receipt: receipt)), (r) => r.isFirst);
    } on OutcomeUnknownException {
      // The whole flow is replaced: nothing left behind can send it again.
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(VerticalPush(UnknownResultPage(accountId: widget.request.fromAccountId)), (r) => r.isFirst);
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
  Widget build(BuildContext context) {
    final r = widget.request;
    return PopScope(
      canPop: !_busy,
      child: PageFrame(
        title: 'Confirm it is you',
        subtitle: '${formatMoney(context.repo.quote(r).total)} to ${r.toName}',
        children: [
          const SizedBox(height: S.lg),
          if (!_useCode) ...[
            AppCard(
              padding: const EdgeInsets.all(S.xl),
              child: Column(
                children: [
                  const DrawnIcon.fingerprint(),
                  const SizedBox(height: S.lg),
                  Text('Face ID is simulated in this demo', textAlign: TextAlign.center, style: context.text.bodySmall),
                ],
              ),
            ),
            if (_error != null) ErrorText(_error!),
            const SizedBox(height: S.xl),
            AppButton('Confirm with Face ID', key: const ValueKey('authorise'), icon: LucideIcons.scanFace, busy: _busy, onPressed: _submit),
            const SizedBox(height: S.sm),
            AppButton('Use a code instead', kind: ButtonKind.secondary, onPressed: _busy ? null : () => setState(() => _useCode = true)),
          ] else ...[
            Text('Enter the six digit code sent to your mobile. Demo code: 123456.', style: context.text.bodySmall),
            const SizedBox(height: S.lg),
            CodeField(controller: _code, autofocus: false, error: _error != null),
            if (_error != null) ErrorText(_error!),
            const SizedBox(height: S.md),
            ListenableBuilder(
              listenable: _code,
              builder: (context, _) => Column(
                children: [
                  Keypad(
                    decimal: false,
                    onKey: (k) {
                      if (_code.text.length < 6) _code.text += k;
                    },
                    onDelete: () {
                      if (_code.text.isNotEmpty) _code.text = _code.text.substring(0, _code.text.length - 1);
                    },
                  ),
                  const SizedBox(height: S.md),
                  AppButton('Confirm', busy: _busy, onPressed: _code.text.length == 6 ? () => _submit(code: _code.text) : null),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The bank did not answer, so the money may or may not have moved. The only
/// ways out are the history and Home: there is no way back to "Send".
class UnknownResultPage extends StatelessWidget {
  const UnknownResultPage({super.key, required this.accountId});
  final String accountId;

  void _home(BuildContext context) {
    context.app.goTo(0);
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _home(context);
        },
        child: Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(S.lg, S.xxxl, S.lg, S.lg),
              children: [
                Centered(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: IconBadge(LucideIcons.circleQuestionMark, size: 88, color: context.c.warning)),
                      const SizedBox(height: S.lg),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: Text('We can’t confirm this yet', textAlign: TextAlign.center, style: context.text.titleLarge),
                      ),
                      const SizedBox(height: S.lg),
                      Notice(
                        'Do not send it again. The bank did not answer in time. The money may or may not have left your account. Check the transaction history first.',
                        icon: LucideIcons.triangleAlert,
                        color: context.c.warning,
                      ),
                      const SizedBox(height: S.xl),
                      AppButton('Open transaction history', key: const ValueKey('unknown-history'), onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute<void>(builder: (_) => AccountDetailPage(accountId: accountId)), (r) => r.isFirst);
                      }),
                      const SizedBox(height: S.sm),
                      AppButton('Go to Home', key: const ValueKey('unknown-home'), kind: ButtonKind.secondary, onPressed: () => _home(context)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key, required this.receipt});
  final Receipt receipt;
  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> with SingleTickerProviderStateMixin {
  // B12: each piece fades in over 200 ms, 50 ms apart, after the success mark.
  late final _build = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reduceMotion) {
      _build.value = 1;
    } else {
      _build.forward();
    }
  }

  @override
  void dispose() {
    _build.dispose();
    super.dispose();
  }

  Widget _step(int i, Widget child) => FadeTransition(
        opacity: CurvedAnimation(parent: _build, curve: Interval((500 + i * 50) / 1100, ((700 + i * 50) / 1100).clamp(0, 1))),
        child: child,
      );

  @override
  Widget build(BuildContext context) {
    final receipt = widget.receipt;
    final r = receipt.request;
    final repo = context.repo;
    final from = repo.account(r.fromAccountId);
    final title = receipt.scheduled
        ? 'Payment scheduled'
        : switch (r.kind) {
            PaymentKind.own => 'Transfer complete',
            PaymentKind.bill => 'Bill paid',
            PaymentKind.qr || PaymentKind.card => 'Payment complete',
            _ => 'Money sent',
          };
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(S.lg, S.xl, S.lg, S.lg),
                    children: [
                      Centered(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(child: SuccessMark(scheduled: receipt.scheduled)),
                            const SizedBox(height: S.lg),
                            Semantics(
                              header: true,
                              liveRegion: true,
                              child: Text(title, key: const ValueKey('receipt-title'), textAlign: TextAlign.center, style: context.text.titleLarge),
                            ),
                            const SizedBox(height: S.xs),
                            _step(0, FittedBox(fit: BoxFit.scaleDown, child: Text(formatMoney(r.amount), style: context.text.displaySmall!.num))),
                            _step(1, Text('to ${r.toName}', textAlign: TextAlign.center, style: context.text.bodyLarge!.tint(context.c.muted))),
                            const SizedBox(height: S.xl),
                            _step(
                              2,
                              AppCard(
                                child: Column(
                                  children: [
                                    DetailLine('Reference', receipt.reference),
                                    DetailLine('From', '${from.name} ${maskNumber(from.number)}'),
                                    DetailLine('To', r.toDetail),
                                    DetailLine('Fee', receipt.quote.fee == 0 ? 'No fee' : formatMoney(receipt.quote.fee)),
                                    DetailLine('Total', formatMoney(receipt.quote.total)),
                                    DetailLine(receipt.scheduled ? 'Runs' : 'Arrives', receipt.scheduled ? formatDate(r.date!) : receipt.quote.arrival),
                                    DetailLine('Confirmed', formatDateTime(receipt.createdAt)),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: S.md),
                            _step(
                              3,
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: S.sm,
                                children: [
                                  TextButton.icon(
                                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                                    icon: const Icon(LucideIcons.copy, size: 18),
                                    label: const Text('Copy reference'),
                                    onPressed: () {
                                      Clipboard.setData(ClipboardData(text: receipt.reference));
                                      toast(context, 'Reference copied.');
                                    },
                                  ),
                                  Builder(builder: (context) => TextButton.icon(
                                    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                                    icon: const Icon(LucideIcons.share2, size: 18),
                                    label: const Text('Share'),
                                    onPressed: () => shareReceipt(context, [
                                      ('Status', title),
                                      ('Amount', formatMoney(r.amount)),
                                      ('Reference', receipt.reference),
                                      ('From', '${from.name} ${maskNumber(from.number)}'),
                                      ('To', '${r.toName}, ${r.toDetail}'),
                                      ('Fee', receipt.quote.fee == 0 ? 'No fee' : formatMoney(receipt.quote.fee)),
                                      ('Total', formatMoney(receipt.quote.total)),
                                      (receipt.scheduled ? 'Runs' : 'Arrives', receipt.scheduled ? formatDate(r.date!) : receipt.quote.arrival),
                                      ('Confirmed', formatDateTime(receipt.createdAt)),
                                    ]),
                                  )),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(S.lg, 0, S.lg, S.md),
                  child: Centered(
                    child: AppButton('Done', key: const ValueKey('receipt-done'), onPressed: () {
                      context.app.goTo(0);
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    }),
                  ),
                ),
              ],
            ),
          ),
          if (!receipt.scheduled) const Positioned.fill(child: Confetti()),
        ],
      ),
    );
  }
}
