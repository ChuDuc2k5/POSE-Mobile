import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/push/services/push_messaging.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';
import 'push_controller_test.dart' hide main;

/// The real app with a phone that supports push.
void main() {
  late AppHarness harness;
  late RecordingPushMessaging messaging;

  List<Object?> registered() => harness.adapter.requests
      .where((request) => request.path == '/notifications/devices')
      .map((request) => '${request.method} ${request.data}')
      .toList();

  Future<GoRouter> open(
    WidgetTester tester, {
    PushPermissionState permission = PushPermissionState.granted,
  }) async {
    messaging = RecordingPushMessaging()..permission = permission;
    harness = AppHarness(
      pushMessaging: messaging,
      initialSession: storedSession(),
      handler: (options) async => switch (options.path) {
        '/account/profile' => jsonResponse(<String, dynamic>{
          'profile': <String, dynamic>{
            'name': 'Minh Anh',
            'phone': '',
            'phoneVerified': false,
            'notificationsEnabled': true,
            'version': 1,
          },
        }),
        '/notifications' => jsonResponse(<String, dynamic>{
          'items': <dynamic>[],
          'nextCursor': null,
          'unreadCount': 0,
        }),
        _ => jsonResponse(<String, dynamic>{'total': 0}),
      },
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    return GoRouter.of(tester.element(find.byType(UserShell)));
  }

  testWidgets('the permission is explained once on Home before asking', (
    WidgetTester tester,
  ) async {
    await open(tester, permission: PushPermissionState.notDetermined);
    expect(find.text('Bật thông báo để không lỡ lịch hẹn'), findsOneWidget);
    expect(registered(), isEmpty);

    messaging.permission = PushPermissionState.granted;
    await tester.tap(find.text('Bật thông báo'));
    await tester.pumpAndSettle();
    expect(find.text('Bật thông báo để không lỡ lịch hẹn'), findsNothing);
    expect(registered(), <String>[
      'POST {token: ${messaging.token}, platform: android}',
    ]);
  });

  testWidgets('"Để sau" is remembered', (WidgetTester tester) async {
    final GoRouter router = await open(
      tester,
      permission: PushPermissionState.notDetermined,
    );
    await tester.tap(find.text('Để sau'));
    await tester.pumpAndSettle();
    router.go(AppRoutePaths.notifications);
    await tester.pumpAndSettle();
    router.go(AppRoutePaths.userHome);
    await tester.pumpAndSettle();
    expect(find.text('Bật thông báo để không lỡ lịch hẹn'), findsNothing);
    expect(registered(), isEmpty);
  });

  testWidgets('settings tell when the phone blocks notifications', (
    WidgetTester tester,
  ) async {
    final GoRouter router = await open(tester);
    const String warning = 'Điện thoại đang chặn thông báo của TERAVA';
    router.go(AppRoutePaths.accountNotifications);
    await tester.pumpAndSettle();
    expect(find.text(warning), findsNothing);

    messaging.permission = PushPermissionState.denied;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(warning), findsOneWidget);
    expect(find.text('Mở cài đặt'), findsOneWidget);
  });

  testWidgets('a message shows a banner that opens the messages', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final GoRouter router = await open(tester);
    messaging.messages.add(message());
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('TH'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'^Trần Hoàng\. Tin nhắn mới$')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Tin nhắn mới'));
    await tester.pumpAndSettle();
    expect(router.state.matchedLocation, AppRoutePaths.messages);
    expect(find.text('Tin nhắn mới'), findsNothing);
    semantics.dispose();
  });

  testWidgets('the banner leaves by itself, by its button and upwards', (
    WidgetTester tester,
  ) async {
    await open(tester);
    Future<void> show(String id) async {
      messaging.messages.add(message(notificationId: id));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Tin nhắn mới'), findsOneWidget);
    }

    await show('1');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Tin nhắn mới'), findsNothing);

    await show('2');
    await tester.tap(find.byIcon(LucideIcons.x));
    await tester.pumpAndSettle();
    expect(find.text('Tin nhắn mới'), findsNothing);

    await show('3');
    await tester.fling(find.text('Tin nhắn mới'), const Offset(0, -80), 800);
    await tester.pumpAndSettle();
    expect(find.text('Tin nhắn mới'), findsNothing);
  });
}
