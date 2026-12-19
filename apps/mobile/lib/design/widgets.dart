/// Core reusable components.
library;

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../domain/money.dart';
import 'motion.dart';
import 'theme.dart';
import 'tokens.dart';

/// The bank's own lock-up, never recoloured or redrawn.
class BankLogo extends StatelessWidget {
  const BankLogo({super.key, this.width = 200});
  final double width;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        'assets/brand/commercial-bank-logo.svg',
        width: width,
        semanticsLabel: 'Commercial Bank logo',
      );
}

class ConceptLabel extends StatelessWidget {
  const ConceptLabel({super.key, this.color});
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
        'Unofficial redesign concept · demo data',
        textAlign: TextAlign.center,
        style: context.text.labelSmall!.tint(color ?? context.c.muted),
      );
}

/// Controls press in (M13): 100 ms down, 160 ms up. Driven by the raw pointer,
/// so it answers on touch-down even when an [InkWell] wins the tap.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = .97, this.enabled = true, this.down = const Duration(milliseconds: 100)});
  final Widget child;
  final double scale;
  final bool enabled;
  final Duration down;
  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  Offset? _from;

  void _set(Offset? from) {
    if (mounted && from != _from) setState(() => _from = from);
  }

  @override
  Widget build(BuildContext context) {
    final pressed = _from != null && widget.enabled && !context.reduceMotion;
    return Listener(
      onPointerDown: (e) => _set(e.position),
      // A finger that moves is scrolling, not pressing.
      onPointerMove: (e) {
        if (_from != null && (e.position - _from!).distance > kTouchSlop) _set(null);
      },
      onPointerUp: (_) => _set(null),
      onPointerCancel: (_) => _set(null),
      child: AnimatedScale(
        scale: pressed ? widget.scale : 1,
        duration: pressed ? widget.down : const Duration(milliseconds: 160),
        curve: Curvez.press,
        child: widget.child,
      ),
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(S.lg), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(R.lg),
      side: context.isDark ? BorderSide(color: context.c.line) : BorderSide.none,
    );
    return Material(
      color: color ?? context.c.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

/// A card of rows separated by hairlines.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(vertical: S.xs),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: S.lg, endIndent: S.lg),
              children[i],
            ],
          ],
        ),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: S.xl, bottom: S.sm),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Semantics(header: true, child: Text(title, style: context.text.titleMedium)),
            if (action != null)
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: S.sm)),
                child: Text(action!, style: context.text.labelMedium!.tint(context.c.primary)),
              ),
          ],
        ),
      );
}

class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.size = 44, this.color, this.background});
  final IconData icon;
  final double size;
  final Color? color, background;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background ?? context.c.primarySoft, shape: BoxShape.circle),
        child: Icon(icon, size: size * .45, color: color ?? (context.isDark ? context.c.primary : context.c.navy)),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) {
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    final initials = parts.isEmpty ? '?' : parts.first[0] + (parts.length > 1 ? parts.last[0] : '');
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: context.c.primarySoft, shape: BoxShape.circle),
      child: Text(
        initials.toUpperCase(),
        textScaler: TextScaler.noScaling,
        style: context.text.labelMedium!.copyWith(fontWeight: FontWeight.w600, fontSize: size * .32),
      ),
    );
  }
}

/// List row. At large text sizes the trailing value moves under the title so
/// that amounts are never clipped.
class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.valueColor,
    this.valueCaption,
    this.trailing,
    this.onTap,
    this.chevron = false,
    this.selected = false,
  });
  final String title;
  final String? subtitle, value, valueCaption;
  final Color? valueColor;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool chevron, selected;

  @override
  Widget build(BuildContext context) {
    final stacked = context.textScale > 1.3 || MediaQuery.sizeOf(context).width < 340;
    final valueWidget = value == null
        ? null
        : Column(
            crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: [
              Text(value!, style: context.text.titleSmall!.num.tint(valueColor ?? context.c.ink)),
              if (valueCaption != null) Text(valueCaption!, style: context.text.labelSmall),
            ],
          );
    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: S.md)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: context.text.titleSmall),
                  if (subtitle != null) Text(subtitle!, style: context.text.bodySmall),
                  if (stacked && valueWidget != null) ...[const SizedBox(height: S.xs), valueWidget],
                ],
              ),
            ),
            if (!stacked && valueWidget != null) ...[const SizedBox(width: S.sm), valueWidget],
            if (trailing != null) ...[const SizedBox(width: S.sm), trailing!],
            if (selected) ...[const SizedBox(width: S.sm), Icon(LucideIcons.check, size: 20, color: context.c.primary)],
            // A row that shows a value needs no chevron; the title gets the room.
            if (chevron && value == null) ...[const SizedBox(width: S.xs), Icon(LucideIcons.chevronRight, size: 18, color: context.c.muted)],
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        selected: selected ? true : null,
        button: onTap != null,
        child: onTap == null ? body : InkWell(onTap: onTap, child: body),
      ),
    );
  }
}

/// Label and value line used in review screens and receipts. Never truncates.
class DetailLine extends StatelessWidget {
  const DetailLine(this.label, this.value, {super.key, this.strong = false, this.color});
  final String label, value;
  final bool strong;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final v = (strong ? context.text.titleMedium! : context.text.titleSmall!).num.tint(color ?? context.c.ink);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: S.sm),
        // Full width, so label and value sit at opposite edges wherever it is used.
        child: SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: S.lg,
            children: [
              Text(label, style: context.text.bodySmall),
              Text(value, style: v),
            ],
          ),
        ),
      ),
    );
  }
}

enum ButtonKind { primary, secondary, danger, onNavy }

/// Primary action. Colour eases when it becomes enabled (B6); the spinner
/// replaces the label without changing the width.
class AppButton extends StatefulWidget {
  const AppButton(this.label, {super.key, this.onPressed, this.kind = ButtonKind.primary, this.busy = false, this.icon, this.expand = true});
  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final bool busy, expand;
  final IconData? icon;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = widget.onPressed != null && !widget.busy;
    final (bg, fg, side) = switch (widget.kind) {
      ButtonKind.primary => (c.primary, c.onPrimary, null),
      ButtonKind.secondary => (c.primarySoft, context.isDark ? c.primary : c.navy, null),
      ButtonKind.danger => (c.surface, c.error, c.error),
      ButtonKind.onNavy => (c.onNavy, c.navy, null),
    };
    final off = widget.onPressed == null && !widget.busy;
    final style = context.text.labelLarge!.tint(off ? c.muted : fg);
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.busy ? '${widget.label}, working' : null,
      child: PressScale(
          enabled: enabled,
          child: AnimatedContainer(
            duration: context.motion(const Duration(milliseconds: 200)),
            constraints: const BoxConstraints(minHeight: 54),
            width: widget.expand ? double.infinity : null,
            decoration: BoxDecoration(
              color: off ? c.surfaceAlt : bg,
              borderRadius: BorderRadius.circular(R.md),
              border: side == null ? null : Border.all(color: side),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(R.md),
                onTap: enabled ? widget.onPressed : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.md),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Opacity(
                        opacity: widget.busy ? 0 : 1,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (widget.icon != null) ...[Icon(widget.icon, size: 20, color: style.color), const SizedBox(width: S.sm)],
                            Flexible(child: Text(widget.label, textAlign: TextAlign.center, style: style)),
                          ],
                        ),
                      ),
                      if (widget.busy)
                        SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: fg)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ),
    );
  }
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.label, required this.onPressed, this.badge = false, this.color, this.background});
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool badge;
  final Color? color, background;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onPressed,
        child: PressScale(
          child: Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: Material(
            color: background ?? context.c.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, size: 22, color: color ?? context.c.ink),
                    if (badge)
                      Positioned(
                        top: 12,
                        right: 13,
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(color: context.c.error, shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ),
      );
}

/// Selectable chip used for filters and choices.
class Choice extends StatelessWidget {
  const Choice(this.label, {super.key, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = selected ? c.onPrimary : c.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: PressScale(
        child: Material(
        color: selected ? c.primary : c.surface,
        shape: StadiumBorder(side: BorderSide(color: selected ? c.primary : c.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: S.lg, vertical: S.sm),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
                  Flexible(child: Text(label, style: context.text.labelMedium!.tint(fg))),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

/// A field that opens a picker sheet.
class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.label, required this.value, this.caption, required this.onTap, this.leading, this.error});
  final String label;
  final String? value, caption, error;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FieldLabel(label),
          MergeSemantics(
            child: Semantics(
              button: true,
              child: Material(
                color: context.c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(R.md),
                  side: BorderSide(color: error != null ? context.c.error : context.c.muted.withValues(alpha: .85)),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(R.md),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(S.md),
                    child: Row(
                      children: [
                        if (leading != null) ...[leading!, const SizedBox(width: S.md)],
                        Expanded(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 30),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(value ?? 'Choose', style: context.text.titleSmall!.tint(value == null ? context.c.muted : context.c.ink)),
                                if (caption != null) Text(caption!, style: context.text.bodySmall!.num),
                              ],
                            ),
                          ),
                        ),
                        Icon(LucideIcons.chevronsUpDown, size: 18, color: context.c.muted),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (error != null) ErrorText(error!),
        ],
      );
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6, top: S.lg),
        child: Text(label, style: context.text.labelMedium),
      );
}

class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    this.controller,
    this.keyboardType,
    this.obscure = false,
    this.onChanged,
    this.onSubmitted,
    this.error,
    this.hint,
    this.helper,
    this.suffix,
    this.autofillHints,
    this.formatters,
    this.textInputAction,
    this.focusNode,
  });
  final String label;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final bool obscure;
  final ValueChanged<String>? onChanged, onSubmitted;
  final String? error, hint, helper;
  final Widget? suffix;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? formatters;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(child: FieldLabel(label)),
          Semantics(
            label: label,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              keyboardType: keyboardType,
              obscureText: obscure,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              autofillHints: autofillHints,
              inputFormatters: formatters,
              textInputAction: textInputAction,
              autocorrect: false,
              enableSuggestions: false,
              style: context.text.bodyLarge,
              decoration: InputDecoration(hintText: hint, errorText: error, helperText: helper, suffixIcon: suffix),
            ),
          ),
        ],
      );
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String message;
  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        child: Padding(
          padding: const EdgeInsets.only(top: S.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(LucideIcons.circleAlert, size: 16, color: context.c.error),
              ),
              const SizedBox(width: S.sm),
              Expanded(child: Text(message, style: context.text.bodySmall!.tint(context.c.error))),
            ],
          ),
        ),
      );
}

/// Inline notice with icon and text, never colour alone.
class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.icon = LucideIcons.info, this.color});
  final String message;
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(S.md),
        decoration: BoxDecoration(color: context.c.surfaceAlt, borderRadius: BorderRadius.circular(R.md)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color ?? context.c.ink),
            const SizedBox(width: S.sm),
            Expanded(child: Text(message, style: context.text.bodySmall!.tint(context.c.ink))),
          ],
        ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action, this.onAction});
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: S.xxxl, horizontal: S.xl),
        child: Column(
          children: [
            IconBadge(icon, size: 64),
            const SizedBox(height: S.lg),
            Text(title, style: context.text.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: S.xs),
            Text(message, style: context.text.bodySmall, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: S.lg),
              AppButton(action!, onPressed: onAction, kind: ButtonKind.secondary, expand: false),
            ],
          ],
        ),
      );
}

/// Static placeholder block. No shimmer loop.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 20, this.width = double.infinity, this.radius = R.md});
  final double height, width, radius;
  @override
  Widget build(BuildContext context) => Container(
        height: height,
        width: width,
        decoration: BoxDecoration(color: context.c.surfaceAlt, borderRadius: BorderRadius.circular(radius)),
      );
}

/// An amount with a sign and colour for money in.
class SignedAmount {
  static String text(int amount, {String currency = 'LKR'}) => formatMoney(amount, currency: currency, signed: true);
  static Color color(BuildContext context, int amount) => amount > 0 ? context.c.success : context.c.ink;
}

/// Frame for pushed screens: back button, large title, scrolling body and an
/// optional pinned action.
class PageFrame extends StatelessWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.children,
    this.footer,
    this.actions = const [],
    this.subtitle,
    this.scrollController,
  });
  final String title;
  final String? subtitle;
  final List<Widget> children, actions;
  final Widget? footer;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(S.md, S.sm, S.md, 0),
                child: Row(
                  children: [
                    CircleIconButton(icon: LucideIcons.arrowLeft, label: 'Back', onPressed: () => Navigator.maybePop(context)),
                    const Spacer(),
                    ...actions,
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.fromLTRB(S.lg, S.sm, S.lg, footer == null ? S.xxxl + MediaQuery.paddingOf(context).bottom : S.lg),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Centered(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(header: true, child: Text(title, style: context.text.headlineMedium)),
                          if (subtitle != null) Padding(padding: const EdgeInsets.only(top: S.xs), child: Text(subtitle!, style: context.text.bodySmall)),
                          const SizedBox(height: S.sm),
                          ...children,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (footer != null)
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(S.lg, S.sm, S.lg, S.md),
                    child: Centered(child: footer!),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Keeps content readable on large phones and tablets.
class Centered extends StatelessWidget {
  const Centered({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Center(
        heightFactor: 1,
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: child),
      );
}

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
