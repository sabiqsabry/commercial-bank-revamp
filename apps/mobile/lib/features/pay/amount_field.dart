import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/feedback.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/money.dart';

/// Large amount display that opens the keypad. The value is never animated
/// digit by digit: intermediate numbers must not read as real ones.
class AmountField extends StatelessWidget {
  const AmountField({super.key, required this.amount, required this.onChanged, this.label = 'Amount', this.error});
  final int? amount;
  final ValueChanged<int?> onChanged;
  final String label;
  final String? error;

  Future<void> _edit(BuildContext context) async {
    final result = await showAppSheet<int>(
      context,
      title: label,
      builder: (_) => _AmountPad(initial: amount),
    );
    if (result != null) onChanged(result == 0 ? null : result);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      FieldLabel(label),
      Semantics(
        button: true,
        label: '$label, ${amount == null ? 'not entered' : formatMoney(amount!)}',
        excludeSemantics: true,
        onTap: () => _edit(context),
        child: Material(
          color: context.c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(R.md),
            side: BorderSide(color: error != null ? context.c.error : context.c.muted.withValues(alpha: .85)),
          ),
          child: InkWell(
            key: const ValueKey('amount-field'),
            borderRadius: BorderRadius.circular(R.md),
            onTap: () => _edit(context),
            child: Padding(
              padding: const EdgeInsets.all(S.lg),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        amount == null ? 'LKR 0.00' : formatMoney(amount!),
                        style: context.text.displaySmall!.num.tint(amount == null ? context.c.muted : context.c.ink),
                      ),
                    ),
                  ),
                  const SizedBox(width: S.sm),
                  Icon(LucideIcons.pencil, size: 18, color: context.c.muted),
                ],
              ),
            ),
          ),
        ),
      ),
      if (error != null) ErrorText(error!),
    ],
  );
}

class _AmountPad extends StatefulWidget {
  const _AmountPad({this.initial});
  final int? initial;
  @override
  State<_AmountPad> createState() => _AmountPadState();
}

class _AmountPadState extends State<_AmountPad> {
  late String _raw = widget.initial == null ? '' : (widget.initial! % 100 == 0 ? '${widget.initial! ~/ 100}' : (widget.initial! / 100).toStringAsFixed(2));

  // An existing amount is replaced by the first key typed, not added to. Delete still edits it.
  late bool _replace = widget.initial != null;

  void _key(String k) {
    final base = _replace ? '' : _raw;
    var next = base + k;
    if (base == '0' && k != '.') next = k;
    if (k == '.' && base.isEmpty) next = '0.';
    _replace = false;
    if (RegExp(r'^\d{0,9}(\.\d{0,2})?$').hasMatch(next)) setState(() => _raw = next);
  }

  @override
  Widget build(BuildContext context) {
    final value = parseMoney(_raw) ?? 0;
    return Column(
      children: [
        Semantics(
          liveRegion: true,
          child: SizedBox(
            height: 64 * context.textScale.clamp(1, 1.4),
            child: Center(
              // No cross-fade while typing: two amounts must never overlap.
              child: FittedBox(
                child: Text(
                  'LKR ${_raw.isEmpty ? '0' : groupTyped(_raw)}',
                  style: context.text.displaySmall!.num.tint(_raw.isEmpty ? context.c.muted : context.c.ink),
                ),
              ),
            ),
          ),
        ),
        TextButton.icon(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          icon: const Icon(LucideIcons.clipboardPaste, size: 18),
          label: const Text('Paste amount'),
          onPressed: () async {
            final data = await Clipboard.getData(Clipboard.kTextPlain);
            final v = parseMoney((data?.text ?? '').replaceAll('LKR', ''));
            if (!context.mounted) return;
            if (v == null) {
              toast(context, 'There is no amount on the clipboard.');
            } else {
              setState(() {
                _raw = (v / 100).toStringAsFixed(2);
                _replace = false;
              });
            }
          },
        ),
        Keypad(
          onKey: _key,
          onDelete: () => setState(() {
            _replace = false;
            if (_raw.isNotEmpty) _raw = _raw.substring(0, _raw.length - 1);
          }),
        ),
        const SizedBox(height: S.md),
        AppButton('Done', onPressed: value > 0 ? () => Navigator.pop(context, value) : null),
      ],
    );
  }
}
