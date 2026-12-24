import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'pressable.dart';

class MotionIconButton extends StatefulWidget {
  const MotionIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 44,
    this.filled = false,
    this.color,
    this.background,
    this.showTooltip = true,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final bool filled;
  final Color? color;
  final Color? background;
  final bool showTooltip;

  @override
  State<MotionIconButton> createState() => _MotionIconButtonState();
}

class _MotionIconButtonState extends State<MotionIconButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  void didUpdateWidget(covariant MotionIconButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onPressed == null && _hovered) {
      _hovered = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color foreground =
        widget.color ?? (widget.filled ? AppColors.onDark : AppColors.ink);
    final bool enabled = widget.onPressed != null;
    return Semantics(
      button: true,
      label: widget.label,
      enabled: enabled,
      onTap: enabled ? widget.onPressed : null,
      child: MouseRegion(
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: Pressable(
          enabled: enabled,
          onPressedStateChanged: (value) => setState(() => _pressed = value),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            transform: Matrix4.translationValues(
              0,
              _hovered && enabled && !AppMotion.reduced(context) ? -1 : 0,
              0,
            ),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: _hovered && enabled
                  ? const <BoxShadow>[
                      BoxShadow(
                        color: Color(0x18000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: ExcludeSemantics(
              child: IconButton(
                tooltip: widget.showTooltip ? widget.label : null,
                onPressed: enabled
                    ? () {
                        HapticFeedback.lightImpact();
                        widget.onPressed!();
                      }
                    : null,
                style: ButtonStyle(
                  fixedSize: WidgetStatePropertyAll(Size.square(widget.size)),
                  backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                    states,
                  ) {
                    if (states.contains(WidgetState.disabled)) {
                      return AppColors.stone.withValues(alpha: .45);
                    }
                    if (states.contains(WidgetState.hovered) || _hovered) {
                      return widget.filled ? AppColors.deep : AppColors.stone;
                    }
                    return widget.background ??
                        (widget.filled ? AppColors.ink : Colors.transparent);
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith<Color?>(
                    (states) => states.contains(WidgetState.disabled)
                        ? AppColors.muted
                        : foreground,
                  ),
                  side: WidgetStateProperty.resolveWith<BorderSide?>((states) {
                    if (states.contains(WidgetState.focused)) {
                      return const BorderSide(
                        color: AppColors.accent,
                        width: 2,
                      );
                    }
                    return widget.filled
                        ? null
                        : const BorderSide(color: AppColors.line);
                  }),
                  shape: const WidgetStatePropertyAll(CircleBorder()),
                ),
                icon: AnimatedScale(
                  scale: _pressed && !AppMotion.reduced(context) ? .9 : 1,
                  duration: AppMotion.duration(context, AppMotion.press),
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    child: Icon(
                      widget.icon,
                      key: ValueKey<IconData>(widget.icon),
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
}
