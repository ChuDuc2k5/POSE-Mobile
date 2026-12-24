part of 'chat_composer.dart';

extension _ComposerSendButton on _ChatComposerState {
  Widget _sendButton(bool busy, bool canSend) => AnimatedBuilder(
    animation: _pop,
    builder: (BuildContext context, Widget? child) {
      final double scale = _pop.value < .5
          ? 1 + _pop.value * .16
          : 1.08 - (_pop.value - .5) * .16;
      return Transform.scale(scale: scale, child: child);
    },
    child: AnimatedSwitcher(
      duration: AppMotion.duration(context, AppMotion.fast),
      child: MotionIconButton(
        key: ValueKey<bool>(busy),
        icon: busy ? LucideIcons.square : LucideIcons.send,
        label: busy ? 'Dừng trả lời' : 'Gửi tin nhắn',
        filled: true,
        background: busy ? AppColors.ink : AppColors.accent,
        onPressed: busy ? widget.controller.stop : (canSend ? _send : null),
      ),
    ),
  );
}
