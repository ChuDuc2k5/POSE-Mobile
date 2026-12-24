import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/controllers/conversation_controller.dart';
import 'package:pose_mobile/features/messages/models/message_models.dart';
import 'package:pose_mobile/features/messages/services/messages_service.dart';
import 'package:pose_mobile/features/messages/services/messages_realtime.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> message(String id, String body, {bool mine = true}) =>
    <String, dynamic>{
      'id': id,
      'kind': 'text',
      'body': body,
      'createdAt': '2026-12-22T10:00:00Z',
      'mine': mine,
    };

class ConnectedRealtime implements MessagesRealtime {
  final StreamController<Map<String, dynamic>> incoming =
      StreamController<Map<String, dynamic>>.broadcast(sync: true);
  @override
  bool get connected => true;
  @override
  Stream<Map<String, dynamic>> get events => incoming.stream;
  @override
  Future<void> connect() async {}
  @override
  void disconnect() {}
  @override
  void typing(String conversationId) {}
}

void main() {
  test(
    'socket echo before HTTP answer replaces optimistic message once',
    () async {
      final Completer<ResponseBody> answer = Completer<ResponseBody>();
      final AppHarness harness = AppHarness(
        handler: (options) async {
          if (options.method == 'POST') return answer.future;
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[],
            'nextCursor': null,
          });
        },
      );
      final ConversationController controller = ConversationController(
        'c1',
        MessagesService(harness.client),
        clock: () => DateTime.utc(2026, 12, 22, 10),
      );
      final Future<void> sending = controller.send(' Xin chào ');
      await Future<void>.value();
      expect(controller.messages.single.delivery, MessageDelivery.sending);
      controller.receive(
        ConversationMessage.fromJson(message('m1', 'Xin chào')),
      );
      answer.complete(jsonResponse(message('m1', 'Xin chào')));
      await sending;
      expect(controller.messages, hasLength(1));
      expect(controller.messages.single.id, 'm1');
      expect(controller.messages.single.delivery, MessageDelivery.sent);
      expect((harness.adapter.requests.single.data as Map)['body'], 'Xin chào');
      controller.dispose();
      harness.dispose();
    },
  );

  test('HTTP answer before echo is deduped by server id', () async {
    final AppHarness harness = AppHarness(
      handler: (options) async => jsonResponse(message('m1', 'Chào bạn')),
    );
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    await controller.send('Chào bạn');
    controller.receive(ConversationMessage.fromJson(message('m1', 'Chào bạn')));
    expect(controller.messages, hasLength(1));
    controller.dispose();
    harness.dispose();
  });

  test('retry keeps clientId and failed message can be deleted', () async {
    int posts = 0;
    final AppHarness harness = AppHarness(
      handler: (options) async {
        posts++;
        if (posts == 1) {
          return jsonResponse(<String, dynamic>{
            'code': 'RATE_LIMIT',
            'message': 'Gửi quá nhanh',
          }, statusCode: 429);
        }
        return jsonResponse(message('m2', 'Xin chào'));
      },
    );
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    await controller.send('Xin chào');
    expect(controller.messages.single.delivery, MessageDelivery.failed);
    final String id = controller.messages.single.clientId!;
    expect(id, matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4')));
    await controller.retry(id);
    expect(controller.messages.single.id, 'm2');
    expect(
      harness.adapter.requests.map((r) => (r.data as Map)['clientId']),
      <String>[id, id],
    );
    controller.dispose();
    harness.dispose();
  });

  test('newest and older pages merge in stable chronological order', () async {
    final AppHarness harness = AppHarness(
      handler: (options) async {
        if (options.queryParameters.containsKey('before')) {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[message('m1', 'Cũ')],
            'nextCursor': null,
          });
        }
        return jsonResponse(<String, dynamic>{
          'items': <dynamic>[
            <String, dynamic>{
              ...message('m2', 'Mới'),
              'createdAt': '2026-12-22T11:00:00Z',
            },
          ],
          'nextCursor': 'older |+ cursor',
        });
      },
    );
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    await controller.refresh();
    await controller.older();
    await controller.refresh();
    expect(controller.messages.map((m) => m.id), <String>['m1', 'm2']);
    expect(
      harness.adapter.requests[1].queryParameters['before'],
      'older |+ cursor',
    );
    controller.dispose();
    harness.dispose();
  });

  test('read request occurs only after visible and not after hide', () async {
    final AppHarness harness = AppHarness(
      handler: (options) async => jsonResponse(<String, dynamic>{}),
    );
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    await controller.markRead();
    expect(harness.adapter.requests, isEmpty);
    controller.setVisible(true);
    await controller.markRead();
    expect(
      harness.adapter.requests.map((r) => r.path),
      contains('/conversations/c1/read'),
    );
    controller.setVisible(false);
    final int before = harness.adapter.requests.length;
    controller.receive(
      ConversationMessage.fromJson(message('m3', 'Tin mới', mine: false)),
    );
    expect(harness.adapter.requests.length, before);
    controller.dispose();
    harness.dispose();
  });

  test(
    'Sales read event alone enables Đã xem at or after message time',
    () async {
      final AppHarness harness = AppHarness(
        handler: (options) async => jsonResponse(<String, dynamic>{}),
      );
      final ConnectedRealtime realtime = ConnectedRealtime();
      final MessagesRealtimeOwner owner = MessagesRealtimeOwner(realtime);
      owner.enter(Object(), conversationId: 'c1', reload: () async {});
      final ConversationController controller = ConversationController(
        'c1',
        MessagesService(harness.client),
        owner: owner,
      );
      final ConversationMessage sent = ConversationMessage.fromJson(
        message('m1', 'Xin chào'),
      );
      controller.receive(sent);
      expect(controller.seen(sent), isFalse);
      realtime.incoming.add(<String, dynamic>{
        'event': 'conversation:read',
        'conversationId': 'c1',
        'readerRole': 'User',
        'readAt': '2026-12-22T11:00:00Z',
      });
      await pumpEventQueue();
      expect(controller.seen(sent), isFalse);
      realtime.incoming.add(<String, dynamic>{
        'event': 'conversation:read',
        'conversationId': 'c1',
        'readerRole': 'Sales',
        'readAt': '2026-12-22T09:00:00Z',
      });
      await pumpEventQueue();
      expect(controller.seen(sent), isFalse);
      realtime.incoming.add(<String, dynamic>{
        'event': 'conversation:read',
        'conversationId': 'c1',
        'readerRole': 'Sales',
        'readAt': '2026-12-22T10:00:00Z',
      });
      await pumpEventQueue();
      expect(controller.seen(sent), isTrue);
      controller.dispose();
      owner.dispose();
      realtime.incoming.close();
      harness.dispose();
    },
  );

  test('expired image URL reloads its page only once', () async {
    int pages = 0;
    final AppHarness harness = AppHarness(
      handler: (options) async {
        pages++;
        return jsonResponse(<String, dynamic>{
          'items': <dynamic>[
            <String, dynamic>{
              'id': 'image-1',
              'kind': 'image',
              'body': '',
              'url': pages == 1 ? 'https://test/old' : 'https://test/new',
              'createdAt': '2026-12-22T10:00:00Z',
              'mine': false,
            },
          ],
          'nextCursor': null,
        });
      },
    );
    final ConversationController controller = ConversationController(
      'c1',
      MessagesService(harness.client),
    );
    await controller.refresh();
    await controller.refreshImage('image-1');
    await controller.refreshImage('image-1');
    expect(controller.messages.single.url, 'https://test/new');
    expect(pages, 2);
    controller.dispose();
    harness.dispose();
  });
}
