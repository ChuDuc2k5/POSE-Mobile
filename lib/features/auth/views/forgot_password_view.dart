import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../controllers/forgot_password_controller.dart';
import 'widgets/auth_alert.dart';
import 'widgets/auth_page.dart';
import 'widgets/mono_label.dart';
import 'widgets/round_back_button.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final TextEditingController email = TextEditingController();
  bool submitted = false;

  @override
  void dispose() {
    email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ForgotPasswordController controller = context
        .watch<ForgotPasswordController>();
    return AuthPage(
      busy: controller.busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AuthBusyDimmed(
            child: RoundBackButton(
              enabled: !controller.busy,
              onPressed: () => context.go(
                AppRoutePaths.signIn,
                extra: const AuthNavigationExtra(
                  direction: AuthPageDirection.back,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Entrance(
            index: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const AuthBusyDimmed(child: MonoLabel('KHÔI PHỤC')),
                const SizedBox(height: 8),
                const AuthBusyDimmed(
                  child: Text('Quên mật khẩu', style: AppTextStyles.heading),
                ),
                const SizedBox(height: 6),
                const AuthBusyDimmed(
                  child: Text(
                    'Nhập email đã đăng ký, TERAVA sẽ gửi liên kết để bạn đặt lại mật khẩu.',
                    style: AppTextStyles.body,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          if (controller.successMessage != null) ...<Widget>[
            AuthBusyDimmed(
              child: AuthAlert(
                message: controller.successMessage!,
                success: true,
              ),
            ),
            const SizedBox(height: 16),
          ],
          Entrance(
            index: 1,
            child: AuthBusyDimmed(
              child: AppField(
                label: 'Địa chỉ email',
                controller: email,
                icon: LucideIcons.mail,
                hint: 'ban@example.com',
                keyboardType: TextInputType.emailAddress,
                error: controller.emailError,
              ),
            ),
          ),
          if (controller.formError != null) ...<Widget>[
            const SizedBox(height: 12),
            AuthBusyDimmed(child: AuthAlert(message: controller.formError!)),
          ],
          const SizedBox(height: 16),
          Entrance(
            index: 2,
            child: AuthBusyDimmed(
              active: controller.busy,
              child: PrimaryButton(
                label: submitted ? 'Gửi lại liên kết' : 'Gửi liên kết đặt lại',
                showArrow: true,
                loading: controller.busy,
                onPressed: () async {
                  final bool success = await controller.submit(email.text);
                  if (success && mounted) {
                    setState(() => submitted = true);
                  }
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          Entrance(
            index: 3,
            child: AuthBusyDimmed(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SvgPicture.asset(
                      'assets/images/google_logo.svg',
                      width: 20,
                      height: 20,
                      semanticsLabel: 'Google',
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Nếu bạn dùng Google, hãy tiếp tục đăng nhập bằng Google.',
                        style: AppTextStyles.caption,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Entrance(
            index: 4,
            child: AuthBusyDimmed(
              child: Center(
                child: LinkButton(
                  onPressed: controller.busy
                      ? null
                      : () => context.go(
                          AppRoutePaths.signIn,
                          extra: const AuthNavigationExtra(
                            direction: AuthPageDirection.back,
                          ),
                        ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      MotionLinkArrow(direction: LinkArrowDirection.left),
                      SizedBox(width: 6),
                      Flexible(child: Text('Quay lại đăng nhập')),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
