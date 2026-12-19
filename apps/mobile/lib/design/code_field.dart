import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'theme.dart';
import 'tokens.dart';

/// Six boxes drawn over one real text field, so paste, autofill and screen
/// readers all work.
class CodeField extends StatefulWidget {
  const CodeField({super.key, required this.controller, this.onCompleted, this.error = false, this.autofocus = true});
  final TextEditingController controller;
  final ValueChanged<String>? onCompleted;
  final bool error, autofocus;
  @override
  State<CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<CodeField> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(() => setState(() {}));
  }

  String _last = '';

  void _changed() {
    final v = widget.controller.text;
    setState(() {});
    if (v.length == 6 && _last != v) widget.onCompleted?.call(v);
    _last = v;
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.controller.text;
    return SizedBox(
      height: 60,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    if (i > 0) const SizedBox(width: S.sm),
                    Expanded(
                      child: AnimatedContainer(
                        duration: context.motion(const Duration(milliseconds: 120)),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: context.c.surface,
                          borderRadius: BorderRadius.circular(R.md),
                          border: Border.all(
                            color: widget.error
                                ? context.c.error
                                : (_focus.hasFocus && i == v.length ? context.c.primary : context.c.muted),
                            width: _focus.hasFocus && i == v.length ? 2 : 1,
                          ),
                        ),
                        child: Text(i < v.length ? v[i] : '', textScaler: TextScaler.noScaling, style: context.text.titleLarge!.num),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: Semantics(
              label: 'Six digit code',
              child: TextField(
                key: const ValueKey('otp'),
                controller: widget.controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                showCursor: false,
                style: const TextStyle(color: Colors.transparent, fontSize: 16, height: 2.6),
                decoration: const InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
