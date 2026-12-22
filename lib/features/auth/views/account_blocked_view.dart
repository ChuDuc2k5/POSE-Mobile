import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/session_controller.dart';
import 'widgets/status_screen.dart';

class AccountBlockedView extends StatelessWidget {
  const AccountBlockedView({
    super.key,
    this.message,
    this.onPrimary,
    this.onSecondary,
  });

  final String? message;
  final VoidCallback? onPrimary;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final VoidCallback useOtherAccount =
        onSecondary ??
        () {
          context.read<SessionController>().acknowledgeFailure();
          context.go(AppRoutePaths.signIn);
        };
    return StatusScreen(
      onBack: useOtherAccount,
      icon: LucideIcons.shieldX,
      title: 'Không thể truy cập tài khoản',
      message:
          message ?? 'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
      primaryLabel: 'Liên hệ hỗ trợ',
      onPrimary:
          onPrimary ?? () => launchUrl(Uri.parse(const AppConfig().webBaseUrl)),
      secondaryLabel: 'Đăng nhập tài khoản khác',
      onSecondary: useOtherAccount,
      iconBackground: AppColors.accentSoft,
      iconColor: AppColors.accent,
    );
  }
}
