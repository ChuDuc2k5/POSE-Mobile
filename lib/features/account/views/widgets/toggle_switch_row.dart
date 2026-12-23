import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/pressable.dart';

class ToggleSwitchRow extends StatefulWidget {
  const ToggleSwitchRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.saving = false,
    this.enabled = true,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool saving;
  final bool enabled;

  @override
  State<ToggleSwitchRow> createState() => _ToggleSwitchRowState();
}

class _ToggleSwitchRowState extends State<ToggleSwitchRow> {
  bool _focused = false;
  bool _pressed = false;

  bool get _enabled => widget.enabled && widget.onChanged != null;

  void _toggle() {
    if (!_enabled || widget.saving) return;
    HapticFeedback.selectionClick();
    widget.onChanged!(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final bool active = _enabled && !widget.saving;
    return Semantics(
      container: true,
      label: widget.title,
      toggled: widget.value,
      enabled: active,
      onTap: active ? _toggle : null,
      child: FocusableActionDetector(
        enabled: active,
        onFocusChange: (bool value) => setState(() => _focused = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _toggle();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: Pressable(
            enabled: active,
            onPressedStateChanged: (bool value) =>
                setState(() => _pressed = value),
            child: HoverLift(
              enabled: active,
              radius: AppSpacing.radius,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: active ? _toggle : null,
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    border: Border.all(
                      color: _focused ? AppColors.accent : AppColors.line,
                      width: _focused ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(widget.title, style: AppTextStyles.label),
                            const SizedBox(height: 5),
                            Text(
                              widget.subtitle,
                              style: AppTextStyles.caption.copyWith(
                                color: _enabled
                                    ? AppColors.muted
                                    : AppColors.sand,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _SwitchVisual(
                        value: widget.value,
                        saving: widget.saving,
                        enabled: _enabled,
                        pressed: _pressed,
                      ),
                    ],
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

class _SwitchVisual extends StatelessWidget {
  const _SwitchVisual({
    required this.value,
    required this.saving,
    required this.enabled,
    required this.pressed,
  });

  final bool value;
  final bool saving;
  final bool enabled;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final Color track = value && enabled ? AppColors.ink : AppColors.stone;
    return Semantics(
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        width: 52,
        height: 32,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: enabled ? track : AppColors.stone.withValues(alpha: .55),
          borderRadius: BorderRadius.circular(18),
        ),
        child: saving
            ? const Center(
                child: SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.accent,
                  ),
                ),
              )
            : AnimatedAlign(
                duration: AppMotion.duration(context, AppMotion.fast),
                curve: AppMotion.standard,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: AnimatedScale(
                  scale: pressed ? .88 : 1,
                  duration: AppMotion.duration(context, AppMotion.press),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: AppColors.onDark,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
