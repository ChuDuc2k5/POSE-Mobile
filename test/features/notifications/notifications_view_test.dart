import 'package:dio/dio.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/notifications/views/notification_format.dart';
import 'package:pose_mobile/features/shell/views/user_shell.dart';

import '../../support/app_harness.dart';

void main() {
  testWidgets('empty state is refreshable and fits a small scaled viewport', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: _emptyHandler,
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    expect(find.text('Chưa có thông báo nào'), findsOneWidget);
    expect(find.text('Khám phá bất động sản'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('first-load error shows the server message and retry works', (
    WidgetTester tester,
  ) async {
    bool broken = true;
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions options) async {
        if (options.path == '/notifications' && broken) {
          return jsonResponse(<String, dynamic>{
            'message': 'Không tải được',
          }, statusCode: 400);
        }
        if (options.path == '/notifications') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[_viewItem('one')],
            'nextCursor': null,
            'unreadCount': 1,
          });
        }
        return jsonResponse(<String, dynamic>{'total': 0});
      },
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    expect(find.text('Không tải được'), findsOneWidget);
    broken = false;
    await tester.tap(find.text('Thử lại').first);
    await tester.pumpAndSettle();
    expect(find.text('Tiêu đề one'), findsOneWidget);
  });

  testWidgets('swiping a row reveals the two accessible actions', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: _listHandler,
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    final Finder row = find.byKey(const ValueKey<String>('notification-one'));
    await tester.drag(row, const Offset(-220, 0));
    await tester.pumpAndSettle();
    expect(find.text('Đã đọc'), findsOneWidget);
    expect(find.text('Xoá'), findsOneWidget);
    await tester.tap(find.text('Đã đọc'));
    await tester.pumpAndSettle();
    expect(
      harness.adapter.requests.where(
        (RequestOptions request) => request.path == '/notifications/one/read',
      ),
      hasLength(1),
    );
    expect(find.text('Đã đọc'), findsNothing);

    await tester.drag(row, const Offset(-120, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xoá'));
    await tester.pumpAndSettle();
    expect(find.text('Tiêu đề one'), findsNothing);
  });

  testWidgets('long texts fit a small phone with large letters', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions options) async =>
          options.path == '/notifications'
          ? jsonResponse(<String, dynamic>{
              'items': <dynamic>[_viewItem('dài ' * 40)],
              'nextCursor': null,
              'unreadCount': 1,
            })
          : jsonResponse(<String, dynamic>{'total': 0}),
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification rows expose one combined screen-reader node', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: _listHandler,
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    final SemanticsNode node = tester.getSemantics(
      find.byKey(const ValueKey<String>('notification-one')),
    );
    expect(node.label, contains('Tiêu đề one'));
    expect(node.label, contains('Nội dung one'));
    expect(node.label, contains('chưa đọc'));
    semantics.dispose();
  });

  testWidgets('property, message, and unknown targets use their destinations', (
    WidgetTester tester,
  ) async {
    final List<Map<String, dynamic>> items = <Map<String, dynamic>>[
      _viewItem(
        'property',
        screen: 'property',
        targetId: '123e4567-e89b-12d3-a456-426614174000',
      ),
      _viewItem('message', screen: 'message', targetId: 'conversation-1'),
      _viewItem('appointment', screen: 'appointment', targetId: 'a1'),
    ];
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions options) async {
        if (options.path == '/notifications') {
          return jsonResponse(<String, dynamic>{
            'items': items,
            'nextCursor': null,
            'unreadCount': 3,
          });
        }
        return jsonResponse(<String, dynamic>{'total': 0});
      },
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    final GoRouter router = GoRouter.of(tester.element(find.byType(UserShell)));
    await tester.tap(find.text('Tiêu đề property'));
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      '/properties/123e4567-e89b-12d3-a456-426614174000',
    );
    router.go(AppRoutePaths.notifications);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiêu đề message'));
    await tester.pumpAndSettle();
    expect(
      router.routeInformationProvider.value.uri.path,
      AppRoutePaths.messages,
    );
    router.go(AppRoutePaths.notifications);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiêu đề appointment'));
    await tester.pumpAndSettle();
    expect(find.text('Nội dung appointment'), findsNWidgets(2));
    expect(
      find.text(
        notificationFullDate(DateTime.parse('2026-12-24T10:00:00+00:00')),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a non-UUID property target opens its detail sheet', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions options) async {
        if (options.path == '/notifications') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[
              _viewItem('property', screen: 'property', targetId: 'not-a-uuid'),
            ],
            'nextCursor': null,
            'unreadCount': 1,
          });
        }
        return jsonResponse(<String, dynamic>{'total': 0});
      },
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    await tester.tap(find.text('Tiêu đề property'));
    await tester.pumpAndSettle();
    expect(find.text('Nội dung property'), findsNWidgets(2));
  });

  testWidgets('mutation snackbar contains only the server message', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      handler: (RequestOptions options) async {
        if (options.path == '/notifications') {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[
              _viewItem('one', screen: 'message', targetId: 'conversation-1'),
            ],
            'nextCursor': null,
            'unreadCount': 1,
          });
        }
        if (options.path == '/notifications/one/read') {
          return jsonResponse(<String, dynamic>{
            'message': 'Máy chủ từ chối',
          }, statusCode: 400);
        }
        return jsonResponse(<String, dynamic>{'total': 0});
      },
    );
    addTearDown(harness.dispose);
    await _openTab(harness, tester);
    await tester.tap(find.text('Tiêu đề one'));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ từ chối'), findsWidgets);
    expect(find.textContaining('Thử lại'), findsNothing);
  });
}

Future<void> _openTab(AppHarness harness, WidgetTester tester) async {
  await harness.pump(tester);
  GoRouter.of(tester.element(find.byType(UserShell)))
      .go(AppRoutePaths.notifications);
  await tester.pumpAndSettle();
}

Future<ResponseBody> _emptyHandler(RequestOptions options) async {
  if (options.path == '/notifications') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[],
      'nextCursor': null,
      'unreadCount': 0,
    });
  }
  return jsonResponse(<String, dynamic>{'total': 0});
}

Future<ResponseBody> _listHandler(RequestOptions options) async {
  if (options.path == '/notifications') {
    return jsonResponse(<String, dynamic>{
      'items': <dynamic>[_viewItem('one')],
      'nextCursor': null,
      'unreadCount': 1,
    });
  }
  return jsonResponse(<String, dynamic>{'total': 0});
}

Map<String, dynamic> _viewItem(
  String id, {
  String screen = 'system',
  String targetId = 'one',
}) {
  return <String, dynamic>{
    'id': id,
    'kind': 'system',
    'title': 'Tiêu đề $id',
    'body': 'Nội dung $id',
    'data': <String, dynamic>{'screen': screen, 'id': targetId},
    'read_at': null,
    'created_at': '2026-12-24T10:00:00+00:00',
  };
}
