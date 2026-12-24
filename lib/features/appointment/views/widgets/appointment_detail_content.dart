import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/router/property_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../messages/views/start_conversation.dart';
import '../../../property/models/property_detail.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../models/my_appointment.dart';
import '../../utils/appointment_map_link.dart';
import '../../utils/appointment_time.dart';
import 'advisor_avatar.dart';
import 'appointment_status_pill.dart';

class AppointmentDetailContent extends StatelessWidget {
  const AppointmentDetailContent({
    super.key,
    required this.item,
    required this.home,
    required this.imageUrl,
    required this.now,
  });

  final MyAppointment item;
  final PropertyDetail? home;
  final String? imageUrl;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final String location = home?.item.location.trim() ?? '';
    final DateTime start = vietnamTime(item.startsAt);
    final String end = item.endsAt == null
        ? ''
        : ' – ${appointmentTime(vietnamTime(item.endsAt!))}';
    final String title = home?.item.name.isNotEmpty == true
        ? home!.item.name
        : item.propertyName ?? 'Lịch xem nhà';
    final List<String> homeFacts = home == null
        ? <String>[]
        : <String>[
            if (areaLabel(home!.item.area) case final String area) area,
            if (bedroomsLabel(home!.item.bedrooms) case final String beds) beds,
            if (home!.item.price != null && home!.item.price! > 0)
              priceLabel(home!.item),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        HoverLift(
          enabled: home != null,
          child: Pressable(
            enabled: home != null,
            child: TextButton(
              onPressed: home == null || item.propertyId == null
                  ? null
                  : () => openProperty(context, item.propertyId!),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: SizedBox(
                height: 172,
                width: double.infinity,
                child: PropertyImage(
                  imageUrl,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: AppointmentStatusPill(item: item, now: now),
        ),
        const SizedBox(height: 6),
        Text(title, style: AppTextStyles.heading),
        if (homeFacts.isNotEmpty) ...<Widget>[
          const SizedBox(height: 6),
          Text(homeFacts.join(' · '), style: AppTextStyles.caption),
        ],
        const SizedBox(height: 14),
        _InfoCard(
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(LucideIcons.clock3, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${appointmentTime(start)}$end · ${appointmentWeekday(start)}, ${appointmentDate(start)}',
                    style: AppTextStyles.body,
                  ),
                ),
              ],
            ),
            if (location.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(LucideIcons.mapPin, size: 18),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location,
                      style: AppTextStyles.body.copyWith(color: AppColors.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Pressable(
                    child: OutlinedButton.icon(
                      onPressed: () => _openMap(context, location),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.ink,
                        side: const BorderSide(color: AppColors.line),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(LucideIcons.navigation, size: 15),
                      label: const Text('Chỉ đường'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _InfoCard(
          children: <Widget>[
            Text('CHUYÊN VIÊN PHỤ TRÁCH', style: AppTextStyles.mono()),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                AdvisorAvatar(name: item.advisorName, radius: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.advisorName ?? 'Đang sắp xếp chuyên viên',
                    style: AppTextStyles.label,
                  ),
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
        ),
        if (item.notes?.trim().isNotEmpty == true) ...<Widget>[
          const SizedBox(height: 12),
          _TextCard(title: 'GHI CHÚ', text: item.notes!),
        ],
        if (item.status == AppointmentStatus.cancelled &&
            item.cancelReason?.trim().isNotEmpty == true) ...<Widget>[
          const SizedBox(height: 12),
          _TextCard(title: 'LÝ DO HUỶ', text: item.cancelReason!),
        ],
      ],
    );
  }

  Future<void> _openMap(BuildContext context, String location) async {
    try {
      if (await launchUrl(
        appointmentMapUri(location),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The platform can throw when no maps app is available.
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Không thể mở bản đồ.')));
    }
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => _InfoCard(
    children: <Widget>[
      Text(title, style: AppTextStyles.mono()),
      const SizedBox(height: 8),
      Text(text, style: AppTextStyles.body),
    ],
  );
}
