import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../models/notification.dart';

class NotificationKindIcon extends StatelessWidget {
  const NotificationKindIcon({super.key, required this.kind, this.size = 40});

  final NotificationKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bool accent = kind == NotificationKind.appointment;
    final IconData icon = switch (kind) {
      NotificationKind.appointment => LucideIcons.calendarCheck2,
      NotificationKind.inquiry => LucideIcons.headset,
      NotificationKind.message => LucideIcons.messageCircle,
      NotificationKind.property => LucideIcons.building2,
      NotificationKind.lead ||
      NotificationKind.system => LucideIcons.shieldCheck,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: accent ? AppColors.accentSoft : AppColors.stone,
        shape: BoxShape.circle,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Icon(
          icon,
          color: accent ? AppColors.accent : AppColors.ink,
          size: size / 2,
        ),
      ),
    );
  }
}
