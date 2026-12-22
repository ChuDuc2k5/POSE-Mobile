import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../controllers/auth_state.dart';
import '../controllers/sign_up_controller.dart';
import '../controllers/social_auth_controller.dart';
import 'widgets/auth_alert.dart';
import 'widgets/auth_divider.dart';
import 'widgets/auth_page.dart';
import 'widgets/auth_top_bar.dart';
import 'widgets/password_strength.dart';
import 'widgets/social_auth_gate.dart';
import 'widgets/social_buttons.dart';
import 'widgets/terms_checkbox.dart';

export 'widgets/password_strength.dart';

class SignUpView extends StatefulWidget {
  const SignUpView({super.key, this.initialSignUp});

  final bool? initialSignUp;

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final TextEditingController name = TextEditingController();
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirmation = TextEditingController();
  bool terms = false;
  bool _submittedOnce = false;
  bool _hideTermsError = false;
  bool obscurePassword = true;
  bool obscureConfirmation = true;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SignUpController signUp = context.watch<SignUpController>();
    final SocialAuthController social = context.watch<SocialAuthController>();
    final bool busy = signUp.busy || social.busy;
    return SocialAuthGate(
      controller: social,
      onReset: social.reset,
      onOpenSignUp: () => context.go(AppRoutePaths.signUp),
      onRetryFacebook: () {
        social.reset();
        social.setTerms(true);
        social.signIn(AuthMethod.facebook);
      },
      onContinueGoogle: () {
        social.reset();
        social.setTerms(true);
        social.signIn(AuthMethod.google);
      },
      child: AuthPage(
        busy: busy,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AuthBusyDimmed(
                child: AuthTopBar(
                  signUp: true,
                  initialSignUp: widget.initialSignUp,
                  enabled: !busy,
                  onBack: () => context.go(
                    AppRoutePaths.welcome,
                    extra: const AuthNavigationExtra(
                      direction: AuthPageDirection.back,
                    ),
                  ),
                  onChanged: (bool signUpTab) {
                    if (!signUpTab) {
                      context.go(
                        AppRoutePaths.signIn,
                        extra: const AuthNavigationExtra(initialSignUp: true),
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: 28),
              Entrance(
                index: 0,
                child: AuthBusyDimmed(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Bắt đầu cùng TERAVA', style: AppTextStyles.heading),
                      const SizedBox(height: 4),
                      Text(
                        'Một tài khoản, nhiều kết nối. Tạo tài khoản khách hàng của bạn chỉ với vài bước.',
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ),
              ),
              if (social.formError != null) ...<Widget>[
                const SizedBox(height: 16),
                AuthAlert(message: social.formError!),
              ],
              const SizedBox(height: 20),
              Entrance(
                index: 1,
                child: Column(
                  children: <Widget>[
                    AuthBusyDimmed(
                      child: AppField(
                        label: 'Họ và tên',
                        controller: name,
                        icon: LucideIcons.userRound,
                        hint: 'Nguyễn Minh Anh',
                        error: signUp.nameError,
                        autofillHints: const <String>[AutofillHints.name],
                        enabled: !social.busy && !signUp.busy,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AuthBusyDimmed(
                      child: AppField(
                        label: 'Địa chỉ email',
                        controller: email,
                        icon: LucideIcons.mail,
                        hint: 'ban@example.com',
                        keyboardType: TextInputType.emailAddress,
                        error: signUp.emailError,
                        autofillHints: const <String>[AutofillHints.email],
                        enabled: !social.busy && !signUp.busy,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AuthBusyDimmed(
                      child: AppField(
                        label: 'Mật khẩu',
                        controller: password,
                        icon: LucideIcons.lockKeyhole,
                        hint: 'Tối thiểu 12 ký tự',
                        obscure: obscurePassword,
                        toggle: () =>
                            setState(() => obscurePassword = !obscurePassword),
                        error: signUp.passwordError,
                        autofillHints: const <String>[
                          AutofillHints.newPassword,
                        ],
                        enabled: !social.busy && !signUp.busy,
                      ),
                    ),
                    AuthBusyDimmed(child: PasswordStrength(password: password)),
                    const SizedBox(height: 12),
                    AuthBusyDimmed(
                      child: AppField(
                        label: 'Nhập lại mật khẩu',
                        controller: confirmation,
                        icon: LucideIcons.lockKeyhole,
                        hint: 'Nhập lại mật khẩu',
                        obscure: obscureConfirmation,
                        toggle: () => setState(
                          () => obscureConfirmation = !obscureConfirmation,
                        ),
                        onSubmitted: () => _submit(signUp),
                        error: signUp.confirmPasswordError,
                        enabled: !social.busy && !signUp.busy,
                      ),
                    ),
                    const SizedBox(height: 10),
                    AuthBusyDimmed(
                      child: TermsCheckbox(
                        value: terms,
                        error: _hideTermsError || signUp.formError != null
                            ? null
                            : signUp.termsError,
                        onChanged: (bool value) =>
                            setState(() => terms = value),
                        onTerms: _openTerms,
                        onPrivacy: _openTerms,
                      ),
                    ),
                    if (signUp.formError != null) ...<Widget>[
                      const SizedBox(height: 12),
                      AuthBusyDimmed(
                        child: AuthAlert(message: signUp.formError!),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Entrance(
                index: 2,
                child: AuthBusyDimmed(
                  active: signUp.busy,
                  child: PrimaryButton(
                    label: 'Tạo tài khoản',
                    loading: signUp.busy,
                    showArrow: true,
                    onPressed: busy ? null : () => _submit(signUp),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const AuthBusyDimmed(
                child: AuthDivider(label: 'hoặc đăng ký với'),
              ),
              const SizedBox(height: 14),
              Entrance(
                index: 3,
                child: Column(
                  children: <Widget>[
                    AuthSocialButtons(
                      controller: social,
                      enabled: !signUp.busy,
                      onStart: signUp.clearFormError,
                    ),
                    const SizedBox(height: 14),
                    AuthBusyDimmed(
                      child: TermsCheckbox(
                        value: social.termsAccepted,
                        error: social.termsError,
                        compact: true,
                        social: true,
                        onChanged: social.busy ? (_) {} : social.setTerms,
                        onTerms: _openTerms,
                        onPrivacy: _openTerms,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Entrance(
                index: 4,
                child: AuthBusyDimmed(
                  child: Center(
                    child: LinkButton(
                      onPressed: busy
                          ? null
                          : () => context.go(
                              AppRoutePaths.signIn,
                              extra: const AuthNavigationExtra(
                                direction: AuthPageDirection.back,
                              ),
                            ),
                      child: const Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: <Widget>[
                          Text(
                            'Đã có tài khoản? ',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          Text('Đăng nhập', style: AppTextStyles.link),
                          SizedBox(width: 5),
                          MotionLinkArrow(direction: LinkArrowDirection.right),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit(SignUpController controller) async {
    context.read<SocialAuthController>().clearFormError();
    final bool hideTermsError = _submittedOnce;
    final bool acceptedTerms =
        terms || (_submittedOnce && controller.termsError != null);
    final bool success = await controller.submit(
      name.text,
      email.text,
      password.text,
      confirmation.text,
      acceptedTerms,
    );
    if (mounted) {
      setState(() {
        _submittedOnce = true;
        _hideTermsError = hideTermsError;
      });
    }
    if (success && mounted) {
      context.go(
        AppRoutePaths.verifyEmail,
        extra: AuthNavigationExtra(email: email.text),
      );
    }
  }

  Future<void> _openTerms() async {
    await launchUrl(Uri.parse('${const AppConfig().webBaseUrl}/terms'));
  }
}
