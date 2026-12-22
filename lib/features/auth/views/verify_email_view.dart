import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../controllers/verify_email_controller.dart';
import 'widgets/auth_alert.dart';
import 'widgets/auth_page.dart';
import 'widgets/mono_label.dart';
import 'widgets/round_back_button.dart';

class VerifyEmailView extends StatefulWidget {
  const VerifyEmailView({super.key});

  @override
  State<VerifyEmailView> createState() => _VerifyEmailViewState();
}

class _VerifyEmailViewState extends State<VerifyEmailView> {
  bool redirected = false;

  @override
  Widget build(BuildContext context) {
    final VerifyEmailController controller = context
        .watch<VerifyEmailController>();
    if (controller.email.isEmpty && !redirected) {
      redirected = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.go(
            AppRoutePaths.signIn,
            extra: const AuthNavigationExtra(direction: AuthPageDirection.back),
          );
        }
      });
    }
    final String countdown = controller.seconds == 0
        ? 'GỬI LẠI EMAIL'
        : 'GỬI LẠI SAU 00:${controller.seconds.toString().padLeft(2, '0')}';
    return AuthPage(
      busy: controller.busy,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.sizeOf(context).height - 44,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: AuthBusyDimmed(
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
            ),
            const SizedBox(height: 70),
            const Entrance(
              index: 0,
              pop: true,
              child: AuthBusyDimmed(
                child: SizedBox(
                  width: 104,
                  height: 104,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LucideIcons.mail,
                      color: AppColors.accent,
                      size: 32,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Entrance(
              index: 1,
              child: AuthBusyDimmed(child: MonoLabel('XÁC MINH')),
            ),
            const SizedBox(height: 8),
            const Entrance(
              index: 1,
              child: AuthBusyDimmed(
                child: Text(
                  'Kiểm tra hộp thư của bạn',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.heading,
                ),
              ),
            ),
            const SizedBox(height: 8),
            const Entrance(
              index: 1,
              child: AuthBusyDimmed(
                child: Text(
                  'Xác minh email để hoàn tất đăng ký và bắt đầu hành trình của bạn.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body,
                ),
              ),
            ),
            const SizedBox(height: 10),
            AuthBusyDimmed(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.stone,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(controller.email, style: AppTextStyles.label),
              ),
            ),
            const SizedBox(height: 60),
            Entrance(
              index: 2,
              child: AuthBusyDimmed(
                active: controller.openingInbox || controller.busy,
                child: PrimaryButton(
                  label: 'Mở ứng dụng email',
                  loading: controller.openingInbox || controller.busy,
                  onPressed: controller.openInbox,
                ),
              ),
            ),
            if (controller.successMessage != null) ...<Widget>[
              const SizedBox(height: 12),
              AuthBusyDimmed(
                child: AuthAlert(
                  message: controller.successMessage!,
                  success: true,
                ),
              ),
            ],
            if (controller.error != null) ...<Widget>[
              const SizedBox(height: 12),
              AuthBusyDimmed(child: AuthAlert(message: controller.error!)),
            ],
            const SizedBox(height: 12),
            Entrance(
              index: 3,
              child: Column(
                children: <Widget>[
                  if (controller.seconds == 0)
                    AuthBusyDimmed(
                      child: TextButton.icon(
                        onPressed: controller.busy ? null : controller.resend,
                        icon: const Icon(LucideIcons.mail, size: 16),
                        label: const Text('Gửi lại email xác minh'),
                      ),
                    )
                  else
                    AuthBusyDimmed(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: <Widget>[
                          const Icon(LucideIcons.mail, size: 16),
                          const SizedBox(width: 8),
                          const Flexible(child: Text('Gửi lại email xác minh')),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.stone,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              countdown,
                              style: AppTextStyles.mono(fontSize: 9),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Entrance(
              index: 4,
              child: AuthBusyDimmed(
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
          ],
        ),
      ),
    );
  }
}
