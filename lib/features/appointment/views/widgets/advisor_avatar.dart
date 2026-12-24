import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../utils/appointment_time.dart';

class AdvisorAvatar extends StatelessWidget {
  const AdvisorAvatar({super.key, required this.name, this.radius = 24});
  final String? name;
  final double radius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.sand,
      child: Text(
        advisorInitials(name),
        textScaler: TextScaler.noScaling,
        style: AppTextStyles.label.copyWith(
          fontSize: (radius * .55).clamp(8.5, 14),
        ),
      ),
    ),
  );
}
