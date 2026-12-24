import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/notifications/controllers/notifications_controller.dart';
import 'package:pose_mobile/features/notifications/models/notification.dart';

import '../../support/app_harness.dart';

void main() {
  test(
    'optimistic read, read-all, delete, rollback, and clear are safe',
    () async {
      final Completer<ResponseBody> read = Completer<ResponseBody>();
      final Completer<ResponseBody> readAll = Completer<ResponseBody>();
      final Completer<ResponseBody> delete = Completer<ResponseBody>();
      final Completer<ResponseBody> clearPage = Completer<ResponseBody>();
      int pageCalls = 0;
      final AppHarness harness = AppHarness(
        handler: (RequestOptions options) {
          if (options.path == '/notifications') {
            pageCalls++;
            if (pageCalls == 1) {
              return Future<ResponseBody>.value(
                jsonResponse(<String, dynamic>{
                  'items': <dynamic>[_item('one'), _item('two')],
                  'nextCursor': null,
                  'unreadCount': 45,
                }),
              );
            }
            return clearPage.future;
          }
          if (options.path.endsWith('/read') &&
              options.path != '/notifications/read-all') {
            return read.future;
          }
          if (options.path == '/notifications/read-all') return readAll.future;
          if (options.method == 'DELETE') return delete.future;
          return Future<ResponseBody>.value(
            jsonResponse(<String, dynamic>{'total': 0}),
          );
        },
      );
      addTearDown(harness.dispose);
      final NotificationsController controller =
          harness.dependencies.notifications;
      await controller.refresh();
      final NotificationItem first = controller.items.first;
      final Future<void> reading = controller.markRead(first);
      expect(controller.items.first.unread, isFalse);
      expect(controller.unreadCount, 44);
      read.complete(
        jsonResponse(<String, dynamic>{'updated': true}, statusCode: 500),
      );
      await expectLater(reading, throwsA(isA<Object>()));
      final RequestOptions readRequest = harness.adapter.requests.lastWhere(
        (RequestOptions request) => request.path == '/notifications/one/read',
      );
      expect(readRequest.method, 'POST');
      expect(readRequest.data, isNull);
      expect(controller.items.first.unread, isTrue);
      final Future<void> readingAll = controller.markAllRead();
      expect(controller.unreadCount, 0);
      readAll.complete(
        jsonResponse(<String, dynamic>{'updated': 0}, statusCode: 500),
      );
      await expectLater(readingAll, throwsA(isA<Object>()));
      final RequestOptions readAllRequest = harness.adapter.requests.lastWhere(
        (RequestOptions request) => request.path == '/notifications/read-all',
      );
      expect(readAllRequest.method, 'POST');
      expect(readAllRequest.data, isNull);
      expect(controller.unreadCount, 45);
      final Future<void> deleting = controller.deleteNotification(first);
      expect(controller.items, hasLength(1));
      expect(controller.unreadCount, 44);
      delete.complete(
        jsonResponse(<String, dynamic>{'deleted': false}, statusCode: 500),
      );
      await expectLater(deleting, throwsA(isA<Object>()));
      final RequestOptions deleteRequest = harness.adapter.requests.lastWhere(
        (RequestOptions request) => request.path == '/notifications/one',
      );
      expect(deleteRequest.method, 'DELETE');
      expect(deleteRequest.data, isNull);
      expect(controller.items, hasLength(2));
      expect(controller.unreadCount, 45);
      final Future<void> pending = controller.refresh();
      controller.clear();
      clearPage.complete(
        jsonResponse(<String, dynamic>{
          'items': <dynamic>[_item('new-account')],
          'nextCursor': null,
          'unreadCount': 1,
        }),
      );
      await pending;
      expect(controller.items, isEmpty);
      expect(controller.unreadCount, 0);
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
