import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';
import 'pressable.dart';

class SecondaryButton extends StatefulWidget {
  const SecondaryButton({
    super.key,
    this.label,
    this.child,
    required this.onPressed,
    this.accent = false,
    this.loading = false,
  });
  final String? label;
  final Widget? child;
  final VoidCallback? onPressed;
  final bool accent;
  final bool loading;

  @override
  State<SecondaryButton> createState() => _SecondaryButtonState();
}

class _SecondaryButtonState extends State<SecondaryButton> {
  bool _hovered = false;

  @override
  void didUpdateWidget(covariant SecondaryButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.loading || widget.onPressed == null) && _hovered) {
      _hovered = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null && !widget.loading;
    final Color color = widget.accent ? AppColors.accent : AppColors.ink;
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.control,
      child: MouseRegion(
        onEnter: enabled ? (_) => setState(() => _hovered = true) : null,
        onExit: enabled ? (_) => setState(() => _hovered = false) : null,
        child: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          transform: Matrix4.translationValues(
            0,
            _hovered && enabled && !AppMotion.reduced(context) ? -1 : 0,
            0,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: _hovered && enabled
                ? <BoxShadow>[
                    BoxShadow(
                      color: color.withValues(alpha: .16),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const <BoxShadow>[],
          ),
          child: Pressable(
            enabled: enabled,
            child: OutlinedButton(
              onPressed: widget.loading ? null : widget.onPressed,
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.resolveWith<Color?>(
                  (states) => states.contains(WidgetState.disabled)
                      ? AppColors.muted
                      : color,
                ),
                backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                  states,
                ) {
                  if (states.contains(WidgetState.disabled)) {
                    return AppColors.stone.withValues(alpha: .45);
                  }
                  if (states.contains(WidgetState.pressed)) {
                    return AppColors.stone;
                  }
                  if (states.contains(WidgetState.hovered) ||
                      states.contains(WidgetState.focused)) {
                    return Color.lerp(AppColors.surface, AppColors.stone, .45);
                  }
                  return AppColors.surface;
                }),
                side: WidgetStateProperty.resolveWith<BorderSide?>(
                  (states) => BorderSide(
                    color: states.contains(WidgetState.disabled)
                        ? AppColors.line
                        : (states.contains(WidgetState.hovered) ||
                                  states.contains(WidgetState.focused)
                              ? color
                              : color.withValues(alpha: .75)),
                    width: states.contains(WidgetState.focused)
                        ? 2
                        : (states.contains(WidgetState.hovered) ? 1.5 : 1),
                  ),
                ),
                shape: const WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
                elevation: WidgetStateProperty.resolveWith<double?>(
                  (states) => states.contains(WidgetState.hovered) ? 3 : 0,
                ),
              ),
              child: widget.loading
                  ? SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  : widget.child ?? Text(widget.label!),
            ),
          ),
        ),
      ),
    );
  }
}
