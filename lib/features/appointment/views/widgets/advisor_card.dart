import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../messages/views/start_conversation.dart';
import '../../models/my_appointment.dart';
import '../../utils/advisor_phone.dart';
import 'advisor_avatar.dart';
import 'appointment_info_card.dart';

class AdvisorCard extends StatelessWidget {
  const AdvisorCard({super.key, required this.item});

  final MyAppointment item;

  @override
  Widget build(BuildContext context) {
    final Uri? phone = advisorPhoneUri(item.advisorPhone);
    return AppointmentInfoCard(
      children: <Widget>[
        Text('CHUYÊN VIÊN PHỤ TRÁCH', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        Row(
          children: <Widget>[
            AdvisorAvatar(name: item.advisorName, radius: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    item.advisorName ?? 'Đang sắp xếp chuyên viên',
                    style: AppTextStyles.label,
                  ),
                  if (phone != null)
                    Text(item.advisorPhone!, style: AppTextStyles.caption),
                ],
              ),
            ),
            if (phone != null)
              MotionIconButton(
                label: 'Gọi chuyên viên',
                onPressed: () => _call(context, phone),
                icon: LucideIcons.phone,
              ),
            MotionIconButton(
              label: 'Nhắn chuyên viên',
              onPressed: () =>
                  startConversation(context, propertyId: item.propertyId),
              icon: LucideIcons.messageCircle,
            ),
          ],
        ),
      ],
    );
  }

  /// Opens the dialler with the number; the customer presses call there.
  Future<void> _call(BuildContext context, Uri phone) async {
    try {
      if (await launchUrl(phone)) return;
    } catch (_) {
      // Tablets may have no phone app.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể mở cuộc gọi. Số: ${phone.path}')),
      );
    }
  }
}
