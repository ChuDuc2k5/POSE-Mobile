import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/link_button.dart';
import '../../models/appointment_slot.dart';

class BookingSuccess extends StatelessWidget {
  const BookingSuccess({
    super.key,
    required this.day,
    required this.slot,
    required this.onDone,
    this.salesName,
  });

  final DateTime day;
  final AppointmentSlot slot;
  final VoidCallback onDone;
  final String? salesName;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.successSoft,
              foregroundColor: AppColors.success,
              child: Icon(LucideIcons.check, size: 34),
            ),
            const SizedBox(height: 20),
            const Text(
              'Đã gửi yêu cầu đặt lịch',
              textAlign: TextAlign.center,
              style: AppTextStyles.heading,
            ),
            const SizedBox(height: 12),
            Text(
              '${_weekday(day)} ${day.day}/${day.month} · '
              '${_time(slot.vietnamStart)} - ${_time(slot.vietnamEnd)}',
              textAlign: TextAlign.center,
              style: AppTextStyles.label,
            ),
            if (salesName case final String name) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                'Chuyên viên: $name',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Chuyên viên sẽ liên hệ để xác nhận.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
            const SizedBox(height: 28),
            PrimaryButton(label: 'Xong', onPressed: onDone),
            const SizedBox(height: 8),
            LinkButton(
              onPressed: () {
                final GoRouter router = GoRouter.of(context);
                Navigator.of(context).pop();
                router.push('/appointments');
              },
              child: const Text('Xem lịch hẹn của tôi'),
            ),
          ],
        ),
      ),
    );
  }

  static String _weekday(DateTime value) {
    const List<String> names = <String>[
      'T2',
      'T3',
      'T4',
      'T5',
      'T6',
      'T7',
      'CN',
    ];
    return names[value.weekday - 1];
  }

  static String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}
