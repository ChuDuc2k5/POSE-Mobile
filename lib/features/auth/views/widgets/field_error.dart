import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_message.dart';

class FieldError extends StatelessWidget {
  const FieldError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MotionMessage(
      key: ValueKey<String>(message),
      trigger: message,
      child: Padding(
        padding: const EdgeInsets.only(top: 5),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            message,
            style: AppTextStyles.caption.copyWith(color: AppColors.accent),
          ),
        ),
      ),
    );
  }
}
