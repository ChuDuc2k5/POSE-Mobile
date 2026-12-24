import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'pressable.dart';

class ChoicePill extends StatefulWidget {
  const ChoicePill({
    super.key,
    required this.label,
    this.selected = false,
    this.enabled = true,
    this.onPressed,
    this.icon,
    this.plain = false,
  });
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onPressed;
  final Widget? icon;

  /// No fill or outline while unselected, for pills that share one track.
  final bool plain;

  @override
  State<ChoicePill> createState() => _ChoicePillState();
}

class _ChoicePillState extends State<ChoicePill> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  void didUpdateWidget(covariant ChoicePill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!widget.enabled || widget.onPressed == null) &&
        (_hovered || _pressed)) {
      _hovered = false;
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool active = widget.enabled && widget.onPressed != null;
    final bool hovered = _hovered && active;
    final Color foreground = widget.selected || _pressed
        ? AppColors.onDark
        : (active ? AppColors.ink : AppColors.muted);
    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: active,
      label: widget.label,
      onTap: active ? widget.onPressed : null,
      child: MouseRegion(
        onEnter: active ? (_) => setState(() => _hovered = true) : null,
        onExit: active ? (_) => setState(() => _hovered = false) : null,
        child: Pressable(
          enabled: active,
          onPressedStateChanged: (value) => setState(() => _pressed = value),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            constraints: const BoxConstraints(
              minHeight: 44,
              maxWidth: double.infinity,
            ),
            padding: EdgeInsets.zero,
            decoration: BoxDecoration(
              color: widget.selected || _pressed
                  ? AppColors.ink
                  : (hovered
                        ? AppColors.stone
                        : (widget.plain
                              ? Colors.transparent
                              : AppColors.surface)),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: widget.selected || hovered || _pressed
                    ? AppColors.ink
                    : (widget.plain ? Colors.transparent : AppColors.line),
                width: hovered ? 1.5 : 1,
              ),
            ),
            child: ExcludeSemantics(
              child: TextButton(
                onPressed: active ? widget.onPressed : null,
                style: ButtonStyle(
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14),
                  ),
                  foregroundColor: WidgetStatePropertyAll(foreground),
                  side: WidgetStateProperty.resolveWith<BorderSide?>(
                    (states) => states.contains(WidgetState.focused)
                        ? const BorderSide(color: AppColors.accent, width: 2)
                        : null,
                  ),
                  shape: const WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(22)),
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (widget.icon != null) ...<Widget>[
                      widget.icon!,
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        widget.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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
}
