import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/property_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../appointment/models/my_appointment.dart';
import '../../../appointment/utils/appointment_time.dart';
import '../../../appointment/views/widgets/appointment_status_pill.dart';
import '../../../property/models/property_detail.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../controllers/conversation_cards_controller.dart';
import '../../models/message_models.dart';

class PropertyMessageCard extends StatelessWidget {
  const PropertyMessageCard({super.key, required this.message});
  final ConversationMessage message;

  @override
  Widget build(BuildContext context) {
    final String? id = message.propertyId;
    final ConversationCardsController cards = context
        .watch<ConversationCardsController>();
    if (id != null) cards.home(id);
    final PropertyDetail? home = id == null ? null : cards.homes[id];
    if (id == null || home == null) {
      return _CompactCard(
        icon: LucideIcons.house,
        text: id != null && !cards.homes.containsKey(id)
            ? 'Đang tải bất động sản…'
            : 'Bất động sản không còn hiển thị',
      );
    }
    final String? cover = home.item.coverId;
    final String details = <String>[
      priceLabel(home.item),
      if (home.item.location.trim().isNotEmpty) home.item.location.trim(),
    ].join(' · ');
    return _Card(
      children: <Widget>[
        if (cover != null)
          SizedBox(height: 120, child: PropertyImage(cards.imageUrl(cover))),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                home.item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label,
              ),
              const SizedBox(height: 4),
              Text(
                details,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 10),
              SecondaryButton(
                label: 'Xem chi tiết',
                onPressed: () => openProperty(context, id),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AppointmentMessageCard extends StatelessWidget {
  const AppointmentMessageCard({
    super.key,
    required this.message,
    required this.now,
  });
  final ConversationMessage message;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final String? id = message.appointmentId;
    final ConversationCardsController cards = context
        .watch<ConversationCardsController>();
    if (id != null) cards.visit(id);
    final MyAppointment? visit = id == null ? null : cards.visits[id];
    if (id == null || visit == null) {
      return _CompactCard(
        icon: LucideIcons.calendarDays,
        text: id != null && !cards.visits.containsKey(id)
            ? 'Đang tải lịch xem nhà…'
            : 'Lịch xem nhà không còn hiển thị',
      );
    }
    final DateTime local = vietnamTime(visit.startsAt);
    return _Card(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    LucideIcons.calendarCheck,
                    size: 14,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'LỊCH XEM NHÀ',
                      style: AppTextStyles.mono(color: AppColors.accent),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${appointmentWeekday(local)} '
                '${appointmentDate(local).substring(0, 5)} · '
                '${appointmentTime(local)}',
                style: AppTextStyles.label.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 4),
              Text(
                visit.propertyName ?? 'Bất động sản',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 6),
              AppointmentStatusPill(item: visit, now: now),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Xem lịch',
                dark: true,
                onPressed: () => openAppointment(context, id),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: 240,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _CompactCard extends StatelessWidget {
  const _CompactCard({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => _Card(
    children: <Widget>[
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 16, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: AppTextStyles.caption)),
          ],
        ),
      ),
    ],
  );
}
