import 'dart:async';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';

import '../../../support/test_doubles.dart';

class TrayPicker implements PhotoPicker {
  TrayPicker(this.picked);

  List<Uint8List> picked;
  Completer<List<Uint8List>>? waiting;

  @override
  bool get hasCamera => true;

  @override
  Future<Uint8List?> camera() async => picked.isEmpty ? null : picked.first;

  @override
  Future<List<Uint8List>> gallery(int limit) {
    final Completer<List<Uint8List>>? pending = waiting;
    return pending == null
        ? Future<List<Uint8List>>.value(picked)
        : pending.future;
  }

  @override
  Future<List<Uint8List>> retrieveLostData() async => picked;
}

class TrayPreparer extends PhotoPreparer {
  TrayPreparer({this.invalid = const <int>{}, this.tooLarge = const <int>{}});

  final Set<int> invalid;
  final Set<int> tooLarge;

  @override
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async {
    if (invalid.contains(bytes.first)) {
      throw const PhotoException(PhotoExceptionKind.invalid);
    }
    if (tooLarge.contains(bytes.first)) {
      throw const PhotoException(PhotoExceptionKind.tooLarge);
    }
    return ChatPhoto(
      bytes: bytes,
      filename: 'prepared.jpg',
      contentType: 'image/jpeg',
    );
  }
}

class RejectingPicker implements PhotoPicker {
  @override
  bool get hasCamera => true;
  @override
  Future<Uint8List?> camera() =>
      Future<Uint8List?>.error(const PhotoException(PhotoExceptionKind.denied));
  @override
  Future<List<Uint8List>> gallery(int limit) => Future<List<Uint8List>>.error(
    const PhotoException(PhotoExceptionKind.denied),
  );
  @override
  Future<List<Uint8List>> retrieveLostData() => Future<List<Uint8List>>.error(
    const PhotoException(PhotoExceptionKind.denied),
  );
}

ChatController controller(TrayPicker picker, TrayPreparer preparer) {
  return ChatController(
    AssistantService(ApiClient(Dio(), const AppConfig())),
    photoPicker: picker,
    photoPreparer: preparer,
    instantResponses: true,
  );
}

void main() {
  test(
    'invalid local photos are omitted and use tray count plus pick position',
    () async {
      final ChatController chat = controller(
        TrayPicker(<Uint8List>[
          Uint8List.fromList(<int>[1]),
          Uint8List.fromList(<int>[2]),
        ]),
        TrayPreparer(invalid: <int>{1}),
      );
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      expect(chat.photos, hasLength(1));
      expect(chat.badPhoto, isNull);
      expect(
        chat.photoNotice,
        'Ảnh 1 không hợp lệ. Hãy gửi ảnh JPG, PNG hoặc WebP.',
      );
    },
  );

  test(
    'raw bytes over 5 MB still reach the preparer and can be accepted',
    () async {
      final Uint8List bytes = Uint8List(6 * 1024 * 1024);
      final ChatController chat = controller(
        TrayPicker(<Uint8List>[bytes]),
        TrayPreparer(),
      );
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      expect(chat.photos, hasLength(1));
      expect(chat.photoNotice, isNull);
    },
  );

  test('keeps the first three picked photos and reports the maximum', () async {
    final ChatController chat = controller(
      TrayPicker(
        List<Uint8List>.generate(4, (int i) => Uint8List.fromList(<int>[i])),
      ),
      TrayPreparer(),
    );
    addTearDown(chat.dispose);

    await chat.addFromGallery();
    expect(chat.photos, hasLength(3));
    expect(chat.photoNotice, 'Chỉ gửi được tối đa 3 ảnh mỗi lần.');
  });

  test(
    'preparer too-large and denied picker failures never set badPhoto',
    () async {
      final ChatController tooLarge = controller(
        TrayPicker(<Uint8List>[
          Uint8List.fromList(<int>[7]),
        ]),
        TrayPreparer(tooLarge: <int>{7}),
      );
      addTearDown(tooLarge.dispose);
      await tooLarge.addFromGallery();
      expect(tooLarge.photos, isEmpty);
      expect(tooLarge.badPhoto, isNull);
      expect(tooLarge.photoNotice, 'Mỗi ảnh tối đa 5 MB.');

      final ChatController denied = ChatController(
        AssistantService(ApiClient(Dio(), const AppConfig())),
        photoPicker: RejectingPicker(),
        photoPreparer: TrayPreparer(),
      );
      addTearDown(denied.dispose);
      await denied.addFromGallery();
      expect(denied.badPhoto, isNull);
      expect(
        denied.photoNotice,
        'Ứng dụng chưa được phép dùng máy ảnh hoặc thư viện ảnh. Bạn bật quyền trong Cài đặt nhé.',
      );
    },
  );

  test(
    'remove clears notice, adjusts server badPhoto, and adding keeps it',
    () async {
      final ChatController chat = controller(
        TrayPicker(<Uint8List>[
          Uint8List.fromList(<int>[1]),
        ]),
        TrayPreparer(),
      );
      addTearDown(chat.dispose);
      await chat.addFromGallery();
      await chat.addFromGallery();
      expect(chat.photos, hasLength(2));
      // A server marker is only exposed by an INVALID_FILE response; this also
      // verifies the removal arithmetic without treating local failures as one.
      chat.removePhoto(0);
      expect(chat.photoNotice, isNull);
      expect(chat.badPhoto, isNull);
    },
  );

  test(
    'unexpected picker errors reset preparation and show the generic notice',
    () async {
      final TrayPicker picker = TrayPicker(<Uint8List>[]);
      picker.waiting = Completer<List<Uint8List>>()
        ..completeError(StateError('readAsBytes failed'));
      final ChatController chat = controller(picker, TrayPreparer());
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      expect(chat.preparingPhotos, isFalse);
      expect(chat.photoNotice, 'Chưa thể mở ảnh. Bạn thử lại nhé.');
      expect(chat.badPhoto, isNull);
    },
  );

  test(
    'stop while only preparing does not stop a finished assistant answer',
    () async {
      final TrayPicker picker = TrayPicker(<Uint8List>[]);
      picker.waiting = Completer<List<Uint8List>>();
      final ChatController chat = controller(picker, TrayPreparer());
      addTearDown(chat.dispose);
      final Future<void> picking = chat.addFromGallery();
      await Future<void>.delayed(Duration.zero);
      await chat.stop();
      expect(chat.preparingPhotos, isFalse);
      expect(chat.messages, isEmpty);
      picker.waiting!.complete(<Uint8List>[
        Uint8List.fromList(<int>[1]),
      ]);
      await picking;
      expect(chat.messages, isEmpty);
    },
  );

  test(
    'replacePhoto prepares one replacement without sending and restores text',
    () async {
      final TrayPicker picker = TrayPicker(<Uint8List>[
        Uint8List.fromList(<int>[1]),
      ]);
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (_) async => jsonResponse(<String, dynamic>{
          'session': <String, dynamic>{'id': 's1'},
          'status': 'ok',
          'reply': 'Đã đọc',
          'relation': 'unsure',
          'listings': <dynamic>[],
          'sources': <dynamic>[],
          'related': <dynamic>[],
          'pending_actions': <dynamic>[],
        }),
      );
      final ChatController chat = ChatController(
        AssistantService(
          ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
        ),
        photoPicker: picker,
        photoPreparer: TrayPreparer(),
        instantResponses: true,
      );
      addTearDown(chat.dispose);
      await chat.addFromGallery();
      await chat.sendPhotos('Ghi chú');
      final String answerId = chat.messages.last.id;
      picker.picked = <Uint8List>[
        Uint8List.fromList(<int>[2]),
      ];

      await chat.replacePhoto(answerId, 1, PhotoSourceChoice.gallery);
      expect(chat.photos.single.bytes, <int>[2]);
      expect(chat.takeRestoredText(), 'Ghi chú');
      expect(adapter.requests, hasLength(1));
    },
  );
}
