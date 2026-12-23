import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/services/email_inbox_launcher.dart';
import '../controllers/password_reset_controller.dart';
import 'widgets/countdown_label.dart';
import 'widgets/password_reset_card.dart';

class ChangePasswordView extends StatelessWidget {
  const ChangePasswordView({
    super.key,
    this.inboxLauncher = const PlatformEmailInboxLauncher(),
    this.clock,
    this.timerFactory,
  });

  final EmailInboxLauncher inboxLauncher;
  final PasswordClock? clock;
  final PasswordTimerFactory? timerFactory;

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.read<SessionController>();
    return ChangeNotifierProvider(
      create: (_) => PasswordResetController(
        session.api,
        inboxLauncher,
        session.email ?? '',
        clock: clock,
        timerFactory: timerFactory,
      ),
      child: const _PasswordBody(),
    );
  }
}

class _PasswordBody extends StatelessWidget {
  const _PasswordBody();

  @override
  Widget build(BuildContext context) {
    final PasswordResetController controller = context
        .watch<PasswordResetController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Đổi mật khẩu'),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.page),
                children: <Widget>[
                  Text(
                    'BẢO MẬT',
                    style: AppTextStyles.mono(color: AppColors.accent),
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  Text('Đổi mật khẩu qua email', style: AppTextStyles.heading),
                  const SizedBox(height: 8),
                  Text(
                    'TERAVA sẽ gửi liên kết đặt lại mật khẩu tới ${controller.email}. Mở liên kết để tạo mật khẩu mới.',
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.gap),
                  PasswordResetCard(email: controller.email),
                  const SizedBox(height: 24),
                  Semantics(
                    liveRegion: true,
                    child: controller.message == null
                        ? PrimaryButton(
                            label: 'Gửi liên kết',
                            onPressed: controller.loading
                                ? null
                                : controller.send,
                            loading: controller.loading,
                          )
                        : _success(context, controller),
                  ),
                  if (controller.error != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        controller.error!,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Đăng nhập bằng Google? Bạn cũng có thể tạo mật khẩu theo cách này.',
                    style: AppTextStyles.body,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _success(BuildContext context, PasswordResetController controller) {
    final Duration remaining = controller.retryRemaining;
    return Entrance(
      child: Column(
        children: <Widget>[
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: AppMotion.duration(context, AppMotion.entrance),
            curve: AppMotion.pop,
            builder: (BuildContext context, double value, Widget? child) =>
                Transform.scale(scale: value, child: child),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Icon(
                  LucideIcons.check,
                  color: AppColors.success,
                  size: 36,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Semantics(
            liveRegion: true,
            child: Text(controller.message!, style: AppTextStyles.body),
          ),
          const SizedBox(height: 16),
          SecondaryButton(
            label: 'Mở hộp thư',
            onPressed: () async {
              final bool opened = await controller.openInbox();
              if (!opened && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(controller.error!)));
              }
            },
          ),
          LinkButton(
            onPressed: controller.canResend ? controller.send : null,
            child: Text(
              controller.canResend
                  ? 'Gửi lại'
                  : 'Gửi lại sau ${formatCountdown(remaining)}',
              style: AppTextStyles.link,
            ),
          ),
        ],
      ),
    );
  }
}
