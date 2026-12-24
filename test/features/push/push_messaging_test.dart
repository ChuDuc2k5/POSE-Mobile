import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/features/push/services/push_messaging.dart';

void main() {
  test('Firebase push is unavailable without complete configuration', () async {
    final FirebasePushMessaging messaging = FirebasePushMessaging(
      const AppConfig(),
    );

    await messaging.initialize();

    expect(messaging.available, isFalse);
    expect(await messaging.permissionState(), PushPermissionState.unavailable);
    expect(await messaging.getToken(), isNull);
  });
}
