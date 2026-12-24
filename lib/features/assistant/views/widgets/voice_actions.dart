import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../controllers/voice_controller.dart';

class VoiceBottomActions extends StatelessWidget {
  const VoiceBottomActions({
    super.key,
    required this.controller,
    required this.onBack,
    this.onContinue,
  });

  final VoiceController controller;
  final VoidCallback onBack;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final bool hidePause =
        controller.status == VoiceStatus.denied ||
        controller.status == VoiceStatus.unavailable;
    final bool canPause =
        controller.isListening ||
        controller.isSpeaking ||
        controller.isThinking;
    final bool canContinue = controller.status == VoiceStatus.paused;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (!hidePause)
            Expanded(
              child: _VoiceRoundAction(
                icon: canContinue ? LucideIcons.mic : LucideIcons.square,
                label: canContinue ? 'Nói tiếp' : 'Dừng',
                accent: true,
                onPressed: canContinue
                    ? (onContinue ?? controller.continueListening)
                    : (canPause ? controller.pause : null),
              ),
            ),
          Expanded(
            child: _VoiceRoundAction(
              icon: LucideIcons.messageCircle,
              label: 'Về cuộc trò chuyện',
              onPressed: onBack,
            ),
          ),
        ],
      ),
    );
  }
}

class _VoiceRoundAction extends StatelessWidget {
  const _VoiceRoundAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Column(
        children: <Widget>[
          MotionIconButton(
            icon: icon,
            label: label,
            size: 60,
            filled: accent,
            color: AppColors.onDark,
            background: accent ? AppColors.accent : Colors.transparent,
            onPressed: onPressed,
          ),
          const SizedBox(height: 4),
          ExcludeSemantics(
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
            ),
          ),
        ],
      ),
    );
  }
}

class VoicePermissionSheet extends StatelessWidget {
  const VoicePermissionSheet({super.key, required this.onContinue});

  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Bật giọng nói', style: AppTextStyles.heading),
        const SizedBox(height: 10),
        Text(
          'TERAVA dùng micro để chuyển lời nói của bạn thành câu hỏi. Âm thanh do dịch vụ nhận dạng của điện thoại xử lý, TERAVA chỉ lưu phần chữ.',
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 18),
        PrimaryButton(label: 'Cho phép micro', onPressed: onContinue),
        const SizedBox(height: 8),
      ],
    );
  }
}
