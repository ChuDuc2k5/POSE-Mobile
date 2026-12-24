import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/entrance.dart';
import '../../../../core/widgets/motion_icon_button.dart';

class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.hasMessages,
    required this.onHistory,
    required this.onNew,
    required this.onHandoff,
  });

  final bool hasMessages;
  final VoidCallback onHistory;
  final VoidCallback onNew;
  final VoidCallback onHandoff;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Container(
          height: 58,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: MotionIconButton(
                  icon: LucideIcons.history,
                  label: 'Lịch sử trò chuyện',
                  onPressed: onHistory,
                ),
              ),
              const _Brand(),
              Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (hasMessages)
                      MotionIconButton(
                        icon: LucideIcons.plus,
                        label: 'Cuộc trò chuyện mới',
                        onPressed: onNew,
                      ),
                    MotionIconButton(
                      icon: LucideIcons.headphones,
                      label: 'Chuyển sang nhân viên tư vấn',
                      onPressed: onHandoff,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.line),
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            CircleAvatar(
              radius: 12,
              backgroundColor: AppColors.ink,
              child: Text(
                'T',
                style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
              ),
            ),
            const SizedBox(width: 6),
            Text('Trợ lý AI', style: AppTextStyles.label),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const _OnlineDot(),
            const SizedBox(width: 4),
            Text(
              'TRỰC TUYẾN · 24/7',
              style: AppTextStyles.caption.copyWith(
                fontSize: 9,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _OnlineDot extends StatefulWidget {
  const _OnlineDot();

  @override
  State<_OnlineDot> createState() => _OnlineDotState();
}

class _OnlineDotState extends State<_OnlineDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = .5;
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
      builder: (_, _) => Transform.scale(
        scale: .85 + _controller.value * .25,
        child: Opacity(
          opacity: .65 + _controller.value * .35,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: 7),
          ),
        ),
      ),
    );
  }
}

class ChatOfflineBanner extends StatelessWidget {
  const ChatOfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Entrance(
      child: Container(
        width: double.infinity,
        color: AppColors.ink,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          'Mất kết nối. Kiểm tra mạng rồi thử lại.',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.body.copyWith(color: AppColors.onDark),
        ),
      ),
    );
  }
}

class ChatOpeningSkeleton extends StatefulWidget {
  const ChatOpeningSkeleton({super.key});

  @override
  State<ChatOpeningSkeleton> createState() => _ChatOpeningSkeletonState();
}

class _ChatOpeningSkeletonState extends State<ChatOpeningSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = .5;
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
      builder: (_, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _SkeletonBubble(left: true, width: 210, progress: _controller.value),
          _SkeletonBubble(left: false, width: 150, progress: _controller.value),
          _SkeletonBubble(left: true, width: 270, progress: _controller.value),
          _SkeletonBubble(left: false, width: 190, progress: _controller.value),
        ],
      ),
    );
  }
}

class _SkeletonBubble extends StatelessWidget {
  const _SkeletonBubble({
    required this.left,
    required this.width,
    required this.progress,
  });
  final bool left;
  final double width;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: left ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        width: width,
        height: 44,
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Color.lerp(AppColors.stone, AppColors.surface, progress),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(left ? 4 : 16),
            bottomRight: Radius.circular(left ? 16 : 4),
          ),
        ),
      ),
    );
  }
}
