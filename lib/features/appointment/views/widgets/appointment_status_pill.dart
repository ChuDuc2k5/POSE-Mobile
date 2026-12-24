import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/my_appointment.dart';

bool _pastWaiting(MyAppointment item, DateTime now) =>
    item.startsAt.isBefore(now) &&
    (item.status == AppointmentStatus.scheduled ||
        item.status == AppointmentStatus.confirmed);

String appointmentStatusText(MyAppointment item, DateTime now) =>
    _pastWaiting(item, now) ? 'Đã qua giờ hẹn' : item.status.label;

class AppointmentStatusPill extends StatelessWidget {
  const AppointmentStatusPill({
    super.key,
    required this.item,
    required this.now,
  });

  final MyAppointment item;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final bool pastWaiting = _pastWaiting(item, now);
    final bool cancelled = item.status == AppointmentStatus.cancelled;
    final bool confirmed =
        item.status == AppointmentStatus.confirmed && !pastWaiting;
    return Container(
      constraints: const BoxConstraints(maxWidth: 112),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: cancelled
            ? AppColors.accentSoft
            : confirmed
            ? AppColors.successSoft
            : AppColors.stone,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        appointmentStatusText(item, now),
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(
          color: cancelled
              ? AppColors.accent
              : confirmed
              ? AppColors.success
              : AppColors.ink,
        ),
      ),
    );
  }
}
