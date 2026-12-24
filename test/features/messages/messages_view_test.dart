import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/messages/views/conversation_view.dart';
import 'package:pose_mobile/features/notifications/models/notification_target.dart';
import 'package:pose_mobile/features/notifications/views/notification_navigation.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

const String conversationId = '11111111-1111-4111-8111-111111111111';

Map<String, dynamic> conversationRow() => <String, dynamic>{
  'id': conversationId,
  'counterpart': <String, dynamic>{'name': 'Trần Hoàng', 'role': 'Sales'},
  'property': null,
  'lastMessage': <String, dynamic>{
    'kind': 'text',
    'preview': 'Xin chào',
    'createdAt': '2026-12-22T10:00:00Z',
    'mine': false,
  },
  'unreadCount': 1,
};

Future<ResponseBody> baseResponse(
  RequestOptions options, {
  List<Map<String, dynamic>>? conversations,
}) async {
  if (options.path == '/conversations') {
    return jsonResponse(<String, dynamic>{
      'items': conversations ?? <dynamic>[],
      'nextCursor': null,
    });
  }
  if (options.path == '/conversations/unread-count') {
    return jsonResponse(<String, dynamic>{'total': 1});
  }
  if (options.path == '/notifications') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
      'unreadCount': 0,
    });
  }
  if (options.path == '/mobile/catalog/home') {
    return jsonResponse(<String, dynamic>{
      'total': 0,
      'types': <dynamic>[],
      'projects': <dynamic>[],
      'latest': <dynamic>[],
      'rent': <dynamic>[],
    });
  }
  if (options.path.endsWith('/messages') && options.method == 'GET') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
    });
  }
  return jsonResponse(<String, dynamic>{});
}

Future<void> openMessages(AppHarness harness, WidgetTester tester) async {
  await harness.pump(tester);
  GoRouter.of(tester.element(find.byType(UserShell)))
      .go(AppRoutePaths.messages);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('empty state fits 320 px with scaled text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (options) => baseResponse(options),
    );
    addTearDown(harness.dispose);
    await openMessages(harness, tester);
    expect(find.text('Chưa có cuộc trò chuyện nào'), findsOneWidget);
    expect(find.text('Bắt đầu trò chuyện với chuyên viên'), findsOneWidget);
    expect(find.text('Trợ lý TERAVA AI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('list error shows server text and retry loads row', (
    tester,
  ) async {
    bool broken = true;
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (options) async {
        if (options.path == '/conversations' && broken) {
          return jsonResponse(<String, dynamic>{
            'message': 'Không tải được',
          }, statusCode: 500);
        }
        return baseResponse(
          options,
          conversations: <Map<String, dynamic>>[conversationRow()],
        );
      },
    );
    addTearDown(harness.dispose);
    await openMessages(harness, tester);
    expect(find.text('Không tải được'), findsOneWidget);
    broken = false;
    await tester.tap(find.text('Thử lại').first);
    await tester.pumpAndSettle();
    expect(find.text('Trần Hoàng'), findsOneWidget);
    await tester.tap(find.byTooltip('Tìm kiếm'));
    await tester.pump();
    await tester.enterText(find.byType(TextField).first, 'không có');
    await tester.pump();
    expect(find.text('Không tìm thấy cuộc trò chuyện'), findsOneWidget);
  });

  testWidgets('conversation send, keyboard and attach saved home', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final AppHarness harness = AppHarness(
      initialSession: storedSession(
        expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
      ),
      handler: (options) async {
        if (options.path == '/conversations/$conversationId/messages' &&
            options.method == 'POST') {
          final Map data = options.data as Map;
          return jsonResponse(<String, dynamic>{
            'id': data['kind'] == 'text' ? 'm1' : 'm2',
            'kind': data['kind'],
            'body': data['body'] ?? '',
            'propertyId': data['propertyId'],
            'createdAt': DateTime.now().toUtc().toIso8601String(),
            'mine': true,
          });
        }
        if (options.path == '/customer/favorites') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[
              <String, dynamic>{
                'property_id': 'p1',
                'property': <String, dynamic>{'name': 'The Aurora'},
              },
            ],
            'total': 1,
          });
        }
        if (options.path == '/mobile/catalog/properties/p1') {
          return jsonResponse(<String, dynamic>{
            'item': <String, dynamic>{
              'id': 'p1',
              'name': 'The Aurora',
              'price': 4500000000,
              'currency': 'VND',
            },
            'details': <String, dynamic>{},
          });
        }
        return baseResponse(
          options,
          conversations: <Map<String, dynamic>>[conversationRow()],
        );
      },
    );
    addTearDown(harness.dispose);
    await openMessages(harness, tester);
    await tester.tap(find.text('Trần Hoàng'));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationView), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Xin chào');
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(find.text('Xin chào'), findsWidgets);
    final RequestOptions textRequest = harness.adapter.requests.firstWhere(
      (r) => r.path.endsWith('/messages') && r.method == 'POST',
    );
    expect(textRequest.data['kind'], 'text');
    expect(textRequest.data['body'], 'Xin chào');
    await tester.tap(find.byTooltip('Đính kèm'));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh từ thư viện'), findsOneWidget);
    await tester.tap(find.text('Bất động sản đã lưu'));
    await tester.pumpAndSettle();
    expect(find.text('The Aurora'), findsOneWidget);
    await tester.tap(find.text('The Aurora'));
    await tester.pumpAndSettle();
    final RequestOptions propertyRequest = harness.adapter.requests.lastWhere(
      (r) => r.path.endsWith('/messages') && r.method == 'POST',
    );
    expect(propertyRequest.data['kind'], 'property');
    expect(propertyRequest.data['propertyId'], 'p1');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'notification target opens exact conversation and sign out clears',
    (tester) async {
      final AppHarness harness = AppHarness(
        initialSession: storedSession(
          expiresAt: DateTime.now().toUtc().add(const Duration(days: 7)),
        ),
        handler: (options) => baseResponse(
          options,
          conversations: <Map<String, dynamic>>[conversationRow()],
        ),
      );
      addTearDown(harness.dispose);
      await openMessages(harness, tester);
      final GoRouter router = GoRouter.of(
        tester.element(find.byType(UserShell)),
      );
      openNotificationTarget(
        router,
        const NotificationTarget(screen: 'conversation', id: conversationId),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ConversationView), findsOneWidget);
      expect(
        harness.adapter.requests.any(
          (r) => r.path == '/conversations/$conversationId/messages',
        ),
        isTrue,
      );
      unawaited(harness.sessions.signOut());
      await tester.pumpAndSettle();
      expect(harness.dependencies.conversations.items, isEmpty);
      expect(harness.dependencies.messagesOwner.isActive, isFalse);
    },
  );
}
