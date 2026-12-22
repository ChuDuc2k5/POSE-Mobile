import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_text_styles.dart';
import 'link_button.dart';
import 'motion_message.dart';

class AppField extends StatefulWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.icon,
    this.hint,
    this.obscure = false,
    this.toggle,
    this.keyboardType,
    this.onSubmitted,
    this.error,
    this.autofillHints,
    this.enabled = true,
    this.trailingLabel,
    this.onTrailing,
  });

  final String label;
  final TextEditingController controller;
  final IconData? icon;
  final String? hint;
  final bool obscure;
  final VoidCallback? toggle;
  final TextInputType? keyboardType;
  final VoidCallback? onSubmitted;
  final String? error;
  final Iterable<String>? autofillHints;
  final bool enabled;
  final String? trailingLabel;
  final VoidCallback? onTrailing;

  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  late final FocusNode _focusNode = FocusNode()..addListener(_focusChanged);

  bool get _focused => _focusNode.hasFocus;

  void _focusChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_focusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color borderColor = widget.error != null
        ? AppColors.accent
        : _focused
        ? AppColors.ink
        : AppColors.line;
    final Color iconColor = widget.error != null
        ? AppColors.accent
        : _focused
        ? AppColors.ink
        : AppColors.muted;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (widget.trailingLabel == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Text(widget.label, style: AppTextStyles.label),
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text(widget.label, style: AppTextStyles.label),
                ),
              ),
              Flexible(
                child: LinkButton(
                  onPressed: widget.enabled ? widget.onTrailing : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.only(left: 12, bottom: 7),
                    alignment: Alignment.bottomRight,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    widget.trailingLabel!,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.link.copyWith(fontSize: 13),
                  ),
                ),
              ),
            ],
          ),
        AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          curve: AppMotion.standard,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            boxShadow: _focused
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: .08),
                      blurRadius: 0,
                      spreadRadius: 3,
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: borderColor, width: _focused ? 1.5 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            focusNode: _focusNode,
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: widget.obscure,
            keyboardType: widget.keyboardType,
            style: const TextStyle(fontSize: 15),
            textInputAction: widget.onSubmitted == null
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: widget.onSubmitted == null
                ? null
                : (_) => widget.onSubmitted!(),
            autofillHints:
                widget.autofillHints ??
                (widget.keyboardType == TextInputType.emailAddress
                    ? const <String>[AutofillHints.email]
                    : null),
            decoration: InputDecoration(
              filled: false,
              hintText: widget.hint,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              prefixIcon: widget.icon == null
                  ? null
                  : TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: iconColor),
                      duration: AppMotion.duration(context, AppMotion.fast),
                      builder: (_, Color? color, _) =>
                          Icon(widget.icon, size: 19, color: color),
                    ),
              suffixIcon: widget.toggle == null
                  ? null
                  : AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.fast),
                      child: IconButton(
                        key: ValueKey<bool>(widget.obscure),
                        onPressed: widget.toggle,
                        tooltip: widget.obscure
                            ? 'Hiện mật khẩu'
                            : 'Ẩn mật khẩu',
                        icon: Icon(
                          widget.obscure ? LucideIcons.eyeOff : LucideIcons.eye,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
            ),
          ),
        ),
        if (widget.error != null)
          MotionMessage(
            key: ValueKey<String>(widget.error!),
            trigger: widget.error,
            shake: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  widget.error!,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
