import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pose_mobile/features/assistant/models/photo_chat_models.dart';
import 'package:pose_mobile/features/assistant/services/photo_preparer.dart';

Uint8List pngWithAlpha() {
  final img.Image image = img.Image(width: 20, height: 10, numChannels: 4);
  image.setPixel(0, 0, img.ColorRgba8(255, 0, 0, 128));
  return Uint8List.fromList(img.encodePng(image));
}

Uint8List exifRotatedJpeg() {
  final img.Image image = img.Image(
    width: 40,
    height: 20,
    exif: img.ExifData(),
  );
  image.exif.imageIfd[0x0112] = img.IfdValueShort(6);
  return Uint8List.fromList(img.encodeJpg(image, quality: 90));
}

Uint8List noisyJpeg() {
  final img.Image image = img.Image(width: 1600, height: 1200);
  final Random random = Random(7);
  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      image.setPixel(
        x,
        y,
        img.ColorRgb8(
          random.nextInt(256),
          random.nextInt(256),
          random.nextInt(256),
        ),
      );
    }
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}

void main() {
  test(
    'decodes transparency, flattens to JPEG, and uses a stable name',
    () async {
      final ChatPhoto photo = await PhotoPreparer().preparePhoto(
        pngWithAlpha(),
      );
      expect(photo.filename, 'anh-1.jpg');
      expect(photo.contentType, 'image/jpeg');
      final img.Image decoded = img.decodeJpg(photo.bytes)!;
      expect(decoded.numChannels, 3);
      expect(decoded.getPixel(0, 0).r, greaterThan(100));
    },
  );

  test('bakes EXIF orientation and does not enlarge an image', () async {
    final ChatPhoto photo = await PhotoPreparer().preparePhoto(
      exifRotatedJpeg(),
    );
    final img.Image decoded = img.decodeJpg(photo.bytes)!;
    expect(decoded.width, 20);
    expect(decoded.height, 40);
  });

  test(
    'retries noisy output quality and stays within the upload budget',
    () async {
      final ChatPhoto photo = await PhotoPreparer().preparePhoto(noisyJpeg());
      expect(photo.bytes.length, lessThanOrEqualTo(1400000));
      expect(photo.filename, 'anh-1.jpg');
    },
  );

  test('rejects garbage and raw input over 25 MB', () async {
    final PhotoPreparer preparer = PhotoPreparer();
    await expectLater(
      preparer.preparePhoto(Uint8List.fromList(<int>[1, 2, 3])),
      throwsA(
        isA<PhotoException>().having(
          (PhotoException error) => error.kind,
          'kind',
          PhotoExceptionKind.invalid,
        ),
      ),
    );
    await expectLater(
      preparer.preparePhoto(Uint8List(25 * 1024 * 1024 + 1)),
      throwsA(
        isA<PhotoException>().having(
          (PhotoException error) => error.kind,
          'kind',
          PhotoExceptionKind.tooLarge,
        ),
      ),
    );
  });
}
