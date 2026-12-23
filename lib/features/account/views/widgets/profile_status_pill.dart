import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class ProfileStatusPill extends StatelessWidget {
  const ProfileStatusPill({
    super.key,
    required this.label,
    required this.success,
  });

  final String label;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final Color color = success ? AppColors.success : AppColors.accent;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: success ? AppColors.successSoft : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
