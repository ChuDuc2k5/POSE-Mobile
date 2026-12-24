import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';

class PushSettingsButton extends StatefulWidget {
  const PushSettingsButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<PushSettingsButton> createState() => _PushSettingsButtonState();
}

class _PushSettingsButtonState extends State<PushSettingsButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Pressable(
        onPressedStateChanged: (bool value) => setState(() => _pressed = value),
        child: AnimatedContainer(
          duration: AppMotion.duration(context, AppMotion.fast),
          transform: Matrix4.translationValues(
            0,
            _hovered && !_pressed && !AppMotion.reduced(context) ? -1 : 0,
            0,
          ),
          child: SizedBox(
            width: double.infinity,
            height: AppSpacing.control,
            child: ElevatedButton(
              onPressed: () {
                HapticFeedback.lightImpact();
                widget.onPressed();
              },
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith<Color?>((
                  Set<WidgetState> states,
                ) {
                  return states.contains(WidgetState.pressed) ||
                          _pressed ||
                          states.contains(WidgetState.hovered) ||
                          _hovered
                      ? AppColors.deep
                      : AppColors.ink;
                }),
                foregroundColor: const WidgetStatePropertyAll(AppColors.onDark),
                shape: const WidgetStatePropertyAll(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                ),
              ),
              child: Text(
                'Mở cài đặt',
                style: AppTextStyles.label.copyWith(color: AppColors.onDark),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
