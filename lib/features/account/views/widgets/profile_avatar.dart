import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/pressable.dart';
import '../../models/profile.dart';
import 'avatar_photo.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.profile,
    required this.initials,
    this.size = 72,
    this.onCamera,
  });
  final Profile? profile;
  final String initials;
  final double size;
  final VoidCallback? onCamera;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 20,
      height: size + 20,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AvatarPhoto(url: profile?.avatarUrl, initials: initials, size: size),
          if (onCamera != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: _CameraBadge(
                icon: LucideIcons.camera,
                label: 'Đổi ảnh đại diện',
                onPressed: onCamera!,
                visualSize: size <= 72 ? 28 : 36,
              ),
            ),
        ],
      ),
    );
  }
}

class _CameraBadge extends StatefulWidget {
  const _CameraBadge({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.visualSize,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final double visualSize;

  @override
  State<_CameraBadge> createState() => _CameraBadgeState();
}

class _CameraBadgeState extends State<_CameraBadge> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: widget.label,
      onTap: widget.onPressed,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: FocusableActionDetector(
          onShowFocusHighlight: (bool value) =>
              setState(() => _focused = value),
          shortcuts: <ShortcutActivator, Intent>{
            const SingleActivator(LogicalKeyboardKey.enter):
                const ActivateIntent(),
            const SingleActivator(LogicalKeyboardKey.space):
                const ActivateIntent(),
          },
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onPressed();
                return null;
              },
            ),
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPressed,
            child: Pressable(
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.fast),
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: _hovered || _focused
                      ? const <BoxShadow>[
                          BoxShadow(
                            color: Color(0x30000000),
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : const <BoxShadow>[],
                ),
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  width: widget.visualSize,
                  height: widget.visualSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _hovered ? AppColors.deep : AppColors.ink,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.surface, width: 2),
                  ),
                  child: Icon(
                    widget.icon,
                    color: AppColors.onDark,
                    size: widget.visualSize <= 28 ? 14 : 16,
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
