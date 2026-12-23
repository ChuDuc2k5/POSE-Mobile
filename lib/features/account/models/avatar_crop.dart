import 'dart:typed_data';
import 'dart:ui' as ui;

const String unreadableAvatarMessage =
    'Ảnh này không đọc được. Vui lòng chọn ảnh khác.';

ui.Rect visibleImageRect(
  ui.Size imageSize,
  double window,
  double scale,
  ui.Offset offset,
) {
  final double shortest = imageSize.width < imageSize.height
      ? imageSize.width
      : imageSize.height;
  if (shortest <= 0 || window <= 0) return ui.Rect.zero;
  final double safeScale = scale.clamp(1.0, 4.0).toDouble();
  final double side = shortest / safeScale;
  final double pixelsPerLogicalPixel = window / shortest * safeScale;
  final double centerX =
      imageSize.width / 2 - offset.dx / pixelsPerLogicalPixel;
  final double centerY =
      imageSize.height / 2 - offset.dy / pixelsPerLogicalPixel;
  final double left = (centerX - side / 2).clamp(0.0, imageSize.width - side);
  final double top = (centerY - side / 2).clamp(0.0, imageSize.height - side);
  return ui.Rect.fromLTWH(left, top, side, side);
}

ui.Rect cropRectForImage(
  ui.Size imageSize,
  double window,
  double scale,
  ui.Offset offset,
) => visibleImageRect(imageSize, window, scale, offset);

Future<Uint8List> cropTo512Png(
  Uint8List bytes, {
  ui.Rect? sourceRect,
  int outputSize = 512,
}) async {
  ui.Codec? codec;
  ui.Image? image;
  ui.Image? output;
  ui.Picture? picture;
  try {
    codec = await ui.instantiateImageCodec(bytes);
    final ui.FrameInfo frame = await codec.getNextFrame();
    image = frame.image;
    if (image.width * image.height > 16000000) {
      throw const FormatException(unreadableAvatarMessage);
    }
    final double side = image.width < image.height
        ? image.width.toDouble()
        : image.height.toDouble();
    final ui.Rect source =
        (sourceRect ??
                ui.Rect.fromLTWH(
                  (image.width - side) / 2,
                  (image.height - side) / 2,
                  side,
                  side,
                ))
            .intersect(
              ui.Rect.fromLTWH(
                0,
                0,
                image.width.toDouble(),
                image.height.toDouble(),
              ),
            );
    if (source.width <= 0 || source.height <= 0) {
      throw const FormatException(unreadableAvatarMessage);
    }
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final ui.Canvas canvas = ui.Canvas(recorder);
    final ui.Rect destination = ui.Rect.fromLTWH(
      0,
      0,
      outputSize.toDouble(),
      outputSize.toDouble(),
    );
    canvas.drawImageRect(
      image,
      source,
      destination,
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    picture = recorder.endRecording();
    output = await picture.toImage(outputSize, outputSize);
    final ByteData? data = await output.toByteData(
      format: ui.ImageByteFormat.png,
    );
    if (data == null) throw const FormatException(unreadableAvatarMessage);
    return data.buffer.asUint8List();
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException(unreadableAvatarMessage);
  } finally {
    picture?.dispose();
    output?.dispose();
    image?.dispose();
    codec?.dispose();
  }
}
