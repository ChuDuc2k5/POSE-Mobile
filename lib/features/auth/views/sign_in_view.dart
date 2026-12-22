import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/link_button.dart';
import '../controllers/auth_state.dart';
import '../controllers/session_controller.dart';
import '../controllers/sign_in_controller.dart';
import '../controllers/social_auth_controller.dart';
import 'account_blocked_view.dart';
import 'admin_on_web_view.dart';
import 'widgets/auth_alert.dart';
import 'widgets/auth_divider.dart';
import 'widgets/auth_page.dart';
import 'widgets/auth_top_bar.dart';
import 'widgets/brand_tile.dart';
import 'widgets/social_auth_gate.dart';
import 'widgets/social_buttons.dart';
import 'widgets/terms_checkbox.dart';

class SignInView extends StatefulWidget {
  const SignInView({super.key, this.initialSignUp});

  final bool? initialSignUp;

  @override
  State<SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<SignInView> {
  final TextEditingController email = TextEditingController();
  final TextEditingController password = TextEditingController();
  bool obscure = true;
  String? restoreReason;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final String? reason = context.read<SessionController>().takeReason();
      if (reason != null) {
        setState(() => restoreReason = reason);
      }
    });
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final SignInController signIn = context.watch<SignInController>();
    final SocialAuthController social = context.watch<SocialAuthController>();
    if (signIn.failure == ApiFailureKind.forbiddenDisabled) {
      return AccountBlockedView(
        message:
            signIn.formError ??
            'Tài khoản đã bị vô hiệu hóa hoặc phiên không còn hợp lệ.',
        onSecondary: () {
          signIn.reset();
          context.read<SessionController>().acknowledgeFailure();
        },
      );
    }
    if (signIn.failure == ApiFailureKind.forbiddenAdmin) {
      return AdminOnWebView(
        message: signIn.formError ?? 'Tài khoản quản trị chỉ sử dụng trên web.',
        onPrimary: signIn.reset,
      );
    }
    final bool busy = signIn.busy || social.busy;
    return SocialAuthGate(
      controller: social,
      onReset: () {
        social.reset();
        signIn.reset();
        context.read<SessionController>().acknowledgeFailure();
      },
      onOpenSignUp: () {
        social.reset();
        context.go(AppRoutePaths.signUp);
      },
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AuthTopBar(
                      signUp: false,
                      initialSignUp: widget.initialSignUp,
                      enabled: !busy,
                      onBack: () => context.go(
                        AppRoutePaths.welcome,
                        extra: const AuthNavigationExtra(
                          direction: AuthPageDirection.back,
                        ),
                      ),
                      onChanged: (bool signUp) {
                        if (signUp) {
                          context.go(
                            AppRoutePaths.signUp,
                            extra: const AuthNavigationExtra(
                              initialSignUp: false,
                            ),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 28),
                    Entrance(
                      index: 0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const BrandTile(),
                          const SizedBox(height: 12),
                          Text(
                            'Chào mừng trở lại.',
                            style: AppTextStyles.heading,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Đăng nhập để tiếp tục hành trình kết nối và quản lý tài khoản của bạn.',
                            style: AppTextStyles.body,
                          ),
                          if (social.formError != null) ...<Widget>[
                            const SizedBox(height: 16),
                            AuthAlert(message: social.formError!),
                          ],
                          if (restoreReason != null) ...<Widget>[
                            const SizedBox(height: 16),
                            AuthAlert(message: restoreReason!),
                          ],
                          if (signIn.formError != null) ...<Widget>[
                            const SizedBox(height: 12),
                            AuthAlert(message: signIn.formError!),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Entrance(
                      index: 1,
                      child: Column(
                        children: <Widget>[
                          AppField(
                            label: 'Địa chỉ email',
                            controller: email,
                            icon: LucideIcons.mail,
                            hint: 'ban@example.com',
                            keyboardType: TextInputType.emailAddress,
                            error: signIn.emailError,
                            autofillHints: const <String>[AutofillHints.email],
                            enabled: !social.busy && !signIn.busy,
                          ),
                          AppField(
                            label: 'Mật khẩu',
                            controller: password,
                            icon: LucideIcons.lockKeyhole,
                            hint: 'Nhập mật khẩu của bạn',
                            obscure: obscure,
                            toggle: () => setState(() => obscure = !obscure),
                            onSubmitted: () => _submit(signIn),
                            error: signIn.passwordError,
                            autofillHints: const <String>[
                              AutofillHints.password,
                            ],
                            enabled: !social.busy && !signIn.busy,
                            trailingLabel: 'Quên mật khẩu?',
                            onTrailing: () =>
                                context.go(AppRoutePaths.forgotPassword),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Entrance(
                index: 2,
                child: AuthBusyDimmed(
                  active: signIn.busy,
                  child: PrimaryButton(
                    label: 'Đăng nhập',
                    loading: signIn.busy,
                    showArrow: true,
                    onPressed: busy ? null : () => _submit(signIn),
                  ),
                ),
              ),
              Entrance(
                index: 3,
                child: AuthBusyDimmed(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const SizedBox(height: 16),
                      const AuthDivider(),
                      const SizedBox(height: 14),
                      AuthSocialButtons(
                        controller: social,
                        enabled: !signIn.busy,
                        onStart: () {
                          signIn.clearFormError();
                          if (mounted) {
                            setState(() => restoreReason = null);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      TermsCheckbox(
                        value: social.termsAccepted,
                        error: social.termsError,
                        compact: true,
                        social: true,
                        onChanged: social.busy ? (_) {} : social.setTerms,
                        onTerms: _openTerms,
                        onPrivacy: _openTerms,
                      ),
                      Entrance(
                        index: 4,
                        child: Column(
                          children: <Widget>[
                            const SizedBox(height: 16),
                            Center(
                              child: LinkButton(
                                onPressed: busy
                                    ? null
                                    : () => context.go(AppRoutePaths.signUp),
                                child: const Wrap(
                                  alignment: WrapAlignment.center,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      'Chưa có tài khoản? ',
                                      style: TextStyle(color: AppColors.muted),
                                    ),
                                    Text(
                                      'Đăng ký ngay',
                                      style: AppTextStyles.link,
                                    ),
                                    SizedBox(width: 5),
                                    MotionLinkArrow(
                                      direction: LinkArrowDirection.right,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Center(
                              child: Text(
                                'Tài khoản nhân viên Sales do quản trị viên cấp, đăng nhập bằng email công ty.',
                                textAlign: TextAlign.center,
                                style: AppTextStyles.caption,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit(SignInController controller) async {
    context.read<SocialAuthController>().clearFormError();
    setState(() => restoreReason = null);
    await controller.signIn(email.text, password.text);
  }

  Future<void> _openTerms() async {
    await launchUrl(Uri.parse('${const AppConfig().webBaseUrl}/terms'));
  }
}
