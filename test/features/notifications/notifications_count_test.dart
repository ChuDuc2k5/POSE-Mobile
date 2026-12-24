import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/notifications/controllers/notifications_controller.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> _row(String id, {bool read = false}) => <String, dynamic>{
  'id': id,
  'kind': 'system',
  'title': 'Tiêu đề $id',
  'body': 'Nội dung $id',
  'data': <String, dynamic>{},
  'read_at': read ? '2026-12-24T11:00:00+00:00' : null,
  'created_at': '2026-12-24T10:00:00+00:00',
};

ResponseBody _page(List<Map<String, dynamic>> rows, int unread) => jsonResponse(
  <String, dynamic>{'items': rows, 'nextCursor': null, 'unreadCount': unread},
);

/// The badge must follow the server once it has confirmed a change.
void main() {
  late List<Map<String, dynamic>> rows;
  late int unread;
  Completer<void>? holdPage;
  late AppHarness harness;
  late NotificationsController controller;

  setUp(() async {
    rows = <Map<String, dynamic>>[_row('one'), _row('two')];
    unread = 5;
    holdPage = null;
    harness = AppHarness(
      handler: (RequestOptions options) async {
        if (options.path == '/notifications') {
          final ResponseBody answer = _page(rows, unread);
          await holdPage?.future;
          return answer;
        }
        return jsonResponse(<String, dynamic>{'total': 0});
      },
    );
    controller = harness.dependencies.notifications;
    await controller.refresh();
  });
  tearDown(() => harness.dispose());

  test('a confirmed deletion is subtracted only once', () async {
    await controller.deleteNotification(controller.items.first);
    expect(controller.unreadCount, 4);
    rows = <Map<String, dynamic>>[_row('two')];
    unread = 4;
    await controller.refresh();
    await controller.refresh();
    expect(controller.unreadCount, 4);
  });

  test('a confirmed read outside the shown page is not subtracted', () async {
    await controller.markRead(controller.items.first);
    rows = <Map<String, dynamic>>[_row('two')];
    unread = 4;
    await controller.refresh();
    expect(controller.unreadCount, 4);
  });

  test('new notifications count again after reading everything', () async {
    await controller.markAllRead();
    expect(controller.unreadCount, 0);
    rows = <Map<String, dynamic>>[
      _row('three'),
      _row('one', read: true),
      _row('two', read: true),
    ];
    unread = 1;
    await controller.refresh();
    expect(controller.unreadCount, 1);
    expect(controller.items.first.unread, isTrue);
  });

  test(
    'an answer sent before a deletion does not bring the row back',
    () async {
      holdPage = Completer<void>();
      final Future<void> refreshing = controller.refresh();
      await pumpEventQueue();
      await controller.deleteNotification(controller.items.first);
      holdPage!.complete();
      await refreshing;
      expect(controller.items.single.id, 'two');
      expect(controller.unreadCount, 4);
    },
  );

  test('reading everything wins over an answer already on its way', () async {
    final Completer<void> hold = holdPage = Completer<void>();
    unawaited(controller.refresh());
    await pumpEventQueue();
    rows = <Map<String, dynamic>>[
      _row('one', read: true),
      _row('two', read: true),
    ];
    unread = 0;
    holdPage = null;
    await controller.markAllRead();
    hold.complete();
    await pumpEventQueue();
    expect(controller.unreadCount, 0);
    expect(controller.items.every((item) => !item.unread), isTrue);
  });
}
