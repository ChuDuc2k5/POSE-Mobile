import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/social_button.dart';
import '../../controllers/auth_state.dart';
import '../../controllers/social_auth_controller.dart';
import 'auth_page.dart';

class AuthSocialButtons extends StatelessWidget {
  const AuthSocialButtons({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onStart,
  });

  final SocialAuthController controller;

  /// False while another sign-in method is waiting for the server.
  final bool enabled;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        AuthBusyDimmed(
          active: controller.activeMethod == AuthMethod.google,
          child: SocialButton(
            provider: 'Google',
            loading: controller.activeMethod == AuthMethod.google,
            disabled:
                !enabled ||
                controller.busy ||
                controller.isDisabled(AuthMethod.google),
            onPressed: () => _start(context, AuthMethod.google),
          ),
        ),
        const SizedBox(height: 10),
        AuthBusyDimmed(
          active: controller.activeMethod == AuthMethod.facebook,
          child: SocialButton(
            provider: 'Facebook',
            loading: controller.activeMethod == AuthMethod.facebook,
            disabled:
                !enabled ||
                controller.busy ||
                controller.isDisabled(AuthMethod.facebook),
            onPressed: () => _start(context, AuthMethod.facebook),
          ),
        ),
      ],
    );
  }

  Future<void> _start(BuildContext context, AuthMethod method) async {
    onStart?.call();
    final bool success = await controller.signIn(method);
    if (!success &&
        controller.wasCancelled &&
        controller.feedback != null &&
        context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(controller.feedback!)));
    }
  }
}
