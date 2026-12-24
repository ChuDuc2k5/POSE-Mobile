import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../controllers/notification_settings_controller.dart';
import '../controllers/profile_controller.dart';
import '../../push/services/push_messaging.dart';
import '../../push/services/push_settings_launcher.dart';
import '../../push/views/widgets/push_settings_button.dart';
import 'widgets/toggle_switch_row.dart';

class NotificationSettingsView extends StatelessWidget {
  const NotificationSettingsView({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (_) => NotificationSettingsController(
      context.read<ProfileController>(),
      push: context.read<PushMessaging?>(),
      launcher: context.read<PushSettingsLauncher?>(),
    ),
    child: const _Notifications(),
  );
}

class _Notifications extends StatefulWidget {
  const _Notifications();

  @override
  State<_Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<_Notifications> {
  NotificationSettingsController? _controller;
  bool _loadScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final NotificationSettingsController next = context
        .read<NotificationSettingsController>();
    if (!identical(_controller, next)) {
      _controller?.removeListener(_showMessage);
      _controller = next..addListener(_showMessage);
    }
    if (!_loadScheduled) {
      _loadScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller?.load();
      });
    }
  }

  void _showMessage() {
    final String? message = _controller?.takeMessage();
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  void dispose() {
    _controller?.removeListener(_showMessage);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final NotificationSettingsController c = context
        .watch<NotificationSettingsController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Cài đặt thông báo'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: <Widget>[
                  if (c.loading)
                    const _NotificationSkeleton()
                  else if (c.error != null && c.profile.profile == null)
                    _NotificationError(message: c.error!, onRetry: c.retry)
                  else ...<Widget>[
                    if (c.notificationsBlocked) ...<Widget>[
                      Entrance(
                        child: _NotificationsBlockedCard(
                          onOpen: c.openSystemSettings,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    Entrance(
                      child: ToggleSwitchRow(
                        title: 'Nhận thông báo',
                        subtitle: 'Tắt sẽ ngừng gửi thông báo tới điện thoại này. Thông báo vẫn lưu trong mục Thông báo.',
                        value: c.enabled,
                        saving: c.saving,
                        onChanged: c.setEnabled,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Entrance(child: _NotificationInfo()),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationsBlockedCard extends StatelessWidget {
  const _NotificationsBlockedCard({required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.accent.withValues(alpha: .25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.accent,
                  child: Icon(LucideIcons.bellOff, size: 18),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Điện thoại đang chặn thông báo của TERAVA',
                        style: AppTextStyles.label,
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Bật lại trong Cài đặt của điện thoại để nhận lịch hẹn và tin nhắn.',
                        style: AppTextStyles.body,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            PushSettingsButton(onPressed: onOpen),
          ],
        ),
      ),
    );
  }
}

class _NotificationInfo extends StatelessWidget {
  const _NotificationInfo();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.success.withValues(alpha: .25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(LucideIcons.bell, color: AppColors.success),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Bạn sẽ nhận: xác nhận / đổi / huỷ lịch hẹn, nhắc trước 2 giờ, phản hồi tư vấn, tin nhắn mới, bất động sản phù hợp.',
                style: AppTextStyles.body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationSkeleton extends StatefulWidget {
  const _NotificationSkeleton();

  @override
  State<_NotificationSkeleton> createState() => _NotificationSkeletonState();
}

class _NotificationSkeletonState extends State<_NotificationSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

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
              width: 160,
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

class _NotificationError extends StatelessWidget {
  const _NotificationError({required this.message, required this.onRetry});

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
