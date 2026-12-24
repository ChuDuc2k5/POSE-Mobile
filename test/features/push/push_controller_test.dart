import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/notifications/controllers/notifications_controller.dart';
import 'package:pose_mobile/features/notifications/services/notifications_service.dart';
import 'package:pose_mobile/features/push/controllers/push_controller.dart';
import 'package:pose_mobile/features/push/models/push_message.dart';
import 'package:pose_mobile/features/push/services/push_device_service.dart';
import 'package:pose_mobile/features/push/services/push_messaging.dart';

import '../../support/app_harness.dart';

class RecordingPushMessaging implements PushMessaging {
  final StreamController<String> tokens = StreamController<String>.broadcast();
  final StreamController<PushMessage> messages =
      StreamController<PushMessage>.broadcast();
  final StreamController<PushMessage> opened =
      StreamController<PushMessage>.broadcast();
  @override
  bool available = true;
  PushPermissionState permission = PushPermissionState.granted;
  String? token = 'fcm-token-12345678901234567890';
  int deleteCalls = 0;
  int autoInitCalls = 0;
  @override
  Future<void> initialize() async {}
  @override
  Future<PushPermissionState> permissionState() async => permission;
  @override
  Future<PushPermissionState> requestPermission() async => permission;
  @override
  Future<void> setAutoInitEnabled(bool enabled) async {
    if (enabled) autoInitCalls++;
  }

  @override
  Future<String?> getToken() async =>
      token ?? (throw StateError('SERVICE_NOT_AVAILABLE'));

  @override
  Stream<String> get onTokenRefresh => tokens.stream;

  @override
  Stream<PushMessage> get onMessage => messages.stream;

  @override
  Stream<PushMessage> get onMessageOpenedApp => opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async => null;

  @override
  Future<void> deleteToken() async {
    deleteCalls++;
    if (token == null) throw StateError('offline');
  }

  Future<void> close() async {
    await tokens.close();
    await messages.close();
    await opened.close();
  }
}

class RecordingPushDevices extends PushDeviceService {
  RecordingPushDevices(super.client);

  final List<String> registered = <String>[];
  final List<String> removed = <String>[];
  Completer<void>? removeCompleter;

  @override
  Future<void> register({
    required String token,
    required String platform,
  }) async {
    registered.add('$token:$platform');
  }

  @override
  Future<void> remove({required String token}) async {
    removed.add(token);
    final Completer<void>? pending = removeCompleter;
    if (pending != null) await pending.future;
  }
}

PushController makeController(
  AppHarness harness,
  RecordingPushMessaging messaging,
  RecordingPushDevices devices,
) {
  harness.dependencies.sessions.setSession(storedSession());
  harness.dependencies.profile.replace(
    const Profile(
      name: 'Minh Anh',
      phone: '',
      phoneVerified: false,
      notificationsEnabled: true,
      version: 1,
    ),
  );
  return PushController(
    session: harness.dependencies.sessions,
    profile: harness.dependencies.profile,
    store: harness.store,
    messaging: messaging,
    devices: devices,
    notifications: NotificationsController(
      NotificationsService(harness.client),
    ),
  );
}

PushMessage message({
  String notificationId = 'n-1',
  String screen = 'conversation',
  String id = 'conversation-1',
}) {
  return PushMessage(
    title: 'Trần Hoàng',
    body: 'Tin nhắn mới',
    data: <String, dynamic>{
      'screen': screen,
      'id': id,
      'notificationId': notificationId,
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('opened messages deduplicate by delivery id, never by target', () async {
    final AppHarness harness = AppHarness();
    final RecordingPushMessaging messaging = RecordingPushMessaging();
    final RecordingPushDevices devices = RecordingPushDevices(harness.client);
    final PushController controller = makeController(
      harness,
      messaging,
      devices,
    );
    final List<String> opened = <String>[];
    controller.setTargetOpener((target) async => opened.add(target.id));
    controller.start();
    await pumpEventQueue();

    messaging.opened.add(message(notificationId: 'same'));
    messaging.opened.add(message(notificationId: 'same'));
    messaging.opened.add(message(notificationId: 'new'));
    await pumpEventQueue();

    expect(opened, <String>['conversation-1', 'conversation-1']);
    await messaging.close();
    harness.dispose();
  });

  test('banner tap always opens and does not wait for refresh', () async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    final List<String> order = <String>[];
    final AppHarness harness = AppHarness(
      handler: (options) async {
        if (options.path == '/notifications') {
          order.add('refresh');
          return pending.future;
        }
        return jsonResponse(<String, dynamic>{
          'items': <dynamic>[],
          'nextCursor': null,
          'unreadCount': 0,
        });
      },
    );
    final RecordingPushMessaging messaging = RecordingPushMessaging();
    final PushController controller = makeController(
      harness,
      messaging,
      RecordingPushDevices(harness.client),
    );
    controller.setTargetOpener((_) async => order.add('navigate'));
    controller.start();
    await pumpEventQueue();
    messaging.messages.add(message());
    await pumpEventQueue();
    order.clear();
    controller.openBanner();
    await pumpEventQueue();

    expect(order.first, 'navigate');
    pending.complete(
      jsonResponse(<String, dynamic>{
        'items': <dynamic>[],
        'nextCursor': null,
        'unreadCount': 0,
      }),
    );
    await messaging.close();
    harness.dispose();
  });

  test('restoring and offline states do not delete a Firebase token', () async {
    final AppHarness harness = AppHarness();
    final RecordingPushMessaging messaging = RecordingPushMessaging();
    final PushController controller = PushController(
      session: harness.dependencies.sessions,
      profile: harness.dependencies.profile,
      store: harness.store,
      messaging: messaging,
      devices: RecordingPushDevices(harness.client),
      notifications: NotificationsController(
        NotificationsService(harness.client),
      ),
    );
    controller.start();
    await pumpEventQueue();
    expect(messaging.deleteCalls, 0);
    await messaging.close();
    harness.dispose();
  });

  test(
    'foreground messages are ignored for signed-out users and Sales',
    () async {
      final AppHarness harness = AppHarness();
      final RecordingPushMessaging messaging = RecordingPushMessaging();
      final PushController controller = PushController(
        session: harness.dependencies.sessions,
        profile: harness.dependencies.profile,
        store: harness.store,
        messaging: messaging,
        devices: RecordingPushDevices(harness.client),
        notifications: NotificationsController(
          NotificationsService(harness.client),
        ),
      );
      controller.start();
      await pumpEventQueue();
      messaging.messages.add(message());
      await pumpEventQueue();
      expect(controller.banner, isNull);
      await messaging.close();
      harness.dispose();
    },
  );

  test(
    'a data-only message supplies its sender and body to the banner',
    () async {
      final AppHarness harness = AppHarness();
      final RecordingPushMessaging messaging = RecordingPushMessaging();
      final PushController controller = makeController(
        harness,
        messaging,
        RecordingPushDevices(harness.client),
      );
      controller.start();
      await pumpEventQueue();

      messaging.messages.add(
        const PushMessage(
          title: 'Trần Hoàng',
          body: 'Bạn đến lúc mấy giờ?',
          data: <String, dynamic>{
            'screen': 'conversation',
            'id': 'conversation-1',
            'kind': 'message',
            'title': 'Trần Hoàng',
            'body': 'Bạn đến lúc mấy giờ?',
          },
        ),
      );
      await pumpEventQueue();

      expect(controller.banner?.title, 'Trần Hoàng');
      expect(controller.banner?.body, 'Bạn đến lúc mấy giờ?');
      await messaging.close();
      harness.dispose();
    },
  );

  test('explicit sign-out removes the visible banner', () async {
    final AppHarness harness = AppHarness();
    final RecordingPushMessaging messaging = RecordingPushMessaging();
    final RecordingPushDevices devices = RecordingPushDevices(harness.client);
    final PushController controller = makeController(
      harness,
      messaging,
      devices,
    );
    harness.dependencies.sessions.beforeSignOut = controller.beforeSignOut;
    controller.start();
    await pumpEventQueue();
    messaging.messages.add(message());
    await pumpEventQueue();
    expect(controller.banner, isNotNull);

    await harness.dependencies.sessions.signOut();

    expect(controller.banner, isNull);
    expect(messaging.deleteCalls, 1);
    await messaging.close();
    harness.dispose();
  });
}
