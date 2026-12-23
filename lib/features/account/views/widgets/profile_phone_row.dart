import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../models/profile.dart';
import '../../models/phone_format.dart';
import 'profile_status_pill.dart';

class ProfilePhoneRow extends StatelessWidget {
  const ProfilePhoneRow({super.key, required this.profile});

  final Profile? profile;

  @override
  Widget build(BuildContext context) {
    final String phone = profile?.phone ?? '';
    return LinkButton(
      onPressed: () => context.push(AppRoutePaths.phone),
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size.fromHeight(48)),
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8)),
        alignment: Alignment.centerLeft,
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          Text(
            phone.isEmpty ? 'Thêm số điện thoại' : formatPhone(phone),
            style: phone.isEmpty ? AppTextStyles.link : AppTextStyles.body,
          ),
          if (phone.isNotEmpty)
            ProfileStatusPill(
              label: profile!.phoneVerified ? 'Đã xác minh' : 'Chưa xác minh',
              success: profile!.phoneVerified,
            ),
          const Icon(LucideIcons.chevronRight, size: 18),
        ],
      ),
    );
  }
}
