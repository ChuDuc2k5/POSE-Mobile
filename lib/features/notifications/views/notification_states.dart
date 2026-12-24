import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../models/notification.dart';

Widget notificationSkeleton() {
  return ListView.builder(
    padding: const EdgeInsets.fromLTRB(16, 20, 16, 110),
    itemCount: 6,
    itemBuilder: (_, int index) => const Padding(
      padding: EdgeInsets.only(bottom: 18),
      child: Row(
        children: <Widget>[
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.stone,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(dimension: 40),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.stone),
                  child: SizedBox(height: 14, width: 160),
                ),
                SizedBox(height: 8),
                DecoratedBox(
                  decoration: BoxDecoration(color: AppColors.stone),
                  child: SizedBox(height: 12, width: double.infinity),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget notificationErrorState({
  required String? message,
  required VoidCallback onRetry,
}) {
  return ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(24),
    children: <Widget>[
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 280),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(
              LucideIcons.cloudAlert,
              size: 40,
              color: AppColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              message ?? 'Không thể tải thông báo.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            SecondaryButton(label: 'Thử lại', onPressed: onRetry),
          ],
        ),
      ),
    ],
  );
}

Widget notificationEmptyState(BuildContext context, NotificationKind? kind) {
  final bool all = kind == null;
  return ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.fromLTRB(28, 42, 28, 110),
    children: <Widget>[
      ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 280),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.stone,
                shape: BoxShape.circle,
              ),
              child: const SizedBox.square(
                dimension: 72,
                child: Icon(
                  LucideIcons.bellOff,
                  size: 36,
                  color: AppColors.muted,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              all ? 'Chưa có thông báo nào' : 'Chưa có thông báo trong mục này',
              style: AppTextStyles.label,
              textAlign: TextAlign.center,
            ),
            if (all) ...<Widget>[
              const SizedBox(height: 8),
              const Text(
                'Lịch hẹn, phản hồi tư vấn và cập nhật về căn bạn quan tâm sẽ hiển thị tại đây.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 18),
              SecondaryButton(
                label: 'Khám phá bất động sản',
                onPressed: () => context.go(AppRoutePaths.userHome),
              ),
            ],
          ],
        ),
      ),
    ],
  );
}
