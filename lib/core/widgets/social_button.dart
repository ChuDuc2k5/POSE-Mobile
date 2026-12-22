import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';
import 'outlined_motion_style.dart';
import 'pressable.dart';

class SocialButton extends StatelessWidget {
  const SocialButton({
    super.key,
    required this.provider,
    required this.onPressed,
    this.loading = false,
    this.disabled = false,
  });

  final String provider;
  final VoidCallback? onPressed;
  final bool loading;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final bool enabled = !disabled && !loading && onPressed != null;
    return SizedBox(
      width: double.infinity,
      height: AppSpacing.control,
      child: Pressable(
        enabled: enabled,
        child: OutlinedButton(
          onPressed: enabled ? onPressed : null,
          style: outlinedMotionStyle(idleBorderColor: AppColors.line),
          child: SizedBox(
            height: AppSpacing.control,
            child: AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.fast),
              switchInCurve: AppMotion.standard,
              switchOutCurve: AppMotion.standard,
              child: loading ? _loadingContent() : _labelContent(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _loadingContent() {
    return Row(
      key: const ValueKey<String>('loading'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        const SizedBox.square(
          dimension: 17,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            provider == 'Facebook'
                ? 'Đang chuyển đến Facebook...'
                : 'Đang kết nối Google...',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _labelContent() {
    return Row(
      key: const ValueKey<String>('label'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _SocialLogo(provider: provider),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            provider == 'Google'
                ? 'Tiếp tục với Google'
                : 'Tiếp tục với Facebook',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

class _SocialLogo extends StatelessWidget {
  const _SocialLogo({required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      provider == 'Google'
          ? 'assets/images/google_logo.svg'
          : 'assets/images/facebook_logo.svg',
      width: 20,
      height: 20,
      semanticsLabel: provider,
    );
  }
}
