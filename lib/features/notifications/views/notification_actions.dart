import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../models/notification.dart';
import 'notification_format.dart';
import 'widgets/notification_kind_icon.dart';

Future<void> showNotificationDetails(
  BuildContext context,
  NotificationItem item,
) {
  return showAppSheet<void>(
    context,
    useRootNavigator: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          NotificationKindIcon(kind: item.kind, size: 44),
          const SizedBox(height: 12),
          Text(item.title, style: AppTextStyles.label),
          const SizedBox(height: 8),
          Text(item.body, style: AppTextStyles.body),
          const SizedBox(height: 12),
          Text(
            notificationFullDate(item.createdAt),
            style: AppTextStyles.caption,
          ),
        ],
      ),
    ),
  );
}

void showNotificationFailure(BuildContext context, Object error) {
  final String message = error is ApiException
      ? error.message
      : 'Không thể cập nhật thông báo.';
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
