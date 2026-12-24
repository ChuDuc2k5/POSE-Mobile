import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/push/controllers/push_controller.dart';

import '../../support/app_harness.dart';
import 'push_controller_test.dart' hide main;

Profile profileWith({required bool enabled}) => Profile(
  name: 'Minh Anh',
  phone: '',
  phoneVerified: false,
  notificationsEnabled: enabled,
  version: 1,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppHarness harness;
  late RecordingPushMessaging messaging;
  late RecordingPushDevices devices;
  late PushController controller;

  setUp(() {
    harness = AppHarness();
    messaging = RecordingPushMessaging();
    devices = RecordingPushDevices(harness.client);
    controller = makeController(harness, messaging, devices);
    harness.dependencies.sessions.beforeSignOut = controller.beforeSignOut;
  });
  tearDown(() async {
    await messaging.close();
    harness.dispose();
  });

  test('a token that could not be deleted offline is deleted later', () async {
    harness.dependencies.sessions.setSession(storedSession());
    controller.start();
    await pumpEventQueue(times: 50);
    messaging.token = null;
    await harness.dependencies.sessions.signOut();
    await pumpEventQueue(times: 50);
    expect(messaging.deleteCalls, 1);
    expect(
      await harness.store.read(PushController.pendingTokenDeletionKey),
      '1',
    );

    messaging.token = 'fcm-token-12345678901234567890';
    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue(times: 50);
    expect(messaging.deleteCalls, 2);
    expect(
      await harness.store.read(PushController.pendingTokenDeletionKey),
      isNull,
    );

    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await pumpEventQueue(times: 50);
    expect(messaging.deleteCalls, 2);
  });

  test('a failing profile is not requested again and again', () async {
    int requests = 0;
    final AppHarness offline = AppHarness(
      handler: (_) async {
        requests++;
        return jsonResponse(<String, dynamic>{
          'message': 'Lỗi',
        }, statusCode: 400);
      },
    );
    offline.dependencies.sessions.setSession(storedSession());
    final PushController push = PushController(
      session: offline.dependencies.sessions,
      profile: offline.dependencies.profile,
      store: offline.store,
      messaging: messaging,
      devices: devices,
      notifications: offline.dependencies.notifications,
    );
    push.start();
    await pumpEventQueue(times: 200);

    expect(requests, 1);
    expect(devices.registered, isEmpty);
    offline.dispose();
  });

  test('registers this phone once, and again for a new token', () async {
    controller.start();
    await pumpEventQueue();
    harness.dependencies.profile.replace(profileWith(enabled: true));
    await pumpEventQueue();
    expect(devices.registered, <String>['${messaging.token}:android']);

    messaging.tokens.add('rotated-token-1234567890');
    await pumpEventQueue();
    expect(devices.registered.last, 'rotated-token-1234567890:android');
    expect(devices.registered, hasLength(2));
  });

  test('the setting removes and restores this phone', () async {
    controller.start();
    await pumpEventQueue();
    harness.dependencies.profile.replace(profileWith(enabled: false));
    await pumpEventQueue();
    harness.dependencies.profile.replace(profileWith(enabled: false));
    await pumpEventQueue();
    expect(devices.removed, <String>[messaging.token!]);
    expect(messaging.deleteCalls, 0);

    harness.dependencies.profile.replace(profileWith(enabled: true));
    await pumpEventQueue();
    expect(devices.registered, hasLength(2));
  });

  test('sign-out removes a phone that an earlier run registered', () async {
    expect(devices.registered, isEmpty);
    await harness.dependencies.sessions.signOut();

    expect(devices.removed, <String>[messaging.token!]);
    expect(messaging.deleteCalls, 1);
  });

  test('sign-out finishes when the server does not answer', () async {
    controller.start();
    await pumpEventQueue();
    devices.removeCompleter = Completer<void>();
    final Stopwatch watch = Stopwatch()..start();
    await harness.dependencies.sessions.signOut();

    expect(harness.dependencies.sessions.isSignedIn, isFalse);
    expect(messaging.deleteCalls, 1);
    expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
  });

  test('a phone without Google Play services causes no error', () async {
    messaging.token = null;
    controller.start();
    await pumpEventQueue();
    expect(devices.registered, isEmpty);

    await harness.dependencies.sessions.signOut();
    expect(harness.dependencies.sessions.isSignedIn, isFalse);
    expect(devices.removed, isEmpty);
    expect(messaging.deleteCalls, 1);
  });
}
