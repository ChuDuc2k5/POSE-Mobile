import 'dart:async';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';

class MockAssistantService extends Mock implements AssistantService {}

class RequestPicker implements PhotoPicker {
  RequestPicker(this.bytes);

  final List<Uint8List> bytes;

  @override
  bool get hasCamera => true;
  @override
  Future<Uint8List?> camera() async => bytes.isEmpty ? null : bytes.first;
  @override
  Future<List<Uint8List>> gallery(int limit) async => bytes;
  @override
  Future<List<Uint8List>> retrieveLostData() async => bytes;
}

class RequestPreparer extends PhotoPreparer {
  @override
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async => ChatPhoto(
    bytes: bytes,
    filename: 'from-preparer.jpg',
    contentType: 'image/jpeg',
  );
}

Map<String, dynamic> listing({required int image, required bool usable}) =>
    <String, dynamic>{
      'image': image,
      'is_property': usable,
      'readable': usable,
      'code': usable ? 'A$image' : null,
      'title': usable ? 'Căn $image' : null,
      'transaction_type': null,
      'property_type': null,
      'price_vnd': null,
      'area_m2': null,
      'bedrooms': null,
      'location': null,
      'legal': null,
    };

Map<String, dynamic> photoAnswer({
  String status = 'ok',
  String relation = 'unsure',
  String reply = 'Đã đọc ảnh',
}) => <String, dynamic>{
  'session': <String, dynamic>{'id': 'session-1'},
  'status': status,
  'reply': reply,
  'relation': relation,
  'listings': <dynamic>[
    listing(image: 1, usable: true),
    listing(image: 2, usable: false),
  ],
  'comparison': null,
  'sources': <dynamic>[],
  'related': <dynamic>[],
  'criteria': <String, dynamic>{'area_m2': 70},
  'clarify': null,
  'pending_actions': <dynamic>[],
};

ChatController makeController(MockAssistantService service) => ChatController(
  service,
  instantResponses: true,
  photoPicker: RequestPicker(<Uint8List>[
    Uint8List.fromList(<int>[1]),
  ]),
  photoPreparer: RequestPreparer(),
);

void stubSend(
  MockAssistantService service,
  Future<Map<String, dynamic>> response,
) {
  when(
    () => service.sendPhotos(
      any(),
      message: any(named: 'message'),
      sessionId: any(named: 'sessionId'),
      cancelToken: any(named: 'cancelToken'),
    ),
  ).thenAnswer((_) => response);
}

void main() {
  setUpAll(() => registerFallbackValue(CancelToken()));

  test(
    'sends numbered photos, allows empty text, and adds one user bubble',
    () async {
      final MockAssistantService service = MockAssistantService();
      stubSend(service, Future<Map<String, dynamic>>.value(photoAnswer()));
      final ChatController chat = makeController(service);
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      await chat.sendPhotos('');
      final List<ChatMessage> users = chat.messages
          .where((ChatMessage message) => message.role == ChatRole.user)
          .toList();
      expect(users, hasLength(1));
      expect(users.single.photos.single.filename, 'anh-1.jpg');
      verify(
        () => service.sendPhotos(
          any(),
          message: '',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
    },
  );

  test(
    'INVALID_FILE restores photos and the composer text with badPhoto',
    () async {
      final MockAssistantService service = MockAssistantService();
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiException(
          kind: ApiFailureKind.validation,
          status: 400,
          code: 'INVALID_FILE',
          message: 'Ảnh 1 không hợp lệ.',
        ),
      );
      final ChatController chat = makeController(service);
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      await chat.sendPhotos('Mô tả');
      expect(chat.messages, isEmpty);
      expect(chat.photos, hasLength(1));
      expect(chat.badPhoto, 1);
      expect(chat.takeRestoredText(), 'Mô tả');
      expect(chat.takeRestoredText(), isNull);
      await chat.addFromGallery();
      expect(chat.photos, hasLength(2));
      expect(chat.badPhoto, 1);
      chat.removePhoto(0);
      expect(chat.badPhoto, isNull);
      expect(chat.photoNotice, isNull);
    },
  );

  test(
    '503 is not resent, 502 is resent once, and SESSION_CONFLICT drops session',
    () async {
      final MockAssistantService service = MockAssistantService();
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiException(
          kind: ApiFailureKind.unavailable,
          status: 503,
          message: 'Tạm dừng',
        ),
      );
      final ChatController noRetry = makeController(service);
      addTearDown(noRetry.dispose);
      await noRetry.addFromGallery();
      await noRetry.sendPhotos('a');
      verify(
        () => service.sendPhotos(
          any(),
          message: 'a',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);

      reset(service);
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenThrow(
        const ApiException(
          kind: ApiFailureKind.unknown,
          status: 502,
          message: 'Ngủ',
        ),
      );
      final ChatController gateway = makeController(service);
      addTearDown(gateway.dispose);
      await gateway.addFromGallery();
      await gateway.sendPhotos('b');
      verify(
        () => service.sendPhotos(
          any(),
          message: 'b',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(2);
    },
  );

  test(
    'manual retry reuses the photos and does not add another user bubble',
    () async {
      final MockAssistantService service = MockAssistantService();
      int calls = 0;
      when(
        () => service.sendPhotos(
          any(),
          message: any(named: 'message'),
          sessionId: any(named: 'sessionId'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer((_) {
        calls++;
        return calls == 1
            ? Future<Map<String, dynamic>>.error(
                const ApiException(
                  kind: ApiFailureKind.rateLimited,
                  status: 429,
                  message: 'Chậm',
                ),
              )
            : Future<Map<String, dynamic>>.value(photoAnswer());
      });
      final ChatController chat = makeController(service);
      addTearDown(chat.dispose);
      await chat.addFromGallery();
      await chat.sendPhotos('Giữ ảnh');
      await chat.retry();
      expect(
        chat.messages.where((ChatMessage item) => item.role == ChatRole.user),
        hasLength(1),
      );
      verify(
        () => service.sendPhotos(
          any(),
          message: 'Giữ ảnh',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(2);
    },
  );

  test('SESSION_CONFLICT resends once after dropping the session', () async {
    final MockAssistantService service = MockAssistantService();
    int calls = 0;
    when(
      () => service.sendPhotos(
        any(),
        message: any(named: 'message'),
        sessionId: any(named: 'sessionId'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) {
      calls++;
      return calls == 1
          ? Future<Map<String, dynamic>>.error(
              const ApiException(
                kind: ApiFailureKind.validation,
                status: 409,
                code: 'SESSION_CONFLICT',
                message: 'Phiên xung đột',
              ),
            )
          : Future<Map<String, dynamic>>.value(photoAnswer());
    });
    final ChatController chat = makeController(service);
    addTearDown(chat.dispose);
    await chat.addFromGallery();
    await chat.sendPhotos('Xung đột');
    expect(chat.messages.last.status, ChatStatus.done);
    verify(
      () => service.sendPhotos(
        any(),
        message: 'Xung đột',
        sessionId: null,
        cancelToken: any(named: 'cancelToken'),
      ),
    ).called(2);
  });

  test(
    'confirm body has exact listings, nulls, mode, and original message',
    () async {
      final MockAssistantService service = MockAssistantService();
      stubSend(
        service,
        Future<Map<String, dynamic>>.value(
          photoAnswer(status: 'needs_grouping', relation: 'unsure'),
        ),
      );
      final List<Map<String, dynamic>> bodies = <Map<String, dynamic>>[];
      when(() => service.confirmPhotos(any(), any())).thenAnswer((invocation) {
        bodies.add(
          Map<String, dynamic>.from(invocation.positionalArguments[0] as Map),
        );
        return Future<Map<String, dynamic>>.value(photoAnswer());
      });
      final ChatController chat = makeController(service);
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      await chat.sendPhotos('Nhóm giúp mình');
      final ChatMessage answer = chat.messages.last;
      await chat.choosePhotoMode(answer.id, same: true);
      expect(bodies.single, <String, dynamic>{
        'session_id': 'session-1',
        'listings': <Map<String, dynamic>>[
          listing(image: 1, usable: true),
          listing(image: 2, usable: false),
        ],
        'mode': 'same',
        'message': 'Nhóm giúp mình',
        'store_transcript': true,
      });
    },
  );

  test('criteria from a photo answer is used by the next text chat', () async {
    final MockAssistantService service = MockAssistantService();
    stubSend(service, Future<Map<String, dynamic>>.value(photoAnswer()));
    final List<Map<String, dynamic>> bodies = <Map<String, dynamic>>[];
    when(() => service.chat(any(), cancelToken: any(named: 'cancelToken')))
        .thenAnswer((invocation) {
          bodies.add(
            Map<String, dynamic>.from(invocation.positionalArguments[0] as Map),
          );
          return Future<ApiStream>.value(
            ApiStream(
              json: <String, dynamic>{
                'session': <String, dynamic>{'id': 'session-1'},
                'reply': 'Đáp',
                'criteria': <String, dynamic>{'area_m2': 70},
              },
            ),
          );
        });
    final ChatController chat = makeController(service);
    addTearDown(chat.dispose);
    await chat.addFromGallery();
    await chat.sendPhotos('Ảnh');
    await chat.send('Căn hộ');
    expect(bodies.single['criteria'], <String, dynamic>{'area_m2': 70});
  });

  test('stop during upload ignores the late answer', () async {
    final MockAssistantService service = MockAssistantService();
    final Completer<Map<String, dynamic>> late =
        Completer<Map<String, dynamic>>();
    when(
      () => service.sendPhotos(
        any(),
        message: any(named: 'message'),
        sessionId: any(named: 'sessionId'),
        cancelToken: any(named: 'cancelToken'),
      ),
    ).thenAnswer((_) => late.future);
    final ChatController chat = makeController(service);
    addTearDown(chat.dispose);
    await chat.addFromGallery();
    final Future<void> request = chat.sendPhotos('Muộn');
    await Future<void>.delayed(Duration.zero);
    await chat.stop();
    late.complete(photoAnswer(reply: 'Không được hiện'));
    await request;
    expect(chat.messages.last.text, isEmpty);
    expect(chat.messages.last.status, ChatStatus.stopped);
  });
}
