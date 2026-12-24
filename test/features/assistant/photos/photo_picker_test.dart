import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/features/assistant/services/photo_picker.dart';

class FakeImagePicker extends Mock implements ImagePicker {}

void main() {
  late FakeImagePicker picker;

  setUpAll(() => registerFallbackValue(ImageSource.gallery));

  setUp(() {
    picker = FakeImagePicker();
  });

  test(
    'uses source support, gallery limit, resize, and quality options',
    () async {
      when(() => picker.supportsImageSource(ImageSource.camera))
          .thenReturn(false);
      when(
        () => picker.pickMultiImage(
          limit: any(named: 'limit'),
          maxWidth: any(named: 'maxWidth'),
          maxHeight: any(named: 'maxHeight'),
          imageQuality: any(named: 'imageQuality'),
        ),
      ).thenAnswer(
        (_) async => <XFile>[
          XFile.fromData(Uint8List.fromList(<int>[1, 2])),
        ],
      );
      final ImagePickerPhotoPicker service = ImagePickerPhotoPicker(
        picker: picker,
      );

      expect(service.hasCamera, isFalse);
      expect(await service.gallery(2), <Uint8List>[
        Uint8List.fromList(<int>[1, 2]),
      ]);
      verify(
        () => picker.pickMultiImage(
          limit: 2,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        ),
      ).called(1);
    },
  );

  test(
    'uses pickImage when one slot remains and reads a lost single file',
    () async {
      when(
        () => picker.pickImage(
          source: any(named: 'source'),
          maxWidth: any(named: 'maxWidth'),
          maxHeight: any(named: 'maxHeight'),
          imageQuality: any(named: 'imageQuality'),
        ),
      ).thenAnswer((_) async => XFile.fromData(Uint8List.fromList(<int>[3])));
      when(() => picker.retrieveLostData()).thenAnswer(
        (_) async => LostDataResponse(
          file: XFile.fromData(Uint8List.fromList(<int>[4])),
        ),
      );
      final ImagePickerPhotoPicker service = ImagePickerPhotoPicker(
        picker: picker,
      );

      expect(await service.gallery(1), <Uint8List>[
        Uint8List.fromList(<int>[3]),
      ]);
      expect(await service.retrieveLostData(), <Uint8List>[
        Uint8List.fromList(<int>[4]),
      ]);
    },
  );

  test('only access-denied platform codes become denied', () async {
    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        maxHeight: any(named: 'maxHeight'),
        imageQuality: any(named: 'imageQuality'),
      ),
    ).thenThrow(PlatformException(code: 'camera_access_denied_without_prompt'));
    final ImagePickerPhotoPicker denied = ImagePickerPhotoPicker(
      picker: picker,
    );
    await expectLater(
      denied.camera(),
      throwsA(
        isA<PhotoException>().having(
          (PhotoException error) => error.kind,
          'kind',
          PhotoExceptionKind.denied,
        ),
      ),
    );

    when(
      () => picker.pickImage(
        source: any(named: 'source'),
        maxWidth: any(named: 'maxWidth'),
        maxHeight: any(named: 'maxHeight'),
        imageQuality: any(named: 'imageQuality'),
      ),
    ).thenThrow(PlatformException(code: 'plugin_failed'));
    await expectLater(
      denied.camera(),
      throwsA(
        isA<PhotoException>().having(
          (PhotoException error) => error.kind,
          'kind',
          PhotoExceptionKind.failed,
        ),
      ),
    );
  });
}
