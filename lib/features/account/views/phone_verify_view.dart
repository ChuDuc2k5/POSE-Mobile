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
import '../../../core/widgets/sub_page_bar.dart';
import '../controllers/phone_verify_controller.dart';
import '../controllers/profile_controller.dart';
import '../services/account_service.dart';
import 'widgets/countdown_label.dart';
import 'widgets/otp_code_input.dart';
import 'widgets/phone_number_field.dart';
import 'widgets/phone_status_pill.dart';

class PhoneVerifyView extends StatelessWidget {
  const PhoneVerifyView({super.key, this.clock, this.timerFactory});

  final PhoneClock? clock;
  final PhoneTimerFactory? timerFactory;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PhoneVerifyController(
        context.read<AccountService>(),
        context.read<ProfileController>(),
        clock: clock,
        timerFactory: timerFactory,
      ),
      child: const _PhoneBody(),
    );
  }
}

class _PhoneBody extends StatefulWidget {
  const _PhoneBody();

  @override
  State<_PhoneBody> createState() => _PhoneBodyState();
}

class _PhoneBodyState extends State<_PhoneBody> with WidgetsBindingObserver {
  bool _observing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
      // It may notify at once when the profile is already known, which is not
      // allowed while the page is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<PhoneVerifyController>().ensureProfile();
      });
    }
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<PhoneVerifyController>().refreshCountdown();
    }
  }

  @override
  Widget build(BuildContext context) {
    final PhoneVerifyController controller = context
        .watch<PhoneVerifyController>();
    return PopScope<void>(
      canPop: controller.step != 2,
      onPopInvokedWithResult: (bool didPop, _) {
        if (!didPop && controller.step == 2) controller.back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageBar(
                title: 'Xác minh số điện thoại',
                onBack: controller.step == 2 ? controller.back : null,
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: <Widget>[
                    Text(
                      'BƯỚC ${controller.step} / 2',
                      style: AppTextStyles.mono(color: AppColors.accent),
                    ),
                    const SizedBox(height: AppSpacing.gap),
                    Text(
                      controller.step == 1
                          ? 'Cập nhật số điện thoại'
                          : 'Nhập mã xác minh',
                      style: AppTextStyles.heading,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      controller.step == 1
                          ? 'Chuyên viên TERAVA sẽ liên hệ qua số này. Mã xác minh gửi qua SMS.'
                          : 'Mã 6 số đã gửi tới ${PhoneVerifyController.formatInternational(controller.phone)}.',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 24),
                    if (controller.step == 1)
                      _stepOne(controller)
                    else if (controller.success == null)
                      _stepTwo(controller)
                    else
                      _success(controller),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepOne(PhoneVerifyController controller) {
    if (controller.isAlreadyVerified) {
      return Entrance(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Số điện thoại hiện tại', style: AppTextStyles.label),
            const SizedBox(height: 8),
            Text(
              PhoneVerifyController.formatInternational(controller.phone),
              style: AppTextStyles.heading.copyWith(fontSize: 22),
            ),
            const SizedBox(height: 12),
            const PhoneStatusPill(),
            const SizedBox(height: 16),
            LinkButton(
              onPressed: controller.beginEditing,
              child: const Text('Đổi số khác', style: AppTextStyles.link),
            ),
          ],
        ),
      );
    }
    final bool valid =
        PhoneVerifyController.normalize(controller.phone) != null;
    return Column(
      children: <Widget>[
        PhoneNumberField(
          value: controller.phone,
          error: controller.error,
          onChanged: controller.setPhone,
          onFocusLost: controller.validatePhone,
          enabled: !controller.loading,
          autofocus: controller.phone.isEmpty,
        ),
        const SizedBox(height: AppSpacing.gap),
        PrimaryButton(
          label: 'Gửi mã',
          onPressed: valid && !controller.loading ? controller.send : null,
          loading: controller.loading,
        ),
      ],
    );
  }

  Widget _stepTwo(PhoneVerifyController controller) {
    final Duration remaining = controller.resendRemaining;
    return Column(
      children: <Widget>[
        OtpCodeInput(
          value: controller.code,
          shakeNonce: controller.shakeNonce,
          onChanged: controller.setCodeFromInput,
        ),
        if (controller.error != null) ...<Widget>[
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              controller.error!,
              style: AppTextStyles.caption.copyWith(color: AppColors.accent),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.gap),
        PrimaryButton(
          label: 'Xác minh',
          onPressed: controller.code.length == 6 && !controller.loading
              ? controller.verify
              : null,
          loading: controller.loading,
        ),
        LinkButton(
          onPressed: controller.canResend && !controller.loading
              ? controller.resend
              : null,
          child: Text(
            controller.canResend
                ? 'Gửi lại mã'
                : 'Gửi lại mã sau ${formatCountdown(remaining)}',
            style: AppTextStyles.link,
          ),
        ),
      ],
    );
  }

  Widget _success(PhoneVerifyController controller) {
    return Entrance(
      pop: true,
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
                padding: EdgeInsets.all(22),
                child: Icon(
                  LucideIcons.check,
                  color: AppColors.success,
                  size: 44,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Đã xác minh số điện thoại',
            style: AppTextStyles.heading,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            PhoneVerifyController.formatInternational(controller.phone),
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 12),
          const PhoneStatusPill(),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Xong',
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }
}
