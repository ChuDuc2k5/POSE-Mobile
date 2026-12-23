import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';

Future<bool> confirmPrivacyChange(
  BuildContext context, {
  required String title,
  required String text,
}) async {
  final bool? result = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (BuildContext dialogContext) => Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.page),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: AppTextStyles.label),
            const SizedBox(height: 10),
            Text(text, style: AppTextStyles.body),
            const SizedBox(height: 20),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final List<Widget> buttons = <Widget>[
                  SecondaryButton(
                    label: 'Huỷ',
                    onPressed: () => Navigator.pop(dialogContext, false),
                  ),
                  PrimaryButton(
                    label: 'Xác nhận',
                    onPressed: () => Navigator.pop(dialogContext, true),
                  ),
                ];
                if (constraints.maxWidth < 340) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      buttons[0],
                      const SizedBox(height: 8),
                      buttons[1],
                    ],
                  );
                }
                return Row(
                  children: <Widget>[
                    Expanded(child: buttons[0]),
                    const SizedBox(width: 8),
                    Expanded(child: buttons[1]),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}

class PrivacySkeleton extends StatefulWidget {
  const PrivacySkeleton({super.key});

  @override
  State<PrivacySkeleton> createState() => _PrivacySkeletonState();
}

class _PrivacySkeletonState extends State<PrivacySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pulse,
      builder: (BuildContext context, Widget? child) {
        final double progress = Curves.easeInOut.transform(_pulse.value);
        return Container(
          height: 96,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Color.lerp(
              AppColors.stone.withValues(alpha: .55),
              AppColors.surface,
              progress,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          child: Align(
            alignment: Alignment.topLeft,
            child: Container(
              width: 180,
              height: 12,
              decoration: BoxDecoration(
                color: Color.lerp(AppColors.sand, AppColors.surface, progress),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        );
      },
    );
  }
}

class PrivacyError extends StatelessWidget {
  const PrivacyError({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(message, style: AppTextStyles.body)),
            LinkButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ),
      ),
    );
  }
}
