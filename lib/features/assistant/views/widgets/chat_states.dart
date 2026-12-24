import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../controllers/chat_controller.dart';

class ChatTypingState extends StatefulWidget {
  const ChatTypingState({
    super.key,
    required this.waking,
    this.readingPhotos = 0,
  });
  final bool waking;
  final int readingPhotos;

  @override
  State<ChatTypingState> createState() => _ChatTypingStateState();
}

class _ChatTypingStateState extends State<ChatTypingState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String label = widget.readingPhotos > 0
        ? 'Đang đọc ${widget.readingPhotos} ảnh…'
        : widget.waking
        ? 'Trợ lý cần thêm chút thời gian, bạn chờ nhé…'
        : 'Đang suy nghĩ…';
    return Row(
      children: <Widget>[
        AnimatedBuilder(
          animation: _controller,
          builder: (_, _) => Container(
            width: 48,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.stone,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                for (int index = 0; index < 3; index++) _dot(index),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Semantics(
            liveRegion: true,
            label: label,
            child: AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.fast),
              child: Text(
                label,
                key: ValueKey<String>(label),
                style: AppTextStyles.caption,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _dot(int index) {
    final double phase = (_controller.value - index * .18) % 1;
    final double opacity = (1 - phase).clamp(.25, 1).toDouble();
    final double rise = -4 * math.sin(phase * math.pi);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: Offset(0, rise),
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.muted,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: 6),
          ),
        ),
      ),
    );
  }
}

class ChatFailedState extends StatelessWidget {
  const ChatFailedState({
    super.key,
    required this.controller,
    required this.visible,
  });
  final ChatController controller;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool stacked =
              MediaQuery.textScalerOf(context).scale(1) > 1.2 ||
              constraints.maxWidth < 320;
          final Widget message = Text(
            controller.error ?? 'Có lỗi xảy ra.',
            style: AppTextStyles.body.copyWith(color: AppColors.accent),
          );
          final Widget retry = ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 88),
            child: IntrinsicWidth(
              child: PrimaryButton(
                label: 'Thử lại',
                onPressed: controller.busy ? null : controller.retry,
              ),
            ),
          );
          if (!visible) return message;
          return stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[message, const SizedBox(height: 8), retry],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: message),
                    retry,
                  ],
                );
        },
      ),
    );
  }
}
