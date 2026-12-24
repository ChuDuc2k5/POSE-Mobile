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
    if (_isUuid(target.id)) {
      router.push('${AppRoutePaths.conversations}/${target.id}');
    }
    return;
  }
  if (screen == 'appointment' && notificationTargetHasDetailRoute(target)) {
    router.push('${AppRoutePaths.appointments}/${target.id}');
    return;
  }
  if (screen == 'inquiry' && notificationTargetHasDetailRoute(target)) {
    router.push('${AppRoutePaths.inquiries}/${target.id}');
    return;
  }
  router.go(AppRoutePaths.notifications);
}

bool notificationTargetHasDetailRoute(NotificationTarget target) {
  const Set<String> screens = <String>{'property', 'appointment', 'inquiry'};
  return screens.contains(target.screen.toLowerCase()) && _isUuid(target.id);
}

bool _isUuid(String value) {
  return RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  ).hasMatch(value);
}
