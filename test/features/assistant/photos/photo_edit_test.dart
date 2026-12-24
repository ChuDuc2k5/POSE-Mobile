import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';
import 'package:pose_mobile/features/assistant/views/utils/photo_edit.dart';

class _Service extends Mock implements AssistantService {}

class _Picker implements PhotoPicker {
  @override
  bool get hasCamera => false;

  @override
  Future<Uint8List?> camera() async => null;

  @override
  Future<List<Uint8List>> gallery(int limit) async => <Uint8List>[
    Uint8List.fromList(<int>[1]),
    Uint8List.fromList(<int>[2]),
  ];

  @override
  Future<List<Uint8List>> retrieveLostData() async => <Uint8List>[];
}

class _Preparer extends PhotoPreparer {
  @override
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async =>
      ChatPhoto(bytes: bytes, filename: 'photo.jpg', contentType: 'image/jpeg');
}

void main() {
  setUpAll(() => registerFallbackValue(CancelToken()));

  test('parses the supported price and area formats without guessing', () {
    expect(parsePhotoPrice('6,1 tỷ'), 6100000000);
    expect(parsePhotoPrice('6.1 ty'), 6100000000);
    expect(parsePhotoPrice('850 triệu'), 850000000);
    expect(parsePhotoPrice('15tr'), 15000000);
    expect(parsePhotoPrice('4.850.000.000'), 4850000000);
    expect(parsePhotoPrice('4 tỷ 850'), 4850000000);
    expect(parsePhotoPrice('4 tỷ 850 triệu'), 4850000000);
    expect(parsePhotoArea('82,5 m²'), 82.5);
    expect(parsePhotoArea('82 m2'), 82);
    expect(parsePhotoArea('1.200'), 1200);
    expect(parsePhotoPrice('15 triệu/tháng'), 15000000);
    expect(parsePhotoBedrooms('3'), 3);
    expect(parsePhotoPrice(''), isNull);
    expect(
      () => parsePhotoPrice('không rõ'),
      throwsA(isA<PhotoEditException>()),
    );
    expect(() => parsePhotoBedrooms('101'), throwsA(isA<PhotoEditException>()));
    for (final String value in <String>['5.2', '6', '5200', '0', '4 tỷ 5']) {
      expect(
        () => parsePhotoPrice(value),
        throwsA(isA<PhotoEditException>()),
        reason: value,
      );
    }
    expect(
      () => parsePhotoPrice('1.234 tỷ'),
      throwsA(isA<PhotoEditException>()),
    );
  });

  test(
    'invalid server photo blocks a second send until the bad tile is removed',
    () async {
      final _Service service = _Service();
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
      final ChatController chat = ChatController(
        service,
        photoPicker: _Picker(),
        photoPreparer: _Preparer(),
      );
      addTearDown(chat.dispose);

      await chat.addFromGallery();
      await chat.sendPhotos('Mô tả');
      await chat.sendPhotos('Gửi lại');
      verify(
        () => service.sendPhotos(
          any(),
          message: 'Mô tả',
          sessionId: null,
          cancelToken: any(named: 'cancelToken'),
        ),
      ).called(1);
    },
  );
}
