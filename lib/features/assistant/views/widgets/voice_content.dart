import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../controllers/voice_controller.dart';
import 'voice_answer.dart';
import 'voice_orb.dart';

class VoiceContent extends StatelessWidget {
  const VoiceContent({
    super.key,
    required this.controller,
    required this.onBack,
    this.onRetryPermission,
    this.onContinue,
  });

  final VoiceController controller;
  final VoidCallback onBack;
  final VoidCallback? onRetryPermission;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final String title = switch (controller.status) {
      VoiceStatus.listening => 'Đang nghe… hãy nói câu hỏi của bạn',
      VoiceStatus.thinking =>
        controller.wakingText.isEmpty
            ? 'Đang suy nghĩ…'
            : controller.wakingText,
      VoiceStatus.speaking => 'Đang trả lời',
      VoiceStatus.paused => 'Đã tạm dừng',
      VoiceStatus.denied => 'TERAVA chưa được cấp quyền micro.',
      VoiceStatus.unavailable => 'Thiết bị chưa hỗ trợ nhận dạng tiếng Việt.',
      VoiceStatus.failed => controller.errorMessage ?? 'Đã có lỗi xảy ra.',
      VoiceStatus.preparing => 'Đang chuẩn bị…',
    };
    final bool permissionProblem =
        controller.status == VoiceStatus.denied ||
        controller.status == VoiceStatus.unavailable;
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double topAir = constraints.maxHeight < 620 ? 24 : 32;
        final double availableWidth = (constraints.maxWidth - 48)
            .clamp(0.0, constraints.maxWidth)
            .toDouble();
        final double orbSize = math.min(
          availableWidth * .86,
          constraints.maxHeight * .62,
        );
        final double answerHeight = (constraints.maxHeight * .30)
            .clamp(100, 230)
            .toDouble();
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(24, topAir, 24, 8),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - topAir - 8)
                  .clamp(0.0, constraints.maxHeight)
                  .toDouble(),
            ),
            child: Column(
              children: <Widget>[
                ValueListenableBuilder<double>(
                  valueListenable: controller.soundLevel,
                  builder: (BuildContext context, double level, _) => VoiceOrb(
                    status: controller.status,
                    soundLevel: level,
                    dimension: orbSize,
                    onPressed:
                        controller.status == VoiceStatus.denied ||
                            controller.status == VoiceStatus.unavailable
                        ? null
                        : controller.status == VoiceStatus.paused
                        ? (onContinue ?? controller.continueListening)
                        : controller.orbTapped,
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  label: title,
                  child: AnimatedSwitcher(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    child: Text(
                      title,
                      key: ValueKey<String>(title),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.onDark,
                        fontSize: 17,
                        height: 1.35,
                      ),
                    ),
                  ),
                ),
                if (controller.errorMessage != null &&
                    controller.status == VoiceStatus.paused)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      controller.errorMessage!,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                  ),
                if (controller.isSpeaking) ...<Widget>[
                  const SizedBox(height: 6),
                  Text(
                    'Chạm vào vòng tròn để ngắt lời.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.onDarkMuted,
                    ),
                  ),
                ],
                if (controller.userText.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      controller.userText,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.onDarkMuted,
                      ),
                    ),
                  ),
                if (controller.answerText.isNotEmpty)
                  SizedBox(
                    height: answerHeight,
                    child: VoiceAnswer(
                      text: controller.answerText,
                      spokenIndex: controller.spokenIndex,
                    ),
                  )
                else
                  const SizedBox(height: 18),
                if (permissionProblem) ...<Widget>[
                  LinkButton(
                    onPressed: onBack,
                    child: Text(
                      'Nhập bằng bàn phím',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ),
                  LinkButton(
                    onPressed: onRetryPermission,
                    child: Text(
                      'Thử lại',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ),
                ],
                if (controller.hasListings)
                  LinkButton(
                    onPressed: onBack,
                    child: Text(
                      'Xem ${controller.listingCount} căn trong cuộc trò chuyện',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ),
                if (controller.hasConfirmationAction)
                  LinkButton(
                    onPressed: onBack,
                    child: Text(
                      'Xem thẻ xác nhận trong cuộc trò chuyện',
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.accentSoft,
                      ),
                    ),
                  ),
                if (controller.status == VoiceStatus.failed)
                  PrimaryButton(label: 'Thử lại', onPressed: controller.retry),
              ],
            ),
          ),
        );
      },
    );
  }
}
