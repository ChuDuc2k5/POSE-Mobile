import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

class PhoneStatusPill extends StatelessWidget {
  const PhoneStatusPill({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Đã xác minh',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.gap,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(LucideIcons.check, color: AppColors.success, size: 17),
              const SizedBox(width: 6),
              Text(
                'Đã xác minh',
                style: AppTextStyles.label.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
