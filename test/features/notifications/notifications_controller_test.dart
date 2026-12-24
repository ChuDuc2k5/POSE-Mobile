import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/notifications/controllers/notifications_controller.dart';
import 'package:pose_mobile/features/notifications/models/notification.dart';
import 'package:pose_mobile/features/notifications/views/notification_format.dart';

import '../../support/app_harness.dart';

void main() {
  final DateTime now = DateTime.utc(2026, 12, 24, 10);

  test('models drop malformed items and map unknown kinds to system', () {
    final NotificationPage page = NotificationPage.fromJson(<String, dynamic>{
      'items': <dynamic>[
        <String, dynamic>{
          'id': 'one',
          'kind': 'future_kind',
          'title': 'T',
          'body': 'B',
          'data': <String, dynamic>{'screen': 'system', 'id': 'one'},
          'read_at': null,
          'created_at': '2026-12-24T10:00:00+00:00',
          'ignored': true,
        },
        <String, dynamic>{'id': 'broken'},
      ],
      'nextCursor': null,
      'unreadCount': 3,
    });
    expect(page.items, hasLength(1));
    expect(page.items.single.kind, NotificationKind.system);
    expect(page.items.single.data['screen'], 'system');
    expect(page.unreadCount, 3);
  });

  test('relative times and local day grouping use the injected clock', () {
    expect(
      notificationRelativeTime(
        DateTime(2026, 12, 24, 9, 59, 40),
        DateTime(2026, 12, 24, 10),
      ),
      'Vừa xong',
    );
    expect(
      notificationRelativeTime(
        DateTime(2026, 12, 24, 9, 20),
        DateTime(2026, 12, 24, 10),
      ),
      '40 phút trước',
    );
    expect(
      notificationRelativeTime(
        DateTime(2026, 12, 23, 23, 59),
        DateTime(2026, 12, 24, 0, 1),
      ),
      'Hôm qua',
    );
    expect(
      notificationIsToday(
        DateTime(2026, 12, 23, 23, 30),
        DateTime(2026, 12, 24, 9),
      ),
      isFalse,
    );
  });

  test('notification requests use exact query, preserve cursor encoding, and page once', () async {
    final AppHarness harness = AppHarness(
      initialSession: storedSession(),
      now: now,
      handler: (RequestOptions options) async {
        if (options.path == '/notifications') {
          if (options.queryParameters['cursor'] != null) {
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[
                _item('one', kind: 'appointment'),
                _item('two', kind: 'message'),
              ],
              'nextCursor': null,
              'unreadCount': 5,
            });
          }
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[_item('one')],
            'nextCursor': '2026-12-24 10:00:00.123456+00|cursor',
            'unreadCount': 5,
          });
        }
        if (options.path == '/conversations/unread-count') {
          return jsonResponse(<String, dynamic>{'total': 9});
        }
        return jsonResponse(<String, dynamic>{'ok': true});
      },
    );
    addTearDown(harness.dispose);
    final NotificationsController controller =
        harness.dependencies.notifications;
    await controller.refresh();
    final RequestOptions first = harness.adapter.requests.firstWhere(
      (RequestOptions request) => request.path == '/notifications',
    );
    expect(first.method, 'GET');
    expect(first.queryParameters, <String, dynamic>{'limit': '20'});
    await controller.loadNextPage();
    final RequestOptions second = harness.adapter.requests.lastWhere(
      (RequestOptions request) => request.path == '/notifications',
    );
    expect(second.queryParameters, <String, dynamic>{
      'cursor': '2026-12-24 10:00:00.123456+00|cursor',
      'limit': '20',
    });
    expect(
      second.uri.toString(),
      contains('cursor=2026-12-24+10%3A00%3A00.123456%2B00%7Ccursor'),
    );
    expect(controller.items.map((NotificationItem item) => item.id), <String>[
      'one',
      'two',
    ]);
    expect(controller.hasMore, isFalse);
    final int requestCount = harness.adapter.requests
        .where((RequestOptions request) => request.path == '/notifications')
        .length;
    await controller.loadNextPage();
    expect(
      harness.adapter.requests
          .where((RequestOptions request) => request.path == '/notifications')
          .length,
      requestCount,
    );
  });

  test('refresh keeps badge and page completion independent', () async {
    final Completer<ResponseBody> page = Completer<ResponseBody>();
    final Completer<ResponseBody> badge = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) {
        if (options.path == '/notifications') return page.future;
        if (options.path == '/conversations/unread-count') return badge.future;
        return Future<ResponseBody>.value(jsonResponse(<String, dynamic>{}));
      },
    );
    addTearDown(harness.dispose);
    final NotificationsController controller =
        harness.dependencies.notifications;
    final Future<void> refreshing = controller.refresh();
    badge.complete(jsonResponse(<String, dynamic>{'total': 7}));
    await pumpEventQueue();
    expect(controller.unreadMessages, 7);
    expect(controller.isLoading, isTrue);
    page.complete(
      jsonResponse(<String, dynamic>{
        'items': <dynamic>[_item('one')],
        'nextCursor': null,
        'unreadCount': 1,
      }),
    );
    await refreshing;
    expect(controller.items, hasLength(1));
  });

  test('stale chip answers cannot replace the selected kind', () async {
    final Completer<ResponseBody> all = Completer<ResponseBody>();
    final Completer<ResponseBody> appointment = Completer<ResponseBody>();
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) {
        if (options.path == '/notifications') {
          return options.queryParameters['kind'] == 'appointment'
              ? appointment.future
              : all.future;
        }
        return Future<ResponseBody>.value(
          jsonResponse(<String, dynamic>{'total': 0}),
        );
      },
    );
    addTearDown(harness.dispose);
    final NotificationsController controller =
        harness.dependencies.notifications;
    final Future<void> oldRefresh = controller.refresh();
    final Future<void> newRefresh = controller.selectKind(
      NotificationKind.appointment,
    );
    all.complete(
      jsonResponse(<String, dynamic>{
        'items': <dynamic>[_item('old')],
        'nextCursor': null,
        'unreadCount': 1,
      }),
    );
    appointment.complete(
      jsonResponse(<String, dynamic>{
        'items': <dynamic>[_item('new', kind: 'appointment')],
        'nextCursor': null,
        'unreadCount': 1,
      }),
    );
    await Future.wait<void>(<Future<void>>[oldRefresh, newRefresh]);
    expect(controller.kind, NotificationKind.appointment);
    expect(controller.items.single.id, 'new');
    final RequestOptions request = harness.adapter.requests.lastWhere(
      (RequestOptions value) => value.path == '/notifications',
    );
    expect(request.method, 'GET');
    expect(request.queryParameters, <String, dynamic>{
      'kind': 'appointment',
      'limit': '20',
    });
  });

  test(
    'paging failure waits for the retry button and stops on an empty page',
    () async {
      int pageCalls = 0;
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) async {
          if (options.path == '/notifications') {
            if (options.queryParameters['cursor'] == null) {
              return jsonResponse(<String, dynamic>{
                'items': <dynamic>[_item('one')],
                'nextCursor': 'cursor',
                'unreadCount': 1,
              });
            }
            pageCalls++;
            if (pageCalls == 1) {
              return jsonResponse(<String, dynamic>{
                'message': 'Trang lỗi',
              }, statusCode: 400);
            }
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[],
              'nextCursor': 'cursor-2',
              'unreadCount': 1,
            });
          }
          return jsonResponse(<String, dynamic>{'total': 0});
        },
      );
      addTearDown(harness.dispose);
      final NotificationsController controller =
          harness.dependencies.notifications;
      await controller.refresh();
      await controller.loadNextPage();
      expect(controller.pageErrorMessage, 'Trang lỗi');
      await controller.loadNextPage();
      expect(pageCalls, 1);
      await controller.loadNextPage(retry: true);
      expect(pageCalls, 2);
      expect(controller.hasMore, isFalse);
    },
  );
}

Map<String, dynamic> _item(
  String id, {
  String kind = 'system',
  String? readAt,
}) {
  return <String, dynamic>{
    'id': id,
    'kind': kind,
    'title': 'Tiêu đề $id',
    'body': 'Nội dung $id',
    'data': <String, dynamic>{'screen': 'system', 'id': id},
    'read_at': readAt,
    'created_at': '2026-12-24T10:00:00+00:00',
  };
}
