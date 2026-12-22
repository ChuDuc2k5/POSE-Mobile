import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/primary_button.dart';

class DetailBottomBar extends StatelessWidget {
  const DetailBottomBar({
    super.key,
    required this.onAssistant,
    required this.onMessages,
    required this.onBooking,
    required this.bookingLabel,
    required this.bookingEnabled,
  });

  final VoidCallback onAssistant;
  final VoidCallback onMessages;
  final VoidCallback? onBooking;
  final String bookingLabel;
  final bool bookingEnabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 12,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Widget actions = FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _RoundAction(
                    icon: LucideIcons.sparkles,
                    label: 'Mở trợ lý AI',
                    onPressed: onAssistant,
                  ),
                  const SizedBox(width: 8),
                  _RoundAction(
                    icon: LucideIcons.messageCircle,
                    label: 'Mở tin nhắn',
                    onPressed: onMessages,
                  ),
                ],
              ),
            );
            final Widget booking = PrimaryButton(
              label: bookingLabel,
              onPressed: bookingEnabled ? onBooking : null,
            );
            if (constraints.maxWidth < 250) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[actions, const SizedBox(height: 8), booking],
              );
            }
            return Row(
              children: <Widget>[
                actions,
                const SizedBox(width: 10),
                Expanded(child: booking),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox.square(
        dimension: 52,
        child: IconButton(
          onPressed: onPressed,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.ink,
            side: const BorderSide(color: AppColors.ink),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: Icon(icon, size: 20),
        ),
      ),
    );
  }
}
