import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../controllers/conversation_controller.dart';
import '../../models/message_models.dart';
import '../../models/message_time.dart';
import 'conversation_message_tile.dart';

class MessageImageViewer extends StatelessWidget {
  const MessageImageViewer({
    super.key,
    required this.message,
    required this.sender,
    required this.controller,
  });
  final ConversationMessage message;
  final String sender;
  final ConversationController controller;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) {
      final ConversationMessage current =
          controller.messages.where((m) => m.id == message.id).firstOrNull ??
          message;
      return Scaffold(
        backgroundColor: AppColors.deep,
        body: SafeArea(
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 16, 6),
                child: Row(
                  children: <Widget>[
                    MotionIconButton(
                      label: 'Đóng ảnh',
                      icon: LucideIcons.x,
                      filled: true,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            sender,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label.copyWith(
                              fontSize: 15,
                              color: AppColors.onDark,
                            ),
                          ),
                          Text(
                            messageClock(current.createdAt),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.onDarkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  maxScale: 5,
                  child: SizedBox.expand(
                    child: MessagePhoto(
                      message: current,
                      controller: controller,
                      fit: BoxFit.contain,
                      color: AppColors.onDarkMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
