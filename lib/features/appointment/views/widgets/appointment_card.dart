import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/pressable.dart';
import '../../models/my_appointment.dart';
import '../../utils/appointment_time.dart';
import 'advisor_avatar.dart';
import 'appointment_status_pill.dart';

class AppointmentCard extends StatelessWidget {
  const AppointmentCard({
    super.key,
    required this.item,
    required this.now,
    required this.onTap,
  });
  final MyAppointment item;
  final DateTime now;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final DateTime local = vietnamTime(item.startsAt);
    final bool confirmedUpcoming =
        !item.startsAt.isBefore(now) &&
        item.status == AppointmentStatus.confirmed;
    final Color dateColor = confirmedUpcoming ? AppColors.ink : AppColors.stone;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label:
            '${item.propertyName ?? 'Lịch xem nhà'}, ${appointmentTime(local)}, '
            '${appointmentWeekday(local)}, ${appointmentStatusText(item, now)}, '
            '${item.advisorName ?? 'Đang sắp xếp chuyên viên'}',
        onTap: onTap,
        child: ExcludeSemantics(
          child: HoverLift(
            radius: 16,
            child: Pressable(
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: TextButton(
                  onPressed: onTap,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.all(12),
                    foregroundColor: AppColors.ink,
                    alignment: Alignment.centerLeft,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 54,
                        height: 58,
                        decoration: BoxDecoration(
                          color: dateColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.all(4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                '${local.day}',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: confirmedUpcoming
                                      ? AppColors.onDark
                                      : AppColors.ink,
                                ),
                              ),
                              Text(
                                'TH ${local.month}',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: confirmedUpcoming
                                      ? AppColors.onDark
                                      : AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    item.propertyName ?? 'Lịch xem nhà',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.label,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                AppointmentStatusPill(item: item, now: now),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: <Widget>[
                                const Icon(
                                  LucideIcons.clock3,
                                  size: 13,
                                  color: AppColors.muted,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    '${appointmentTime(local)} · ${appointmentWeekday(local)}',
                                    style: AppTextStyles.body,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: <Widget>[
                                AdvisorAvatar(
                                  name: item.advisorName,
                                  radius: 10,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    item.advisorName ??
                                        'Đang sắp xếp chuyên viên',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.caption,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
