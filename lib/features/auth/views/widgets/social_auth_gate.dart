import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/api_exception.dart';
import '../../controllers/auth_state.dart';
import '../../controllers/social_auth_controller.dart';
import '../account_blocked_view.dart';
import '../admin_on_web_view.dart';
import 'status_screen.dart';

class SocialAuthGate extends StatelessWidget {
  const SocialAuthGate({
    super.key,
    required this.controller,
    required this.child,
    required this.onReset,
    required this.onOpenSignUp,
    required this.onRetryFacebook,
    required this.onContinueGoogle,
  });

  final SocialAuthController controller;
  final Widget child;
  final VoidCallback onReset;
  final VoidCallback onOpenSignUp;
  final VoidCallback onRetryFacebook;
  final VoidCallback onContinueGoogle;

  @override
  Widget build(BuildContext context) {
    if (controller.stage == AuthStage.verifying) {
      return SocialProcessingScreen(
        provider: controller.activeMethod == AuthMethod.google
            ? 'Google'
            : 'Facebook',
      );
    }
    if (controller.stage == AuthStage.success &&
        controller.signedInUser != null) {
      return SocialSuccessScreen(
        provider: controller.completedMethod == AuthMethod.facebook
            ? 'Facebook'
            : 'Google',
        name: controller.signedInUser!.name,
        email: controller.signedInUser!.email,
      );
    }
    if (controller.failure == ApiFailureKind.facebookEmailRequired) {
      return StatusScreen(
        icon: LucideIcons.mailX,
        title: 'Chưa lấy được email từ Facebook',
        message: 'TERAVA cần email để tạo tài khoản và gửi thông tin lịch hẹn. Hãy cho phép chia sẻ email hoặc dùng cách khác.',
        primaryLabel: 'Thử lại với Facebook',
        onPrimary: onRetryFacebook,
        secondaryLabel: 'Đăng ký bằng email',
        onSecondary: onOpenSignUp,
        tertiary: TextButton.icon(
          onPressed: onContinueGoogle,
          icon: SvgPicture.asset(
            'assets/images/google_logo.svg',
            width: 18,
            height: 18,
          ),
          label: const Text('Tiếp tục với Google'),
        ),
        showBackButton: true,
        onBack: onReset,
      );
    }
    if (controller.failure == ApiFailureKind.forbiddenDisabled) {
      return AccountBlockedView(
        message: controller.formError,
        onSecondary: onReset,
      );
    }
    if (controller.failure == ApiFailureKind.forbiddenAdmin) {
      return AdminOnWebView(message: controller.formError, onPrimary: onReset);
    }
    return child;
  }
}
