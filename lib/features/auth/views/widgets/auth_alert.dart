import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_message.dart';

class AuthAlert extends StatelessWidget {
  const AuthAlert({super.key, required this.message, this.success = false});

  final String message;
  final bool success;

  @override
  Widget build(BuildContext context) {
    final Color color = success ? AppColors.success : AppColors.accent;
    final Color background = success
        ? AppColors.successSoft
        : AppColors.accentSoft;
    return MotionMessage(
      key: ValueKey<String>('$success:$message'),
      trigger: '$success:$message',
      shake: !success,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(
              success ? LucideIcons.checkCircle2 : LucideIcons.circleAlert,
              color: color,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.caption.copyWith(color: color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
