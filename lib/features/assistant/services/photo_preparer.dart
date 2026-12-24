import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/photo_chat_models.dart';

enum PhotoExceptionKind { invalid, tooLarge, denied, failed }

class PhotoException implements Exception {
  const PhotoException(this.kind);

  final PhotoExceptionKind kind;
}

class PhotoPreparer {
  Future<ChatPhoto> preparePhoto(Uint8List bytes) async {
    if (bytes.length > 25 * 1024 * 1024) {
      throw const PhotoException(PhotoExceptionKind.tooLarge);
    }
    late final List<int> jpeg;
    try {
      jpeg = await Isolate.run<List<int>>(() => _prepareJpeg(bytes));
    } on PhotoException {
      rethrow;
    } catch (_) {
      throw const PhotoException(PhotoExceptionKind.invalid);
    }
    return ChatPhoto(
      bytes: Uint8List.fromList(jpeg),
      filename: 'anh-1.jpg',
      contentType: 'image/jpeg',
    );
  }
}

List<int> _prepareJpeg(Uint8List bytes) {
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const PhotoException(PhotoExceptionKind.invalid);
  }
  img.Image image = img.bakeOrientation(decoded);
  image = _flattenOnWhite(_fitInside(image, 1600));
  for (final int quality in <int>[82, 70, 55]) {
    final List<int> encoded = img.encodeJpg(image, quality: quality);
    if (encoded.length <= _maxEncodedBytes) return encoded;
  }
  // Very noisy photos stay heavy at any quality, so they lose size instead.
  for (final int side in <int>[1280, 1024]) {
    final List<int> encoded = img.encodeJpg(
      _fitInside(image, side),
      quality: 55,
    );
    if (encoded.length <= _maxEncodedBytes) return encoded;
  }
  throw const PhotoException(PhotoExceptionKind.tooLarge);
}

// The host in front of the server refuses requests over 4.5 MB in total.
const int _maxEncodedBytes = 1300000;

img.Image _fitInside(img.Image image, int side) {
  final int longest = image.width > image.height ? image.width : image.height;
  if (longest <= side) return image;
  final double scale = side / longest;
  int scaled(int value) => (value * scale).round().clamp(1, side);
  return img.copyResize(
    image,
    width: scaled(image.width),
    height: scaled(image.height),
    interpolation: img.Interpolation.average,
  );
}

img.Image _flattenOnWhite(img.Image source) {
  if (!source.hasAlpha) return source.convert(numChannels: 3);
  final img.Image result = img.Image(
    width: source.width,
    height: source.height,
    numChannels: 3,
  );
  for (int y = 0; y < source.height; y++) {
    for (int x = 0; x < source.width; x++) {
      final img.Pixel pixel = source.getPixel(x, y);
      final num alpha = pixel.aNormalized;
      result.setPixel(
        x,
        y,
        img.ColorRgb8(
          (pixel.r * alpha + 255 * (1 - alpha)).round(),
          (pixel.g * alpha + 255 * (1 - alpha)).round(),
          (pixel.b * alpha + 255 * (1 - alpha)).round(),
        ),
      );
    }
  }
  return result;
}
