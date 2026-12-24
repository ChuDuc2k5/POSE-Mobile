import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../auth/controllers/session_controller.dart';
import '../../../auth/models/role.dart';
import '../../models/profile.dart';
import '../../models/phone_format.dart';
import 'avatar_sheet.dart';
import 'profile_avatar.dart';
import 'profile_status_pill.dart';

class ProfileCard extends StatelessWidget {
  const ProfileCard({
    super.key,
    required this.profile,
    required this.session,
    required this.name,
    this.error,
    this.onRetry,
  });

  final Profile? profile;
  final SessionController session;
  final String name;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final Profile? current = profile;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ProfileAvatar(
                profile: current,
                initials: initials(name, session.email),
                onCamera: () => showAvatarSheet(context),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      name,
                      style: AppTextStyles.title.copyWith(fontSize: 20),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      session.email ?? '',
                      style: AppTextStyles.body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (session.role == UserRole.sales)
                      const Text('Nhân viên Sales', style: AppTextStyles.label),
                  ],
                ),
              ),
            ],
          ),
          if (current != null) ...<Widget>[
            const SizedBox(height: 12),
            _phone(context, current),
            const SizedBox(height: 14),
            SecondaryButton(
              label: 'Chỉnh sửa',
              onPressed: () => context.push(AppRoutePaths.profile),
            ),
          ],
          if (current == null && error != null) ...<Widget>[
            const SizedBox(height: 14),
            Text(error!, style: AppTextStyles.body),
            const SizedBox(height: 12),
            SecondaryButton(label: 'Thử lại', onPressed: onRetry),
          ],
        ],
      ),
    );
  }

  Widget _phone(BuildContext context, Profile current) {
    if (current.phone.isEmpty) {
      return LinkButton(
        // Lines the text up with the card, the touch area stays 48 px high.
        style: TextButton.styleFrom(padding: EdgeInsets.zero),
        onPressed: () => context.push(AppRoutePaths.phone),
        child: const Text('Thêm số điện thoại', style: AppTextStyles.link),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(formatPhone(current.phone), style: AppTextStyles.body),
        ProfileStatusPill(
          label: current.phoneVerified ? 'Đã xác minh' : 'Chưa xác minh',
          success: current.phoneVerified,
        ),
      ],
    );
  }

  static String initials(String name, String? email) {
    final List<String> parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String value) => value.isNotEmpty)
        .toList();
    if (parts.length > 1) {
      return '${parts.first.characters.first}${parts.last.characters.first}'
          .toUpperCase();
    }
    return (parts.isNotEmpty
            ? parts.first
            : (email?.isNotEmpty == true ? email! : '?'))
        .characters
        .take(2)
        .toString()
        .toUpperCase();
  }
}

class ProfileSkeleton extends StatefulWidget {
  const ProfileSkeleton({super.key});

  @override
  State<ProfileSkeleton> createState() => _ProfileSkeletonState();
}

class _ProfileSkeletonState extends State<ProfileSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, _) {
        final double value = AppMotion.reduced(context)
            ? 0
            : Curves.easeInOut.transform(_pulse.value);
        final Color color = Color.lerp(
          AppColors.stone,
          AppColors.surface,
          value,
        )!;
        return Container(
          height: 190,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const _SkeletonBlock(width: 72, height: 72, circle: true),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _SkeletonBlock(width: 150, height: 22),
                    SizedBox(height: 10),
                    _SkeletonBlock(width: 190, height: 16),
                    SizedBox(height: 10),
                    _SkeletonBlock(width: 120, height: 16),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.width,
    required this.height,
    this.circle = false,
  });

  final double width;
  final double height;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.sand,
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(6),
        ),
      ),
    );
  }
}
