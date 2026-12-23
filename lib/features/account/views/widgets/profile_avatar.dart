import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/motion_icon_button.dart';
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
      width: size + 12,
      height: size + 12,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          AvatarPhoto(url: profile?.avatarUrl, initials: initials, size: size),
          if (onCamera != null)
            Positioned(
              right: -2,
              bottom: -2,
              child: MotionIconButton(
                icon: LucideIcons.camera,
                label: 'Đổi ảnh đại diện',
                onPressed: onCamera,
                size: 40,
                filled: true,
              ),
            ),
        ],
      ),
    );
  }
}
