import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../property/models/property.dart';
import '../../../property/services/property_service.dart';

class ChatPropertyLink extends StatelessWidget {
  const ChatPropertyLink({
    super.key,
    required this.label,
    required this.onPressed,
    required this.child,
  });

  final String label;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      onTap: onPressed,
      child: ExcludeSemantics(
        child: LinkButton(
          onPressed: onPressed,
          style: const ButtonStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.zero),
            minimumSize: WidgetStatePropertyAll(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: child,
        ),
      ),
    );
  }
}

class ChatFavoriteLabel extends StatelessWidget {
  const ChatFavoriteLabel({
    super.key,
    required this.saved,
    this.busy = false,
    this.version = 0,
  });

  final bool saved;
  final bool busy;
  final int version;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.fast),
          transitionBuilder: (Widget child, Animation<double> animation) =>
              ScaleTransition(
                scale: CurvedAnimation(parent: animation, curve: AppMotion.pop),
                child: child,
              ),
          child: Icon(
            LucideIcons.heart,
            key: ValueKey<int>(version),
            size: 16,
            fill: saved ? 1 : 0,
            color: saved ? AppColors.accent : AppColors.ink,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            busy
                ? 'Đang lưu…'
                : saved
                ? 'Đã lưu'
                : 'Lưu',
          ),
        ),
      ],
    );
  }
}

class ChatPropertyNumberBadge extends StatelessWidget {
  const ChatPropertyNumberBadge(this.number, {super.key});

  final int number;

  @override
  Widget build(BuildContext context) => Container(
    width: 28,
    height: 28,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: AppColors.ink,
      shape: BoxShape.circle,
    ),
    child: Text(
      '$number',
      style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
    ),
  );
}

class ChatPropertyStatusPill extends StatelessWidget {
  const ChatPropertyStatusPill({
    super.key,
    required this.label,
    required this.available,
  });

  final String label;
  final bool available;

  @override
  Widget build(BuildContext context) {
    final Color color = available ? AppColors.success : AppColors.accent;
    return Container(
      constraints: const BoxConstraints(maxWidth: 150),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: available ? AppColors.successSoft : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.caption.copyWith(color: color),
      ),
    );
  }
}

class ChatPropertyInfoLine extends StatelessWidget {
  const ChatPropertyInfoLine({
    super.key,
    required this.icon,
    required this.value,
    this.visible = true,
  });

  final IconData icon;
  final String value;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible || value.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }
}

/// A short fact that shares its line with the other ones.
class ChatPropertyFact extends StatelessWidget {
  const ChatPropertyFact({super.key, required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      Icon(icon, size: 14, color: AppColors.muted),
      const SizedBox(width: 5),
      Flexible(child: Text(value, style: AppTextStyles.caption)),
    ],
  );
}

String? propertyCoverUrl(BuildContext context, Property property) {
  return property.coverId == null
      ? null
      : context.read<PropertyService>().imageUrl(property.coverId!);
}
