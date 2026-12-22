import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'outlined_motion_style.dart';
import 'pressable.dart';

class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    this.label,
    this.child,
    required this.onPressed,
  });

  final String? label;
  final Widget? child;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.control,
      child: Pressable(
        enabled: onPressed != null,
        child: OutlinedButton(
          onPressed: onPressed,
          style: outlinedMotionStyle(idleBorderColor: AppColors.ink),
          child: child ?? Text(label!),
        ),
      ),
    );
  }
}
