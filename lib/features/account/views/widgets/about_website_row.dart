import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/pressable.dart';

class AboutWebsiteRow extends StatefulWidget {
  const AboutWebsiteRow({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  State<AboutWebsiteRow> createState() => _AboutWebsiteRowState();
}

class _AboutWebsiteRowState extends State<AboutWebsiteRow> {
  bool _pressed = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      label: 'Website',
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: _pressed ? AppColors.stone : AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radius),
                  border: Border.all(
                    color: _focused ? AppColors.accent : AppColors.line,
                    width: _focused ? 1.5 : 1,
                  ),
                ),
                child: const Row(
                  children: <Widget>[
                    Expanded(
                      child: Text('Website', style: AppTextStyles.label),
                    ),
                    Icon(LucideIcons.externalLink, color: AppColors.muted),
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
