import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';

class VoiceHeader extends StatelessWidget {
  const VoiceHeader({super.key, required this.onBack, required this.listening});

  final VoidCallback onBack;
  final bool listening;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: <Widget>[
          MotionIconButton(
            icon: LucideIcons.arrowLeft,
            label: 'Quay lại',
            color: AppColors.onDark,
            onPressed: onBack,
          ),
          Expanded(
            child: Text(
              'CHẾ ĐỘ GIỌNG NÓI',
              textAlign: TextAlign.center,
              style: AppTextStyles.mono(color: AppColors.onDark, fontSize: 10),
            ),
          ),
          SizedBox(
            width: 104,
            child: listening
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const _RecordingDot(),
                        const SizedBox(width: 5),
                        Text(
                          'ĐANG GHI ÂM',
                          style: AppTextStyles.mono(
                            color: AppColors.accentSoft,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _RecordingDot extends StatefulWidget {
  const _RecordingDot();

  @override
  State<_RecordingDot> createState() => _RecordingDotState();
}

class _RecordingDotState extends State<_RecordingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) => Opacity(
        opacity: AppMotion.reduced(context) ? 1 : .55 + _controller.value * .45,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.accent,
            shape: BoxShape.circle,
          ),
          child: SizedBox.square(dimension: 7),
        ),
      ),
    );
  }
}
