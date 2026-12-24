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
      title: 'Chưa thể kết nối',
      message:
          'Kiểm tra mạng rồi thử lại, bạn vẫn đang đăng nhập. Nếu máy chủ vừa '
          'khởi động, có thể cần chờ khoảng một phút.',
      primaryLabel: 'Thử lại',
      onPrimary: onRetry,
      iconBackground: AppColors.stone,
      iconColor: AppColors.ink,
    );
  }
}
