import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/conversation_controller.dart';
import '../../models/message_models.dart';
import '../../models/message_time.dart';
import 'message_cards.dart';

class ConversationMessageTile extends StatelessWidget {
  const ConversationMessageTile({
    super.key,
    required this.message,
    required this.controller,
    required this.now,
    required this.onImage,
  });
  final ConversationMessage message;
  final ConversationController controller;
  final DateTime now;
  final VoidCallback onImage;

  @override
  Widget build(BuildContext context) {
    final bool mine = message.mine;
    final bool failed = message.delivery == MessageDelivery.failed;
    final double width = MediaQuery.sizeOf(context).width;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: (width * .78).clamp(0, 420)),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: <Widget>[
            switch (message.kind) {
              MessageKind.text => _text(),
              MessageKind.image => _image(),
              MessageKind.property => PropertyMessageCard(message: message),
              MessageKind.appointment => AppointmentMessageCard(
                message: message,
                now: now,
              ),
            },
            const SizedBox(height: 4),
            _status(),
            if (failed) _failure(),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _text() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
    decoration: BoxDecoration(
      color: message.mine ? AppColors.ink : AppColors.surface,
      border: message.mine ? null : Border.all(color: AppColors.line),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(16),
        topRight: const Radius.circular(16),
        bottomLeft: Radius.circular(message.mine ? 16 : 4),
        bottomRight: Radius.circular(message.mine ? 4 : 16),
      ),
    ),
    child: SelectableText(
      message.body,
      style: AppTextStyles.body.copyWith(
        color: message.mine ? AppColors.onDark : AppColors.ink,
      ),
    ),
  );

  Widget _status() => Wrap(
    spacing: 5,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: <Widget>[
      Text(messageClock(message.createdAt), style: AppTextStyles.caption),
      if (message.mine) ...<Widget>[
        Icon(
          switch (message.delivery) {
            MessageDelivery.sending => LucideIcons.clock3,
            MessageDelivery.failed => LucideIcons.circleAlert,
            MessageDelivery.sent =>
              controller.seen(message)
                  ? LucideIcons.checkCheck
                  : LucideIcons.check,
          },
          size: 13,
          color: AppColors.accent,
        ),
        Text(switch (message.delivery) {
          MessageDelivery.sending => 'Đang gửi',
          MessageDelivery.failed => 'Chưa gửi được',
          MessageDelivery.sent =>
            controller.seen(message) ? 'Đã xem' : 'Đã gửi',
        }, style: AppTextStyles.caption),
      ],
    ],
  );

  Widget _failure() {
    final String? reason = controller.sendError(message.clientId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        if (reason != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              reason,
              textAlign: TextAlign.end,
              style: AppTextStyles.caption.copyWith(color: AppColors.accent),
            ),
          ),
        Wrap(
          children: <Widget>[
            LinkButton(
              onPressed: () => controller.retry(message.clientId!),
              child: const Text('Thử lại'),
            ),
            LinkButton(
              onPressed: () => controller.deleteFailed(message.clientId!),
              child: const Text('Xoá'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _image() {
    if (message.localBytes == null && message.url == null) {
      // A photo that just arrived comes without its link.
      controller.refreshImage(message.id);
    }
    final bool opens = message.url != null || message.localBytes != null;
    return Semantics(
      button: opens,
      label: 'Xem ảnh',
      child: Pressable(
        enabled: opens,
        child: GestureDetector(
          onTap: opens ? onImage : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 220,
              height: 160,
              child: MessagePhoto(message: message, controller: controller),
            ),
          ),
        ),
      ),
    );
  }
}

class MessagePhoto extends StatelessWidget {
  const MessagePhoto({
    super.key,
    required this.message,
    required this.controller,
    this.fit = BoxFit.cover,
    this.color = AppColors.muted,
  });
  final ConversationMessage message;
  final ConversationController controller;
  final BoxFit fit;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (message.localBytes != null) {
      return Image.memory(
        message.localBytes!,
        fit: fit,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    if (message.url == null) return _placeholder();
    return Image.network(
      message.url!,
      fit: fit,
      errorBuilder: (_, _, _) {
        controller.refreshImage(message.id);
        return _placeholder();
      },
    );
  }

  Widget _placeholder() => ColoredBox(
    color: fit == BoxFit.cover ? AppColors.stone : Colors.transparent,
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(LucideIcons.image, color: color),
          const SizedBox(height: 6),
          Text(
            'Chưa hiển thị được ảnh',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: color),
          ),
        ],
      ),
    ),
  );
}
