import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../design/code_field.dart';
import '../../design/feedback.dart';
import '../../design/motion.dart';
import '../../design/sheet.dart';
import '../../design/theme.dart';
import '../../design/tokens.dart';
import '../../design/widgets.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import '../more/help.dart';

enum _Step { username, password, otp }

class SignIn extends StatefulWidget {
  const SignIn({super.key});
  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  _Step _step = _Step.username;
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _code = TextEditingController();
  bool _busy = false, _show = false;
  String? _error;
  Timer? _resend;
  int _wait = 0;

  @override
  void dispose() {
    _resend?.cancel();
    _user.dispose();
    _pass.dispose();
    _code.dispose();
    super.dispose();
  }

  void _to(_Step s) => setState(() {
        _step = s;
        _error = null;
      });

  Future<void> _submit() async {
    if (_busy) return;
    final repo = context.repo;
    setState(() => _error = null);
    switch (_step) {
      case _Step.username:
        if (_user.text.trim().isEmpty) {
          setState(() => _error = 'Enter your username.');
          return;
        }
        _to(_Step.password);
      case _Step.password:
        if (_pass.text.isEmpty) {
          setState(() => _error = 'Enter your password.');
          return;
        }
        setState(() => _busy = true);
        try {
          await repo.signIn(_user.text, _pass.text);
          if (!mounted) return;
          TextInput.finishAutofillContext();
          _code.clear();
          _to(_Step.otp);
          _startResend();
        } on BankingException catch (e) {
          if (mounted) setState(() => _error = e.message);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
      case _Step.otp:
        if (_code.text.length < 6) {
          setState(() => _error = 'Enter all six digits.');
          return;
        }
        setState(() => _busy = true);
        try {
          await repo.verifyOtp(_code.text);
          if (!mounted) return;
          FocusScope.of(context).unfocus();
          context.app.signIn();
        } on BankingException catch (e) {
          if (mounted) setState(() => _error = e.message);
        } finally {
          if (mounted) setState(() => _busy = false);
        }
    }
  }

  void _startResend() {
    _resend?.cancel();
    _wait = 30;
    _resend = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _wait <= 1) t.cancel();
      if (mounted) setState(() => _wait--);
    });
  }

  Future<void> _biometric() async {
    FocusScope.of(context).unfocus();
    final ok = await showAppSheet<bool>(context, title: 'Face ID', builder: (_) => const BiometricPrompt(action: 'Sign in'));
    if (ok == true && mounted) context.app.signIn();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final first = _step == _Step.username;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    final compact = !first || keyboard || context.textScale > 1.3;
    return PopScope(
      canPop: first,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _to(_step == _Step.otp ? _Step.password : _Step.username);
      },
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: S.xl),
              child: Centered(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: 56,
                          child: Row(
                            children: [
                              if (!first)
                                CircleIconButton(
                                  icon: LucideIcons.arrowLeft,
                                  label: 'Back',
                                  onPressed: () => _to(_step == _Step.otp ? _Step.password : _Step.username),
                                ),
                              const Spacer(),
                              const _Language(),
                            ],
                          ),
                        ),
                        // C5: the logo moves up to make room.
                        AnimatedContainer(
                          duration: context.motion(Dur.push),
                          curve: Curvez.move,
                          height: compact ? S.sm : 56,
                        ),
                        AnimatedAlign(
                          duration: context.motion(Dur.push),
                          curve: Curvez.move,
                          alignment: compact ? Alignment.centerLeft : Alignment.center,
                          child: AnimatedContainer(
                            duration: context.motion(Dur.push),
                            curve: Curvez.move,
                            width: compact ? 170 : 280,
                            child: const FittedBox(child: BankLogo(width: 280)),
                          ),
                        ),
                        SizedBox(height: compact ? S.xl : S.xxxl),
                        AnimatedSwitcher(
                          duration: context.motion(const Duration(milliseconds: 250)),
                          reverseDuration: context.motion(const Duration(milliseconds: 150)),
                          layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                          child: KeyedSubtree(key: ValueKey(_step), child: _fields(context)),
                        ),
                        const SizedBox(height: S.xl),
                        AppButton(
                          switch (_step) { _Step.username => 'Continue', _Step.password => 'Sign in', _Step.otp => 'Verify code' },
                          key: const ValueKey('signin-primary'),
                          busy: _busy,
                          onPressed: _submit,
                        ),
                        if (first && app.biometric) ...[
                          const SizedBox(height: S.sm),
                          AppButton('Use Face ID (simulated)', icon: LucideIcons.scanFace, kind: ButtonKind.secondary, onPressed: _biometric),
                        ],
                        const SizedBox(height: S.sm),
                        TextButton(
                          onPressed: () => push(context, const HelpPage()),
                          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                          child: Text('Trouble signing in?', style: context.text.labelMedium!.tint(context.c.primary)),
                        ),
                        const SizedBox(height: S.lg),
                        Notice(
                          switch (_step) {
                            _Step.otp => 'Demo code: 123456. No message is actually sent.',
                            _ => 'Demo sign-in: username demo, password demo1234.',
                          },
                          icon: LucideIcons.flaskConical,
                        ),
                        const SizedBox(height: S.lg),
                        const ConceptLabel(),
                        const SizedBox(height: S.lg),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _fields(BuildContext context) {
    final heading = switch (_step) {
      _Step.username => 'Sign in',
      _Step.password => 'Enter your password',
      _Step.otp => 'Enter the code',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(heading, style: context.text.headlineMedium)),
        const SizedBox(height: S.xs),
        if (_step == _Step.username)
          LabeledField(
            key: const ValueKey('username'),
            label: 'Username',
            controller: _user,
            error: _error,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _submit(),
          ),
        if (_step == _Step.password) ...[
          Text('Signing in as ${_user.text.trim()}', style: context.text.bodySmall),
          LabeledField(
            key: const ValueKey('password'),
            label: 'Password',
            controller: _pass,
            obscure: !_show,
            error: _error,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            suffix: IconButton(
              tooltip: _show ? 'Hide password' : 'Show password',
              icon: Icon(_show ? LucideIcons.eyeOff : LucideIcons.eye, size: 20),
              onPressed: () => setState(() => _show = !_show),
            ),
          ),
        ],
        if (_step == _Step.otp) ...[
          Text('We sent six digits to your mobile ending ${context.repo.user.mobile.substring(context.repo.user.mobile.length - 3)}.', style: context.text.bodySmall),
          const SizedBox(height: S.lg),
          CodeField(controller: _code, error: _error != null),
          if (_error != null) ErrorText(_error!),
          const SizedBox(height: S.sm),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton.icon(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                icon: const Icon(LucideIcons.clipboardPaste, size: 18),
                label: const Text('Paste code'),
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  final digits = (data?.text ?? '').replaceAll(RegExp(r'\D'), '');
                  if (digits.length >= 6) {
                    _code.text = digits.substring(0, 6);
                  } else if (mounted) {
                    setState(() => _error = 'There is no six digit code on the clipboard.');
                  }
                },
              ),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: _wait > 0 ? null : () => setState(_startResend),
                child: Text(_wait > 0 ? 'Resend in $_wait s' : 'Resend code'),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Only English strings exist, so Sinhala and Tamil are shown as coming.
class _Language extends StatelessWidget {
  const _Language();
  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (label, name) in const [('EN', 'English'), ('සිං', 'Sinhala'), ('தமிழ்', 'Tamil')])
              Semantics(
                button: true,
                selected: label == 'EN',
                label: label == 'EN' ? name : '$name, coming',
                excludeSemantics: true,
                child: InkWell(
                  borderRadius: BorderRadius.circular(R.pill),
                  onTap: () => toast(context, label == 'EN' ? 'English is selected.' : '$name is coming. This concept is in English only.'),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    alignment: Alignment.center,
                    child: Text(
                      label,
                      style: context.text.labelMedium!.copyWith(
                        fontWeight: label == 'EN' ? FontWeight.w700 : FontWeight.w400,
                        color: label == 'EN' ? context.c.primary : context.c.muted,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

/// Stand-in for the platform biometric prompt.
class BiometricPrompt extends StatelessWidget {
  const BiometricPrompt({super.key, required this.action});
  final String action;
  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: DrawnIcon.fingerprint()),
          const SizedBox(height: S.lg),
          Text('Simulated for the demo. A live app would use Face ID or your fingerprint here.',
              textAlign: TextAlign.center, style: context.text.bodySmall),
          const SizedBox(height: S.lg),
          AppButton('$action with Face ID', onPressed: () => Navigator.pop(context, true)),
          const SizedBox(height: S.sm),
          AppButton('Cancel', kind: ButtonKind.secondary, onPressed: () => Navigator.pop(context, false)),
        ],
      );
}
