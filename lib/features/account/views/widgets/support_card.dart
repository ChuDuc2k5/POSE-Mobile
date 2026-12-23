import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/pressable.dart';

class SupportCard extends StatefulWidget {
  const SupportCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  State<SupportCard> createState() => _SupportCardState();
}

class _SupportCardState extends State<SupportCard> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: widget.title,
      onTap: widget.onTap,
      child: FocusableActionDetector(
        onFocusChange: (bool value) => setState(() => _focused = value),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap();
              return null;
            },
          ),
        },
        child: HoverLift(
          child: Pressable(
            onPressedStateChanged: (bool value) =>
                setState(() => _pressed = value),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.fast),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _pressed ? AppColors.stone : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  border: Border.all(
                    color: _focused ? AppColors.accent : AppColors.line,
                    width: _focused ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Icon(widget.icon, color: AppColors.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(widget.title, style: AppTextStyles.label),
                          const SizedBox(height: 4),
                          Text(widget.subtitle, style: AppTextStyles.caption),
                        ],
                      ),
                    ),
                    const Icon(
                      LucideIcons.chevronRight,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
