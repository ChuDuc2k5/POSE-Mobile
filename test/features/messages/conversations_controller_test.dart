import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/controllers/conversations_controller.dart';
import 'package:pose_mobile/features/messages/models/message_models.dart';
import 'package:pose_mobile/features/messages/services/messages_service.dart';

import '../../support/app_harness.dart';

Map<String, dynamic> row(String id, String name, int unread) =>
    <String, dynamic>{
      'id': id,
      'counterpart': <String, dynamic>{'name': name, 'role': 'Sales'},
      'property': null,
      'lastMessage': <String, dynamic>{
        'kind': 'text',
        'preview': 'Xin chào',
        'createdAt': '2026-12-22T10:00:00Z',
        'mine': false,
      },
      'unreadCount': unread,
    };

void main() {
  test('pages, accent-free search, event order and badge are live', () async {
    final AppHarness harness = AppHarness(
      handler: (options) async {
        if (options.path == '/conversations/unread-count') {
          return jsonResponse(<String, dynamic>{'total': 5});
        }
        if (options.queryParameters.containsKey('cursor')) {
          return jsonResponse(<String, dynamic>{
            'items': <dynamic>[row('c2', 'Lê Thị Hà', 2)],
            'nextCursor': null,
          });
        }
        return jsonResponse(<String, dynamic>{
          'items': <dynamic>[row('c1', 'Trần Hoàng', 3)],
          'nextCursor': 'next |+ cursor',
        });
      },
    );
    final ConversationsController controller = ConversationsController(
      MessagesService(harness.client),
    );
    await controller.refresh();
    expect(controller.unreadCount, 5);
    await controller.loadMore();
    expect(controller.search('tran').single.id, 'c1');
    expect(controller.search('le thi').single.id, 'c2');
    expect(
      harness.adapter.requests[2].queryParameters['cursor'],
      'next |+ cursor',
    );
    final ConversationMessage incoming = ConversationMessage.fromJson(
      <String, dynamic>{
        'id': 'm3',
        'kind': 'text',
        'body': 'Tin mới',
        'createdAt': '2026-12-22T11:00:00Z',
        'mine': false,
      },
    );
    controller.upsertMessage('c2', incoming);
    controller.upsertMessage('c2', incoming);
    expect(controller.items.first.id, 'c2');
    expect(controller.items.first.preview, 'Tin mới');
    expect(controller.items.first.unreadCount, 3);
    expect(controller.unreadCount, 6);
    controller.markRead('c2');
    expect(controller.unreadCount, 3);
    controller.drafts['c2'] = 'Chưa gửi';
    controller.clear();
    expect(controller.items, isEmpty);
    expect(controller.drafts, isEmpty);
    expect(controller.unreadCount, 0);
    controller.dispose();
    harness.dispose();
  });

  test('push lookup stops after five list pages', () async {
    int pages = 0;
    final AppHarness harness = AppHarness(
      handler: (options) async {
        if (options.path == '/conversations/unread-count') {
          return jsonResponse(<String, dynamic>{'total': 0});
        }
        pages++;
        return jsonResponse(<String, dynamic>{
          'items': <dynamic>[row('c$pages', 'Tên $pages', 0)],
          'nextCursor': 'p$pages',
        });
      },
    );
    final ConversationsController controller = ConversationsController(
      MessagesService(harness.client),
    );
    expect(await controller.findItem('missing'), isNull);
    expect(pages, 5);
    controller.dispose();
    harness.dispose();
  });
}
