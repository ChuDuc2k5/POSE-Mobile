import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

class PrimaryButton extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.control,
      child: ElevatedButton(
        onPressed: loading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: dark ? AppColors.ink : AppColors.accent,
          foregroundColor: AppColors.onDark,
          disabledBackgroundColor: loading
              ? (dark ? AppColors.ink : AppColors.accent)
              : AppColors.stone,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: loading
            ? Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.onDark,
                    ),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Đang xử lý…',
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.onDark,
                    ),
                  ),
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Flexible(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.onDark,
                      ),
                    ),
                  ),
                  if (showArrow) ...<Widget>[
                    const SizedBox(width: 8),
                    const Icon(LucideIcons.arrowRight, size: 17),
                  ],
                ],
              ),
      ),
    );
  }
}
