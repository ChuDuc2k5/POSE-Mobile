import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/account/controllers/avatar_controller.dart';

Future<Uint8List> _fourQuarterImage() async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 8, 8),
    ui.Paint()..color = const ui.Color(0xFFFF0000),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(8, 0, 8, 8),
    ui.Paint()..color = const ui.Color(0xFF00FF00),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 8, 8, 8),
    ui.Paint()..color = const ui.Color(0xFF0000FF),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(8, 8, 8, 8),
    ui.Paint()..color = const ui.Color(0xFFFFFF00),
  );
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(16, 16);
  final ByteData data = (await image.toByteData(
    format: ui.ImageByteFormat.png,
  ))!;
  image.dispose();
  picture.dispose();
  return data.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('avatar permission messages', () {
    test('camera denial is the camera sentence', () {
      expect(
        AvatarController.permissionMessage('camera_access_denied'),
        'TERAVA chưa được cấp quyền dùng máy ảnh. Hãy bật trong cài đặt của điện thoại.',
      );
    });

    test('camera restriction is the camera sentence', () {
      expect(
        AvatarController.permissionMessage('camera_access_restricted'),
        contains('máy ảnh'),
      );
    });

    test('photo denial is the library sentence', () {
      expect(
        AvatarController.permissionMessage('photo_access_denied'),
        'TERAVA chưa được cấp quyền dùng thư viện ảnh. Hãy bật trong cài đặt của điện thoại.',
      );
    });

    test('unrelated platform codes do not become permission errors', () {
      expect(AvatarController.permissionMessage('other'), isNull);
    });
  });

  group('visible image rectangle', () {
    test('starts at the centre for a landscape image', () {
      expect(
        visibleImageRect(const ui.Size(1600, 900), 320, 1, Offset.zero),
        const ui.Rect.fromLTWH(350, 0, 900, 900),
      );
    });

    test('starts at the centre for a portrait image', () {
      expect(
        visibleImageRect(const ui.Size(900, 1600), 320, 1, Offset.zero),
        const ui.Rect.fromLTWH(0, 350, 900, 900),
      );
    });

    test('uses the requested zoom', () {
      expect(
        visibleImageRect(const ui.Size(1600, 900), 320, 2, Offset.zero),
        const ui.Rect.fromLTWH(575, 225, 450, 450),
      );
    });

    test('clamps scale below one', () {
      expect(
        visibleImageRect(const ui.Size(1600, 900), 320, .2, Offset.zero),
        visibleImageRect(const ui.Size(1600, 900), 320, 1, Offset.zero),
      );
    });

    test('clamps scale above four', () {
      expect(
        visibleImageRect(const ui.Size(1600, 900), 320, 8, Offset.zero),
        visibleImageRect(const ui.Size(1600, 900), 320, 4, Offset.zero),
      );
    });

    test('right pan moves to the left source pixels', () {
      final ui.Rect rect = visibleImageRect(
        const ui.Size(1600, 900),
        320,
        1,
        const Offset(40, 0),
      );
      expect(rect.left, lessThan(350));
      expect(rect.top, 0);
    });

    test('left pan cannot leave empty space', () {
      final ui.Rect rect = visibleImageRect(
        const ui.Size(1600, 900),
        320,
        1,
        const Offset(-10000, 0),
      );
      expect(rect.left, 700);
      expect(rect.right, 1600);
    });

    test('bottom pan cannot leave empty space', () {
      final ui.Rect rect = visibleImageRect(
        const ui.Size(900, 1600),
        320,
        1,
        const Offset(0, -10000),
      );
      expect(rect.top, 700);
      expect(rect.bottom, 1600);
    });
  });

  group('PNG crop', () {
    testWidgets('always returns the requested square size', (tester) async {
      final ui.Size? size = await tester.runAsync(() async {
        final Uint8List output = await cropTo512Png(await _fourQuarterImage());
        final ui.Codec codec = await ui.instantiateImageCodec(output);
        try {
          final ui.FrameInfo frame = await codec.getNextFrame();
          try {
            return ui.Size(
              frame.image.width.toDouble(),
              frame.image.height.toDouble(),
            );
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });
      expect(size, const ui.Size(512, 512));
    });

    testWidgets('scales a small image up to 512', (tester) async {
      final ui.Size? size = await tester.runAsync(() async {
        final Uint8List output = await cropTo512Png(
          await _fourQuarterImage(),
          sourceRect: const ui.Rect.fromLTWH(0, 0, 4, 4),
        );
        final ui.Codec codec = await ui.instantiateImageCodec(output);
        try {
          final ui.FrameInfo frame = await codec.getNextFrame();
          try {
            return ui.Size(
              frame.image.width.toDouble(),
              frame.image.height.toDouble(),
            );
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });
      expect(size, const ui.Size(512, 512));
    });

    testWidgets('source rectangle selects the top right quarter', (
      tester,
    ) async {
      final List<int>? pixel = await tester.runAsync(() async {
        final Uint8List output = await cropTo512Png(
          await _fourQuarterImage(),
          sourceRect: const ui.Rect.fromLTWH(8, 0, 8, 8),
        );
        final ui.Codec codec = await ui.instantiateImageCodec(output);
        try {
          final ui.FrameInfo frame = await codec.getNextFrame();
          try {
            final ByteData data = (await frame.image.toByteData(
              format: ui.ImageByteFormat.rawRgba,
            ))!;
            final int offset = (256 * 512 + 256) * 4;
            return <int>[
              data.getUint8(offset),
              data.getUint8(offset + 1),
              data.getUint8(offset + 2),
            ];
          } finally {
            frame.image.dispose();
          }
        } finally {
          codec.dispose();
        }
      });
      expect(pixel, <int>[0, 255, 0]);
    });

    testWidgets('invalid bytes report the unreadable image error', (
      tester,
    ) async {
      final Object? error = await tester.runAsync<Object?>(() async {
        try {
          await cropTo512Png(Uint8List.fromList(<int>[1, 2, 3]));
          return null;
        } catch (exception) {
          return exception;
        }
      });
      expect(error, isA<FormatException>());
      expect((error! as FormatException).message, unreadableAvatarMessage);
    });
  });
}
