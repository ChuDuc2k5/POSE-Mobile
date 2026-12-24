import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/controllers/conversation_controller.dart';
import 'package:pose_mobile/features/messages/controllers/conversations_controller.dart';
import 'package:pose_mobile/features/messages/services/messages_service.dart';

import '../../support/app_harness.dart';
import 'conversations_controller_test.dart' show row;

Map<String, dynamic> message(int minute, {bool mine = true}) =>
    <String, dynamic>{
      'id': 'm$minute',
      'kind': 'text',
      'body': 'Tin $minute',
      'createdAt': '2026-12-22T10:${minute.toString().padLeft(2, '0')}:00Z',
      'mine': mine,
    };

ResponseBody page(List<Map<String, dynamic>> items, String? next) =>
    jsonResponse(<String, dynamic>{'items': items, 'nextCursor': next});

void main() {
  late AppHarness harness;
  tearDown(() => harness.dispose());

  ConversationController chat(
    Future<ResponseBody> Function(RequestOptions) handler,
  ) {
    harness = AppHarness(handler: handler);
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  test('a reload while older messages load does not block paging', () async {
    final Completer<ResponseBody> older = Completer<ResponseBody>();
    final ConversationController controller = chat((request) async {
      return switch (request.queryParameters['before']) {
        null => page(<Map<String, dynamic>>[message(30)], 'p2'),
        'p2' => older.future,
        _ => page(<Map<String, dynamic>>[message(10)], null),
      };
    });
    await controller.refresh();
    final Future<void> loading = controller.older();
    await controller.refresh();
    older.complete(page(<Map<String, dynamic>>[message(20)], 'p3'));
    await loading;
    expect(controller.paging, isFalse);
    await controller.refresh();
    expect(controller.cursor, 'p3', reason: 'older pages stay loaded');
    await controller.older();
    expect(controller.messages.map((m) => m.id), <String>['m10', 'm20', 'm30']);
    expect(controller.hasMore, isFalse);
  });

  test('a long absence starts over instead of hiding a gap', () async {
    bool later = false;
    final ConversationController controller = chat((request) async {
      return later
          ? page(<Map<String, dynamic>>[message(50), message(40)], 'gap')
          : page(<Map<String, dynamic>>[message(10)], null);
    });
    await controller.refresh();
    later = true;
    await controller.refresh();
    expect(controller.messages.map((m) => m.id), <String>['m40', 'm50']);
    expect(controller.cursor, 'gap');
  });

  test('messages found by a reload are marked as read when visible', () async {
    bool later = false;
    final ConversationController controller = chat((request) async {
      if (request.method == 'POST') return jsonResponse(<String, dynamic>{});
      return page(<Map<String, dynamic>>[
        if (later) message(20, mine: false),
        message(10),
      ], null);
    });
    int reads() => harness.adapter.requests
        .where((request) => request.path == '/conversations/c1/read')
        .length;
    await controller.refresh();
    controller.setVisible(true);
    await pumpEventQueue();
    expect(reads(), 1);
    await controller.refresh();
    await pumpEventQueue();
    expect(reads(), 1, reason: 'nothing new');
    later = true;
    await controller.refresh();
    await pumpEventQueue();
    expect(reads(), 2);
  });

  test('a background reload keeps the loaded rows and the position', () async {
    harness = AppHarness(
      handler: (request) async {
        if (request.path == '/conversations/unread-count') {
          return jsonResponse(<String, dynamic>{'total': 0});
        }
        return request.queryParameters.containsKey('cursor')
            ? page(<Map<String, dynamic>>[row('c2', 'Hà', 0)], 'p3')
            : page(<Map<String, dynamic>>[row('c1', 'Hoàng', 0)], 'p2');
      },
    );
    final ConversationsController list = ConversationsController(
      MessagesService(harness.client),
    );
    addTearDown(list.dispose);
    await list.refresh();
    await list.loadMore();
    bool sawLoading = false;
    list.addListener(() => sawLoading |= list.loading);
    await list.refresh();
    expect(list.items, hasLength(2));
    expect(sawLoading, isFalse);
    await list.loadMore();
    expect(harness.adapter.requests.last.queryParameters['cursor'], 'p3');
    await list.refresh(reset: true);
    expect(list.items.single.id, 'c1');
  });
}
