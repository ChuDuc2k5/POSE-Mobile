import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import 'widgets/status_screen.dart';

class OfflineView extends StatelessWidget {
  const OfflineView({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return StatusScreen(
      icon: LucideIcons.wifiOff,
      title: 'Không có kết nối mạng',
      message: 'Kiểm tra kết nối rồi thử lại để tiếp tục phiên đăng nhập.',
      primaryLabel: 'Thử lại',
      onPrimary: onRetry,
      iconBackground: AppColors.stone,
      iconColor: AppColors.ink,
    );
  }
}
