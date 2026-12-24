import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/services/messages_service.dart';
import 'package:pose_mobile/core/network/api_exception.dart';

import '../../support/app_harness.dart';

void main() {
  test(
    'conversation cursor and message body follow the API contract',
    () async {
      final AppHarness harness = AppHarness(
        handler: (options) async {
          if (options.path == '/conversations') {
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[],
              'nextCursor': null,
            });
          }
          return jsonResponse(<String, dynamic>{
            'id': 'm1',
            'kind': 'text',
            'body': 'Xin chào',
            'createdAt': '2026-12-22T10:00:00Z',
            'mine': true,
          });
        },
      );
      final MessagesService service = MessagesService(harness.client);
      await service.conversations(cursor: 'opaque |+ cursor');
      await service.sendText(
        'c1',
        '11111111-1111-4111-8111-111111111111',
        'Xin chào',
      );
      expect(harness.adapter.requests[0].path, '/conversations');
      expect(
        harness.adapter.requests[0].queryParameters['cursor'],
        'opaque |+ cursor',
      );
      expect(harness.adapter.requests[0].uri.query, contains('%2B'));
      expect(harness.adapter.requests[0].uri.query, isNot(contains('|')));
      expect(harness.adapter.requests[1].path, '/conversations/c1/messages');
      expect(harness.adapter.requests[1].data, <String, dynamic>{
        'clientId': '11111111-1111-4111-8111-111111111111',
        'kind': 'text',
        'body': 'Xin chào',
      });
      harness.dispose();
    },
  );

  test(
    'create omits null property and property send has only three keys',
    () async {
      final AppHarness harness = AppHarness(
        handler: (options) async {
          if (options.path == '/conversations') {
            return jsonResponse(<String, dynamic>{
              'id': 'c1',
              'counterpart': <String, dynamic>{'name': 'Hà'},
            });
          }
          return jsonResponse(<String, dynamic>{
            'id': 'm1',
            'kind': 'property',
            'body': '',
            'propertyId': 'p1',
            'createdAt': '2026-12-22T10:00:00Z',
            'mine': true,
          });
        },
      );
      final MessagesService service = MessagesService(harness.client);
      await service.create();
      await service.create(propertyId: 'p1');
      await service.sendProperty('c1', 'client-1', 'p1');
      expect(harness.adapter.requests[0].data, <String, dynamic>{});
      expect(harness.adapter.requests[1].data, <String, dynamic>{
        'propertyId': 'p1',
      });
      expect(harness.adapter.requests[2].data, <String, dynamic>{
        'clientId': 'client-1',
        'kind': 'property',
        'propertyId': 'p1',
      });
      harness.dispose();
    },
  );

  test(
    'older cursor, read, unread count and favorites use exact paths',
    () async {
      final AppHarness harness = AppHarness(
        handler: (options) async {
          if (options.path.endsWith('/messages')) {
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[],
              'nextCursor': null,
            });
          }
          if (options.path == '/conversations/unread-count') {
            return jsonResponse(<String, dynamic>{'total': 7});
          }
          if (options.path == '/customer/favorites') {
            return jsonResponse(<String, dynamic>{
              'items': <dynamic>[],
              'total': 0,
            });
          }
          return jsonResponse(<String, dynamic>{});
        },
      );
      final MessagesService service = MessagesService(harness.client);
      await service.messages('c1', before: 'old |+ cursor');
      await service.markRead('c1');
      expect(await service.unreadCount(), 7);
      await service.favorites(page: 2);
      expect(harness.adapter.requests.map((r) => r.path), <String>[
        '/conversations/c1/messages',
        '/conversations/c1/read',
        '/conversations/unread-count',
        '/customer/favorites',
      ]);
      expect(
        harness.adapter.requests[0].queryParameters['before'],
        'old |+ cursor',
      );
      expect(harness.adapter.requests[3].queryParameters, <String, dynamic>{
        'page': '2',
        'pageSize': '50',
      });
      harness.dispose();
    },
  );

  test('image upload uses one file and clientId field', () async {
    final AppHarness harness = AppHarness(
      handler: (options) async => jsonResponse(<String, dynamic>{
        'id': 'm1',
        'kind': 'image',
        'body': '',
        'createdAt': '2026-12-22T10:00:00Z',
        'mine': true,
      }),
    );
    await MessagesService(harness.client).sendImage(
      'c1',
      'client-1',
      Uint8List.fromList(<int>[1, 2, 3]),
      'anh.jpg',
    );
    final RequestOptions request = harness.adapter.requests.single;
    expect(request.path, '/conversations/c1/images');
    final FormData form = request.data as FormData;
    expect(form.fields, hasLength(1));
    expect(form.fields.single.key, 'clientId');
    expect(form.fields.single.value, 'client-1');
    expect(form.files.single.key, 'file');
    expect(form.files.single.value.filename, 'anh.jpg');
    harness.dispose();
  });

  test('image budget caps calls at ten per fifteen minutes', () async {
    DateTime now = DateTime.utc(2026, 12, 22, 10);
    final AppHarness harness = AppHarness(
      handler: (options) async => jsonResponse(<String, dynamic>{
        'id': 'm1',
        'kind': 'image',
        'body': '',
        'createdAt': '2026-12-22T10:00:00Z',
        'mine': true,
      }),
    );
    final MessagesService service = MessagesService(
      harness.client,
      clock: () => now,
    );
    for (int i = 0; i < 10; i++) {
      await service.sendImage(
        'c1',
        'client-$i',
        Uint8List.fromList(<int>[1, 2, 3]),
        'anh.jpg',
      );
    }
    await expectLater(
      service.sendImage(
        'c1',
        'client-11',
        Uint8List.fromList(<int>[1, 2, 3]),
        'anh.jpg',
      ),
      throwsA(
        isA<ApiException>().having((error) => error.code, 'code', 'RATE_LIMIT'),
      ),
    );
    expect(harness.adapter.requests, hasLength(10));
    now = now.add(const Duration(minutes: 16));
    await service.sendImage(
      'c1',
      'client-12',
      Uint8List.fromList(<int>[1, 2, 3]),
      'anh.jpg',
    );
    expect(harness.adapter.requests, hasLength(11));
    harness.dispose();
  });
}
