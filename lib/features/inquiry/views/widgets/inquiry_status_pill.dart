import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/inquiry.dart';

class InquiryStatusPill extends StatelessWidget {
  const InquiryStatusPill({super.key, required this.status});

  final InquiryStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color background, Color foreground) = switch (status) {
      InquiryStatus.received => (AppColors.successSoft, AppColors.success),
      InquiryStatus.pendingVerification => (
        AppColors.accentSoft,
        AppColors.accent,
      ),
      _ => (AppColors.stone, AppColors.ink),
    };
    return Container(
      constraints: const BoxConstraints(maxWidth: 128),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(color: foreground),
      ),
    );
  }
}
