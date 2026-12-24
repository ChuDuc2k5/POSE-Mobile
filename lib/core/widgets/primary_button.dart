import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'pressable.dart';

class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.dark = false,
    this.showArrow = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool dark;
  final bool showArrow;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  void didUpdateWidget(covariant PrimaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.loading || widget.onPressed == null) && _hovered) {
      _hovered = false;
    }
  }

  Color get _baseColor => widget.dark ? AppColors.ink : AppColors.accent;

  void _handlePressed() {
    if (widget.loading || widget.onPressed == null) {
      return;
    }
    HapticFeedback.lightImpact();
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final Color baseColor = _baseColor;
    final Color pressedColor = Color.lerp(baseColor, Colors.black, .12)!;
    final Color hoveredColor = Color.lerp(baseColor, Colors.black, .06)!;
    final bool enabled = !widget.loading && widget.onPressed != null;
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.control,
      child: MouseRegion(
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: Pressable(
          enabled: enabled,
          onPressedStateChanged: (bool value) =>
              setState(() => _pressed = value),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.release),
            curve: AppMotion.standard,
            transform: Matrix4.translationValues(
              0,
              _hovered && enabled && !_pressed && !AppMotion.reduced(context)
                  ? -1
                  : 0,
              0,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: enabled
                  ? <BoxShadow>[
                      BoxShadow(
                        color: baseColor.withValues(alpha: .22),
                        blurRadius: _pressed ? 4 : (_hovered ? 20 : 16),
                        offset: Offset(0, _pressed ? 2 : (_hovered ? 5 : 6)),
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: ElevatedButton(
              onPressed: enabled ? _handlePressed : null,
              style: ButtonStyle(
                minimumSize: const WidgetStatePropertyAll(
                  Size.fromHeight(AppSpacing.control),
                ),
                foregroundColor: WidgetStatePropertyAll(
                  widget.loading || enabled
                      ? AppColors.onDark
                      : AppColors.muted,
                ),
                backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                  Set<WidgetState> states,
                ) {
                  if (states.contains(WidgetState.disabled)) {
                    return widget.loading ? baseColor : AppColors.stone;
                  }
                  if (states.contains(WidgetState.pressed)) {
                    return pressedColor;
                  }
                  if (states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)) {
                    return hoveredColor;
                  }
                  return baseColor;
                }),
                shape: const WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                side: WidgetStateProperty.resolveWith<BorderSide?>(
                  (states) => states.contains(WidgetState.focused)
                      ? const BorderSide(color: AppColors.onDark, width: 2)
                      : null,
                ),
              ),
              child: SizedBox(
                height: AppSpacing.control,
                child: AnimatedSwitcher(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  switchInCurve: AppMotion.standard,
                  switchOutCurve: AppMotion.standard,
                  child: widget.loading ? _loadingContent() : _labelContent(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingContent() {
    return Row(
      key: const ValueKey<String>('loading'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.onDark,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'Đang xử lý…',
          style: AppTextStyles.label.copyWith(color: AppColors.onDark),
        ),
      ],
    );
  }

  Widget _labelContent() {
    return Row(
      key: const ValueKey<String>('label'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Flexible(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            style: AppTextStyles.label.copyWith(
              color: widget.onPressed == null
                  ? AppColors.muted
                  : AppColors.onDark,
            ),
          ),
        ),
        if (widget.showArrow) ...<Widget>[
          const SizedBox(width: 8),
          AnimatedSlide(
            offset: _pressed ? const Offset(.25, 0) : Offset.zero,
            duration: AppMotion.duration(context, AppMotion.release),
            curve: AppMotion.standard,
            child: const Icon(LucideIcons.arrowRight, size: 17),
          ),
        ],
      ],
    );
  }
}
