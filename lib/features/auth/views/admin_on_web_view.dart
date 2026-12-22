import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../controllers/session_controller.dart';
import 'widgets/status_screen.dart';

class AdminOnWebView extends StatelessWidget {
  const AdminOnWebView({super.key, this.message, this.onPrimary});

  final String? message;
  final VoidCallback? onPrimary;

  @override
  Widget build(BuildContext context) {
    final VoidCallback backToSignIn =
        onPrimary ??
        () {
          context.read<SessionController>().acknowledgeFailure();
          context.go(AppRoutePaths.signIn);
        };
    return StatusScreen(
      onBack: backToSignIn,
      icon: LucideIcons.monitor,
      title: 'Vui lòng dùng bản web',
      message: message ?? 'Tài khoản quản trị chỉ sử dụng trên web.',
      primaryLabel: 'Quay lại đăng nhập',
      onPrimary: backToSignIn,
      iconBackground: AppColors.stone,
      iconColor: AppColors.ink,
    );
  }
}
