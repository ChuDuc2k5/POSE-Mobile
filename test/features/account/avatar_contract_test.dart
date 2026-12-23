// Acceptance cases for the profile photo, written by the reviewer.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/account/views/avatar_preview_view.dart';
import 'package:pose_mobile/features/account/views/widgets/avatar_photo.dart';
import 'package:pose_mobile/features/account/views/widgets/avatar_sheet.dart';
import 'package:provider/provider.dart';

import '../../support/app_harness.dart';

class _Picker implements AvatarPicker {
  AvatarPick? next;
  Object? failure;
  int calls = 0;

  @override
  bool get hasCamera => true;
  @override
  Future<AvatarPick?> camera() => gallery();
  @override
  Future<AvatarPick?> gallery() async {
    calls++;
    if (failure != null) throw failure!;
    return next;
  }

  @override
  Future<AvatarPick?> retrieveLostData() async => null;
}

/// Four quarters: red, green / blue, yellow.
Future<Uint8List> _photo(int width, int height) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder);
  final double w = width / 2;
  final double h = height / 2;
  void fill(double x, double y, int color) =>
      canvas.drawRect(Rect.fromLTWH(x, y, w, h), Paint()..color = Color(color));
  fill(0, 0, 0xFFFF0000);
  fill(w, 0, 0xFF00FF00);
  fill(0, h, 0xFF0000FF);
  fill(w, h, 0xFFFFFF00);
  final ui.Image image = await recorder.endRecording().toImage(width, height);
  final ByteData data = (await image.toByteData(
    format: ui.ImageByteFormat.png,
  ))!;
  return data.buffer.asUint8List();
}

Future<List<int>> _pixel(List<int> png, int x, int y) async {
  final ui.Codec codec = await ui.instantiateImageCodec(
    Uint8List.fromList(png),
  );
  final ui.Image image = (await codec.getNextFrame()).image;
  final ByteData data = (await image.toByteData())!;
  final int at = (y * image.width + x) * 4;
  return <int>[data.getUint8(at), data.getUint8(at + 1), data.getUint8(at + 2)];
}

Map<String, dynamic> _profile({int version = 7, String? avatar}) =>
    <String, dynamic>{
      'message': 'Đã cập nhật ảnh đại diện.',
      'profile': <String, dynamic>{
        'name': 'Minh Anh',
        'phone': '+84909123456',
        'phoneVerified': true,
        'notificationsEnabled': true,
        'version': version,
        'avatarUrl': avatar,
      },
    };

class _Page {
  _Page(this.tester, this.harness, this.picker);

  final WidgetTester tester;
  final AppHarness harness;
  final _Picker picker;

  ProfileController get profile => harness.dependencies.profile;
  List<RequestOptions> get uploads => harness.adapter.requests
      .where((RequestOptions value) => value.path == '/account/avatar')
      .toList();

  /// Pictures are decoded outside the test clock.
  Future<void> settle([int steps = 12]) async {
    for (int step = 0; step < steps; step++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> choose() async {
    await tester.tap(find.text('Mở'));
    await settle();
    await tester.tap(find.text('Chọn từ thư viện'));
    await settle();
  }

  Future<List<int>> sentPng(int index) async {
    final FormData form = uploads[index].data as FormData;
    return (await tester.runAsync(
      () =>
          form.files.single.value.clone().finalize().expand((v) => v).toList(),
    ))!;
  }
}

Future<_Page> _open(
  WidgetTester tester, {
  int width = 1600,
  int height = 900,
  Size screen = const Size(390, 844),
  double scale = 1,
  Future<ResponseBody> Function(int number)? onUpload,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screen;
  addTearDown(tester.view.reset);
  int number = 0;
  int version = 7;
  final AppHarness harness = AppHarness(
    handler: (RequestOptions options) async {
      if (options.path == '/account/avatar') {
        number++;
        if (onUpload != null) return onUpload(number);
        return jsonResponse(
          _profile(version: 8, avatar: 'https://x.test/new.png?a=1'),
        );
      }
      if (options.path == '/account/profile') {
        return jsonResponse(_profile(version: version++));
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    },
  );
  addTearDown(harness.dispose);
  await tester.runAsync(() async {
    await harness.sessions.setSession(storedSession());
    await harness.dependencies.profile.load();
  });
  final _Picker picker = _Picker()
    ..next = AvatarPick(
      bytes: (await tester.runAsync(() => _photo(width, height)))!,
      filename: 'a.png',
      contentType: 'image/png',
    );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AccountService>.value(
          value: harness.dependencies.profile.service,
        ),
        ChangeNotifierProvider<ProfileController>.value(
          value: harness.dependencies.profile,
        ),
        Provider<AvatarPicker?>.value(value: picker),
      ],
      child: MaterialApp(
        builder: (BuildContext context, Widget? child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => Center(
              child: TextButton(
                onPressed: () => showAvatarSheet(context),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  return _Page(tester, harness, picker);
}

void main() {
  for (final (int width, int height) in <(int, int)>[
    (1600, 900),
    (900, 1600),
  ]) {
    testWidgets('a $width x $height photo is not squeezed', (tester) async {
      final _Page page = await _open(tester, width: width, height: height);
      await page.choose();
      expect(find.byType(AvatarPreviewView), findsOneWidget);
      final Size size = tester.getSize(find.byType(RawImage).last);
      expect(size.width / size.height, closeTo(width / height, .01));
    });
  }

  testWidgets('one upload with file and version, page closes, server text', (
    tester,
  ) async {
    final _Page page = await _open(tester);
    await page.choose();
    await tester.tap(find.text('Dùng ảnh này'));
    await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
    await page.settle(25);
    expect(page.uploads, hasLength(1));
    final FormData form = page.uploads.single.data as FormData;
    expect(form.fields.map((e) => '${e.key}=${e.value}'), <String>[
      'version=7',
    ]);
    expect(form.files.single.key, 'file');
    expect(find.byType(AvatarPreviewView), findsNothing);
    expect(find.text('Đã cập nhật ảnh đại diện.'), findsOneWidget);
    expect(page.profile.profile!.avatarUrl, contains('new.png'));
  });

  testWidgets('what is visible after dragging is what is sent', (tester) async {
    final _Page page = await _open(tester);
    await page.choose();
    await tester.drag(
      find.bySemanticsLabel('Ảnh đại diện có thể kéo và thu phóng'),
      const Offset(600, 0),
    );
    await page.settle(4);
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(25);
    final List<int> png = await page.sentPng(0);
    // Dragged fully right: source x 0..900, red and blue up to x = 800.
    final List<int> top = (await tester.runAsync(() => _pixel(png, 400, 100)))!;
    final List<int> low = (await tester.runAsync(() => _pixel(png, 400, 400)))!;
    expect(top, <int>[255, 0, 0]);
    expect(low, <int>[0, 0, 255]);
  });

  for (final int status in <int>[400, 413, 503]) {
    testWidgets('status $status keeps the page and can be retried', (
      tester,
    ) async {
      final _Page page = await _open(
        tester,
        onUpload: (int number) async => number == 1
            ? jsonResponse(<String, String>{
                'message': 'Lý do $status.',
              }, statusCode: status)
            : jsonResponse(_profile(version: 9)),
      );
      await page.choose();
      await tester.tap(find.text('Dùng ảnh này'));
      await page.settle(25);
      expect(find.byType(AvatarPreviewView), findsOneWidget);
      expect(find.textContaining('Lý do $status.'), findsOneWidget);
      await tester.tap(find.text('Thử lại'));
      await page.settle(25);
      expect(page.uploads, hasLength(2));
      expect(find.byType(AvatarPreviewView), findsNothing);
    });
  }

  testWidgets('a conflict sends the new version next time', (tester) async {
    final _Page page = await _open(
      tester,
      onUpload: (int number) async => number == 1
          ? jsonResponse(<String, String>{
              'message': 'Hồ sơ đã thay đổi.',
            }, statusCode: 409)
          : jsonResponse(_profile(version: 10)),
    );
    await page.choose();
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(25);
    expect(find.textContaining('Hồ sơ đã thay đổi.'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await page.settle(25);
    expect(
      page.uploads.map((v) => (v.data as FormData).fields.single.value),
      <String>['7', '8'],
    );
  });

  testWidgets('a profile refresh during the upload does not lose the photo', (
    tester,
  ) async {
    final Completer<ResponseBody> answer = Completer<ResponseBody>();
    final _Page page = await _open(tester, onUpload: (_) => answer.future);
    await page.choose();
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(20);
    expect(page.uploads, hasLength(1));
    unawaited(page.profile.load(force: true));
    await page.settle(6);
    expect(page.profile.profile!.version, 8);
    answer.complete(
      jsonResponse(_profile(version: 9, avatar: 'https://x.test/n.png?a=1')),
    );
    await page.settle(20);
    expect(find.byType(AvatarPreviewView), findsNothing);
    expect(page.profile.profile!.version, 9);
  });

  testWidgets('signing out during the upload drops the late answer', (
    tester,
  ) async {
    final Completer<ResponseBody> answer = Completer<ResponseBody>();
    final _Page page = await _open(tester, onUpload: (_) => answer.future);
    await page.choose();
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(20);
    unawaited(page.harness.sessions.signOut());
    page.profile.clear();
    await page.settle(4);
    answer.complete(jsonResponse(_profile(version: 99)));
    await page.settle(20);
    expect(page.profile.profile, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back is blocked while uploading', (tester) async {
    final Completer<ResponseBody> answer = Completer<ResponseBody>();
    final _Page page = await _open(tester, onUpload: (_) => answer.future);
    await page.choose();
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(20);
    await tester.binding.handlePopRoute();
    await page.settle(8);
    expect(find.byType(AvatarPreviewView), findsOneWidget);
    answer.complete(jsonResponse(_profile(version: 9)));
    await page.settle(20);
    expect(find.byType(AvatarPreviewView), findsNothing);
  });

  testWidgets('choose another returns to the sheet', (tester) async {
    final _Page page = await _open(tester);
    await page.choose();
    await tester.tap(find.text('Chọn ảnh khác'));
    await page.settle();
    expect(find.byType(AvatarPreviewView), findsNothing);
    await tester.tap(find.text('Chọn từ thư viện'));
    await page.settle();
    expect(find.byType(AvatarPreviewView), findsOneWidget);
    expect(page.picker.calls, 2);
  });

  testWidgets('a broken file offers another photo, not a retry', (
    tester,
  ) async {
    final _Page page = await _open(tester);
    page.picker.next = AvatarPick(
      bytes: Uint8List.fromList(<int>[1, 2, 3]),
      filename: 'a.png',
      contentType: 'image/png',
    );
    await page.choose();
    expect(
      find.text('Ảnh này không đọc được. Vui lòng chọn ảnh khác.'),
      findsOneWidget,
    );
    expect(find.text('Thử lại'), findsNothing);
    expect(find.text('Chọn ảnh khác'), findsOneWidget);
    expect(page.uploads, isEmpty);
  });

  testWidgets('no permission is explained', (tester) async {
    final _Page page = await _open(tester);
    page.picker.failure = PlatformException(code: 'photo_access_denied');
    await page.choose();
    expect(find.textContaining('thư viện ảnh. Hãy bật'), findsOneWidget);
  });

  testWidgets('double tap zooms, a second one returns', (tester) async {
    final _Page page = await _open(tester);
    await page.choose();
    final Finder photo = find.byType(RawImage).last;
    double width() => tester.getRect(photo).width;
    final double before = width();
    Future<void> doubleTap() async {
      final Finder area = find.bySemanticsLabel(
        'Ảnh đại diện có thể kéo và thu phóng',
      );
      await tester.tap(area);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(area);
      await page.settle(10);
    }

    await doubleTap();
    expect(width(), closeTo(before * 2, 1));
    await doubleTap();
    expect(width(), closeTo(before, 1));
  });

  testWidgets('small screen with large text, error included', (tester) async {
    final _Page page = await _open(
      tester,
      screen: const Size(320, 568),
      scale: 1.3,
      onUpload: (_) async => jsonResponse(<String, String>{
        'message': 'Ảnh quá lớn, vui lòng chọn ảnh khác nhỏ hơn hai megabyte.',
      }, statusCode: 413),
    );
    await page.choose();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Dùng ảnh này'));
    await page.settle(25);
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('Chọn ảnh khác')).dy, lessThan(568));
  });

  testWidgets('a photo that always fails is asked for once, not for ever', (
    tester,
  ) async {
    int loads = 0;
    final AppHarness harness = AppHarness(
      handler: (RequestOptions options) async {
        loads++;
        return jsonResponse(
          _profile(avatar: 'https://x.test/lost.png?token=$loads'),
        );
      },
    );
    addTearDown(harness.dispose);
    final ProfileController profile = harness.dependencies.profile;
    await tester.runAsync(() async {
      await harness.sessions.setSession(storedSession());
      await profile.load();
    });
    expect(loads, 1);
    await tester.pumpWidget(
      ChangeNotifierProvider<ProfileController>.value(
        value: profile,
        child: MaterialApp(
          home: Consumer<ProfileController>(
            builder: (_, ProfileController value, _) => Row(
              children: <Widget>[
                for (final double size in <double>[72, 96])
                  AvatarPhoto(
                    url: value.profile?.avatarUrl,
                    initials: 'MA',
                    size: size,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    // The test binding answers every picture request with status 400.
    for (int step = 0; step < 30; step++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(loads, 2);
    expect(find.text('MA'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
