import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/models/message_models.dart';
import 'package:pose_mobile/features/messages/models/message_time.dart';
import 'package:pose_mobile/features/messages/models/saved_home.dart';

void main() {
  test(
    'message parser retains server identity, UTC timestamp and image URL',
    () {
      final ConversationMessage message = ConversationMessage.fromJson(
        <String, dynamic>{
          'id': 'm2',
          'kind': 'image',
          'body': '',
          'createdAt': '2026-12-22T10:00:00Z',
          'mine': false,
          'url': 'https://example.test/signed',
        },
      );
      expect(message.id, 'm2');
      expect(message.kind, MessageKind.image);
      expect(message.createdAt.isUtc, isTrue);
      expect(message.url, 'https://example.test/signed');
    },
  );

  test('conversation page keeps counterpart, property and unread fields', () {
    final ConversationPage page = ConversationPage.fromJson(<String, dynamic>{
      'items': <dynamic>[
        <String, dynamic>{
          'id': 'c1',
          'counterpart': <String, dynamic>{
            'name': 'Lê Thị Hà',
            'role': 'Sales',
          },
          'property': <String, dynamic>{'id': 'p1', 'name': 'Nhà A'},
          'lastMessage': <String, dynamic>{
            'kind': 'text',
            'preview': 'Xin chào',
            'createdAt': '2026-12-22T17:30:00Z',
            'mine': true,
          },
          'unreadCount': 3,
        },
      ],
      'nextCursor': 'opaque |+ cursor',
    });
    expect(page.nextCursor, 'opaque |+ cursor');
    expect(page.items.single.name, 'Lê Thị Hà');
    expect(page.items.single.propertyId, 'p1');
    expect(page.items.single.unreadCount, 3);
    expect(page.items.single.mine, isTrue);
  });

  test('message page is parsed without reversing server order', () {
    final MessagePage page = MessagePage.fromJson(<String, dynamic>{
      'items': <dynamic>[
        <String, dynamic>{
          'id': 'new',
          'kind': 'property',
          'propertyId': 'p1',
          'createdAt': '2026-12-22T12:00:00Z',
          'mine': true,
        },
        <String, dynamic>{
          'id': 'old',
          'kind': 'appointment',
          'appointmentId': 'a1',
          'createdAt': '2026-12-21T12:00:00Z',
          'mine': false,
        },
      ],
      'nextCursor': 'before',
    });
    expect(page.items.map((m) => m.id), <String>['new', 'old']);
    expect(page.items.first.propertyId, 'p1');
    expect(page.items.last.appointmentId, 'a1');
  });

  test('Vietnam time uses UTC plus seven across midnight', () {
    final DateTime now = DateTime.utc(2026, 12, 23, 1);
    expect(conversationTime(DateTime.utc(2026, 12, 22, 17, 30), now), '00:30');
    expect(
      conversationTime(DateTime.utc(2026, 12, 21, 17, 30), now),
      'Hôm qua',
    );
    expect(daySeparator(DateTime.utc(2026, 12, 20), now), '20/12/2026');
  });

  test('saved home reads the RPC property wrapper', () {
    final SavedHome? home = SavedHome.fromJson(<String, dynamic>{
      'property_id': 'p1',
      'property': <String, dynamic>{'name': 'The Aurora'},
    });
    expect(home?.id, 'p1');
    expect(home?.name, 'The Aurora');
    expect(
      SavedHome.fromJson(<String, dynamic>{
        'property_id': 'p2',
        'property': null,
      }),
      isNull,
    );
  });
}
