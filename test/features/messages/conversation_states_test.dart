import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';
import 'package:pose_mobile/features/notifications/models/notification_target.dart';
import 'package:pose_mobile/features/notifications/views/notification_navigation.dart';

import '../../support/app_harness.dart';

const String id = '11111111-1111-4111-8111-111111111111';

Future<ResponseBody> response(
  RequestOptions request, {
  bool forbidden = false,
  bool rateLimited = false,
}) async {
  if (request.path == '/conversations') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[
        <String, dynamic>{
          'id': id,
          'counterpart': <String, dynamic>{'name': 'Trần Hoàng'},
          'property': null,
          'lastMessage': null,
          'unreadCount': 0,
        },
      ],
      'nextCursor': null,
    });
  }
  if (request.path == '/conversations/unread-count') {
    return jsonResponse(<String, dynamic>{'total': 0});
  }
  if (request.path == '/notifications') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
      'unreadCount': 0,
    });
  }
  if (request.path == '/mobile/catalog/home') {
    return jsonResponse(<String, dynamic>{
      'total': 0,
      'types': <dynamic>[],
      'projects': <dynamic>[],
      'latest': <dynamic>[],
      'rent': <dynamic>[],
    });
  }
  if (request.path == '/conversations/$id/messages') {
    if (request.method == 'GET' && forbidden) {
      return jsonResponse(<String, dynamic>{
        'code': 'FORBIDDEN',
        'message': 'Không được phép',
      }, statusCode: 403);
    }
    if (request.method == 'POST' && rateLimited) {
      return jsonResponse(<String, dynamic>{
        'code': 'RATE_LIMIT',
        'message': 'Gửi quá nhanh',
      }, statusCode: 429);
    }
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
    });
  }
  return jsonResponse(<String, dynamic>{});
}

Future<void> open(AppHarness harness, WidgetTester tester) async {
  await harness.pump(tester);
  GoRouter.of(tester.element(find.byType(UserShell)))
      .go(AppRoutePaths.messages);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Trần Hoàng'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('forbidden conversation shows unavailable state and back', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (request) => response(request, forbidden: true),
    );
    addTearDown(harness.dispose);
    await open(harness, tester);
    expect(find.text('Cuộc trò chuyện không còn khả dụng.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Quay lại').last);
    await tester.pumpAndSettle();
    expect(find.text('Trần Hoàng'), findsOneWidget);
  });

  testWidgets('failed text can be removed while composer stays usable', (
    tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (request) => response(request, rateLimited: true),
    );
    addTearDown(harness.dispose);
    await open(harness, tester);
    expect(
      find.text('Hãy gửi lời chào tới chuyên viên của bạn.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'Xin chào');
    await tester.pump();
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa gửi được'), findsOneWidget);
    expect(find.text('Gửi quá nhanh'), findsOneWidget);
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();
    expect(find.text('Xin chào'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('push to an unloaded conversation uses fallback title and chat', (
    tester,
  ) async {
    const String missing = '22222222-2222-4222-8222-222222222222';
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (request) => response(request),
    );
    addTearDown(harness.dispose);
    await harness.pump(tester);
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    openNotificationTarget(
      router,
      const NotificationTarget(screen: 'conversation', id: missing),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chuyên viên TERAVA'), findsWidgets);
    expect(
      find.text('Hãy gửi lời chào tới chuyên viên của bạn.'),
      findsOneWidget,
    );
    expect(
      harness.adapter.requests.any(
        (request) => request.path == '/conversations/$missing/messages',
      ),
      isTrue,
    );
  });
}
