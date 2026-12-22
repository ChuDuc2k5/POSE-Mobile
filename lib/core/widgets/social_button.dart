import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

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
  Widget build(BuildContext c) => SizedBox(
    width: double.infinity,
    height: AppSpacing.control,
    child: OutlinedButton(
      onPressed: disabled || loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.ink,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: loading
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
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
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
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
            ),
    ),
  );
}

class _SocialLogo extends StatelessWidget {
  const _SocialLogo({required this.provider});

  final String provider;

  @override
  Widget build(BuildContext context) {
    if (provider == 'Google') {
      return SvgPicture.asset(
        'assets/images/google_logo.svg',
        width: 20,
        height: 20,
        semanticsLabel: 'Google',
      );
    }
    return SvgPicture.asset(
      'assets/images/facebook_logo.svg',
      width: 20,
      height: 20,
      semanticsLabel: 'Facebook',
    );
  }
}
