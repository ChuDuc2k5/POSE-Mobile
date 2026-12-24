import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../models/notification_target.dart';

/// Opens the screen a notification points at.
void openNotificationTarget(GoRouter router, NotificationTarget target) {
  final String screen = target.screen.toLowerCase();
  if (screen == 'property' && notificationTargetHasDetailRoute(target)) {
    router.push('/properties/${target.id}');
    return;
  }
  if (screen == 'conversation' || screen == 'message') {
    router.go(AppRoutePaths.messages);
    return;
  }
  router.go(AppRoutePaths.notifications);
}

bool notificationTargetHasDetailRoute(NotificationTarget target) {
  return target.screen.toLowerCase() == 'property' && _isUuid(target.id);
}

bool _isUuid(String value) {
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}
