import 'dart:async';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/theme/app_colors.dart';
import 'package:pose_mobile/features/account/controllers/avatar_controller.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/account/views/avatar_preview_view.dart';
import 'package:pose_mobile/features/account/views/widgets/avatar_photo.dart';
import 'package:pose_mobile/features/account/views/widgets/avatar_sheet.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/models/role.dart';
import 'package:pose_mobile/features/auth/models/session.dart';
import 'package:pose_mobile/features/auth/models/user.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/session_storage.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../support/test_doubles.dart';

class _FakePicker implements AvatarPicker {
  _FakePicker({this.hasCamera = true});

  @override
  final bool hasCamera;
  AvatarPick? cameraValue;
  AvatarPick? galleryValue;
  AvatarPick? lostValue;
  Object? cameraError;
  Object? galleryError;
  Object? lostError;
  int cameraCalls = 0;
  int galleryCalls = 0;
  int lostCalls = 0;

  @override
  Future<AvatarPick?> camera() async {
    cameraCalls++;
    if (cameraError != null) throw cameraError!;
    return cameraValue;
  }

  @override
  Future<AvatarPick?> gallery() async {
    galleryCalls++;
    if (galleryError != null) throw galleryError!;
    return galleryValue;
  }

  @override
  Future<AvatarPick?> retrieveLostData() async {
    lostCalls++;
    if (lostError != null) throw lostError!;
    return lostValue;
  }
}

class _AvatarFixture {
  _AvatarFixture({Future<ResponseBody> Function(RequestOptions)? handler}) {
    adapter = FakeHttpAdapter((options) async {
      requests.add(options);
      return handler?.call(options) ?? jsonResponse(_profileResponse());
    });
    final Dio dio = Dio()..httpClientAdapter = adapter;
    client = ApiClient(dio, const AppConfig());
    service = AccountService(client);
    final AuthApiService auth = AuthApiService(client);
    sessions = SessionController(
      SessionStorage(store),
      api: auth,
      googleSignOut: () async {},
    );
    profile = ProfileController(service, sessions);
  }

  final MemorySecureStore store = MemorySecureStore();
  late final FakeHttpAdapter adapter;
  late final ApiClient client;
  late final AccountService service;
  late final SessionController sessions;
  late final ProfileController profile;
  final List<RequestOptions> requests = <RequestOptions>[];

  Future<void> signIn() async {
    await sessions.setSession(_session());
    profile.replace(_profile());
  }

  void dispose() {
    profile.dispose();
    sessions.dispose();
  }
}

Session _session({String id = 'user-1'}) {
  return Session(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
    expiresAt: DateTime.utc(2099),
    role: UserRole.user,
    user: AuthUser(id: id, email: 'user@example.com', name: 'Minh Anh'),
  );
}

Profile _profile({int version = 7, String? avatarUrl}) {
  return Profile(
    name: 'Minh Anh',
    phone: '',
    phoneVerified: false,
    notificationsEnabled: true,
    avatarUrl: avatarUrl,
    version: version,
  );
}

Map<String, dynamic> _profileResponse({
  int version = 8,
  String message = 'Đã cập nhật ảnh.',
  String? avatarUrl,
}) {
  return <String, dynamic>{
    'message': message,
    'profile': <String, dynamic>{
      'name': 'Minh Anh',
      'phone': '',
      'phoneVerified': false,
      'notificationsEnabled': true,
      'avatarUrl': avatarUrl,
      'version': version,
    },
  };
}

AvatarPick _pick(Uint8List bytes) {
  return AvatarPick(
    bytes: bytes,
    filename: 'avatar.png',
    contentType: 'image/png',
  );
}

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

Future<_AvatarFixture> _readyFixture({
  Future<ResponseBody> Function(RequestOptions)? handler,
}) async {
  final _AvatarFixture fixture = _AvatarFixture(handler: handler);
  await fixture.signIn();
  return fixture;
}

Future<void> _pumpSheet(
  WidgetTester tester,
  _AvatarFixture fixture,
  _FakePicker picker,
) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: <SingleChildWidget>[
        Provider<AccountService>.value(value: fixture.service),
        ChangeNotifierProvider<ProfileController>.value(value: fixture.profile),
        Provider<AvatarPicker>.value(value: picker),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showAvatarSheet(context),
              child: const Text('Open avatar'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open avatar'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('unknown picker permission code shows the generic message', () async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()
      ..galleryError = PlatformException(code: 'new_permission_code');
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);

    await controller.chooseGallery();

    expect(controller.error, cannotOpenAvatarMessage);
  });

  test('picker read errors show the generic message', () async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()..galleryError = StateError('read');
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);

    await controller.chooseGallery();

    expect(controller.error, cannotOpenAvatarMessage);
  });

  test('cancelled picker remains silent', () async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: _FakePicker(),
    );
    addTearDown(controller.dispose);

    await controller.chooseGallery();

    expect(controller.error, isNull);
    expect(controller.pick, isNull);
  });

  test('lost data resets the old crop and reports unknown errors', () async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()
      ..lostError = PlatformException(code: 'lost_data_error');
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);
    controller.setSourceRect(const ui.Rect.fromLTWH(1, 2, 3, 4));

    await controller.restoreLostData();

    expect(controller.sourceRect, isNull);
    expect(controller.error, cannotOpenAvatarMessage);
  });

  test(
    'lost data can be restored without a picker plugin call from the view',
    () async {
      final _AvatarFixture fixture = await _readyFixture();
      addTearDown(fixture.dispose);
      final _FakePicker picker = _FakePicker()..lostValue = _pick(Uint8List(0));
      final AvatarController controller = AvatarController(
        fixture.service,
        fixture.profile,
        picker: picker,
      );
      addTearDown(controller.dispose);

      await controller.restoreLostData();

      expect(picker.lostCalls, 1);
      expect(controller.pick, isNotNull);
    },
  );

  test('invalid content type reports an unreadable image', () async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()
      ..galleryValue = AvatarPick(
        bytes: Uint8List.fromList(<int>[1]),
        contentType: 'text/plain',
      );
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);
    await controller.chooseGallery();

    final bool uploaded = await controller.upload();

    expect(uploaded, isFalse);
    expect(controller.error, unreadableAvatarMessage);
  });

  test('upload loads a missing profile before sending the avatar', () async {
    final Uint8List bytes = Uint8List.fromList(<int>[1, 2, 3]);
    final _AvatarFixture fixture = _AvatarFixture(
      handler: (options) async {
        if (options.path == '/account/profile') {
          return jsonResponse(_profileResponse(version: 4));
        }
        return jsonResponse(_profileResponse());
      },
    );
    await fixture.signIn();
    fixture.profile.clear();
    addTearDown(fixture.dispose);
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: _FakePicker()..galleryValue = _pick(bytes),
    );
    addTearDown(controller.dispose);
    await controller.chooseGallery();

    await controller.upload();

    expect(
      fixture.requests.any((request) => request.path == '/account/profile'),
      isTrue,
    );
  });

  test('profile load failure is shown instead of returning silently', () async {
    final _AvatarFixture fixture = _AvatarFixture(
      handler: (options) async => jsonResponse(<String, String>{
        'message': 'Profile unavailable',
      }, statusCode: 503),
    );
    await fixture.signIn();
    fixture.profile.clear();
    addTearDown(fixture.dispose);
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: _FakePicker()..galleryValue = _pick(Uint8List.fromList(<int>[1])),
    );
    addTearDown(controller.dispose);
    await controller.chooseGallery();

    final bool uploaded = await controller.upload();

    expect(uploaded, isFalse);
    expect(controller.error, 'Profile unavailable');
  });

  testWidgets('successful upload sends one file and the current version', (
    tester,
  ) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker();
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);
    picker.galleryValue = _pick((await tester.runAsync(_fourQuarterImage))!);
    await controller.chooseGallery();

    final bool? uploaded = await tester.runAsync(controller.upload);

    expect(uploaded, isTrue);
    final RequestOptions request = fixture.requests.singleWhere(
      (value) => value.path == '/account/avatar',
    );
    final FormData form = request.data as FormData;
    expect(form.fields.any((field) => field.key == 'version'), isTrue);
    expect(form.files.single.key, 'file');
  });

  testWidgets(
    'a second upload while the first is pending sends nothing extra',
    (tester) async {
      final Completer<ResponseBody> response = Completer<ResponseBody>();
      final _AvatarFixture fixture = await _readyFixture(
        handler: (options) async {
          if (options.path == '/account/avatar') return response.future;
          return jsonResponse(_profileResponse());
        },
      );
      addTearDown(fixture.dispose);
      final _FakePicker picker = _FakePicker();
      final AvatarController controller = AvatarController(
        fixture.service,
        fixture.profile,
        picker: picker,
      );
      addTearDown(controller.dispose);
      picker.galleryValue = _pick((await tester.runAsync(_fourQuarterImage))!);
      await controller.chooseGallery();

      final Future<bool?> first = tester.runAsync(controller.upload);
      await tester.pump();
      final bool second = await controller.upload();
      response.complete(jsonResponse(_profileResponse()));
      final bool? firstResult = await first;

      expect(second, isFalse);
      expect(firstResult, isTrue);
      expect(
        fixture.requests.where((request) => request.path == '/account/avatar'),
        hasLength(1),
      );
    },
  );

  for (final int status in <int>[400, 413, 503]) {
    testWidgets('upload $status keeps the server sentence', (tester) async {
      final _AvatarFixture fixture = await _readyFixture(
        handler: (options) async {
          if (options.path == '/account/avatar') {
            return jsonResponse(<String, String>{
              'message': 'Server says $status',
            }, statusCode: status);
          }
          return jsonResponse(_profileResponse());
        },
      );
      addTearDown(fixture.dispose);
      final _FakePicker picker = _FakePicker();
      final AvatarController controller = AvatarController(
        fixture.service,
        fixture.profile,
        picker: picker,
      );
      addTearDown(controller.dispose);
      picker.galleryValue = _pick((await tester.runAsync(_fourQuarterImage))!);
      await controller.chooseGallery();

      final bool? uploaded = await tester.runAsync(controller.upload);

      expect(uploaded, isFalse);
      expect(controller.error, 'Server says $status');
    });
  }

  testWidgets('conflict reloads and the next upload uses the new version', (
    tester,
  ) async {
    int uploadCalls = 0;
    final _AvatarFixture fixture = await _readyFixture(
      handler: (options) async {
        if (options.path == '/account/avatar') {
          uploadCalls++;
          if (uploadCalls == 1) {
            return jsonResponse(<String, String>{
              'message': 'Changed elsewhere',
            }, statusCode: 409);
          }
          return jsonResponse(_profileResponse(version: 10));
        }
        return jsonResponse(_profileResponse(version: 9));
      },
    );
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker();
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: picker,
    );
    addTearDown(controller.dispose);
    picker.galleryValue = _pick((await tester.runAsync(_fourQuarterImage))!);
    await controller.chooseGallery();

    expect(await tester.runAsync(controller.upload), isFalse);
    expect(await tester.runAsync(controller.upload), isTrue);

    final List<RequestOptions> uploads = fixture.requests
        .where((request) => request.path == '/account/avatar')
        .toList();
    final FormData second = uploads[1].data as FormData;
    expect(second.fields.single.value, '9');
  });

  testWidgets('the sheet shows camera, gallery, and cancel rows', (
    tester,
  ) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    await _pumpSheet(tester, fixture, _FakePicker(hasCamera: true));

    expect(find.text('Chụp ảnh'), findsOneWidget);
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });

  testWidgets('the sheet without a camera has only gallery and cancel', (
    tester,
  ) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    await _pumpSheet(tester, fixture, _FakePicker(hasCamera: false));

    expect(find.text('Chụp ảnh'), findsNothing);
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });

  testWidgets('cancelling the sheet never calls the picker', (tester) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker();
    await _pumpSheet(tester, fixture, picker);

    await tester.tap(find.text('Huỷ'));
    await tester.pumpAndSettle();

    expect(picker.cameraCalls, 0);
    expect(picker.galleryCalls, 0);
  });

  testWidgets('hover and press change the sheet row paint', (tester) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    await _pumpSheet(tester, fixture, _FakePicker());
    final Finder button = find.ancestor(
      of: find.text('Chọn từ thư viện'),
      matching: find.byType(OutlinedButton),
    );
    final Finder row = find.ancestor(
      of: button,
      matching: find.byType(AnimatedContainer),
    );
    final BoxDecoration normal =
        tester.widget<AnimatedContainer>(row.first).decoration!
            as BoxDecoration;
    final TestGesture gesture = await tester.startGesture(
      tester.getCenter(button.first),
    );
    await tester.pump();
    final BoxDecoration pressed =
        tester.widget<AnimatedContainer>(row.first).decoration!
            as BoxDecoration;
    expect(normal.color, isNot(AppColors.stone));
    expect(pressed.color, AppColors.stone);
    await gesture.up();
  });

  testWidgets('choosing a gallery image opens the real preview page', (
    tester,
  ) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()
      ..galleryValue = _pick((await tester.runAsync(_fourQuarterImage))!);
    await _pumpSheet(tester, fixture, picker);

    await tester.tap(find.text('Chọn từ thư viện'));
    await tester.pumpAndSettle();

    expect(find.text('Dùng ảnh này'), findsOneWidget);
    expect(find.text('Chọn ảnh khác'), findsOneWidget);
  });

  testWidgets('permission denial from the sheet shows the sentence', (
    tester,
  ) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final _FakePicker picker = _FakePicker()
      ..galleryError = PlatformException(code: 'photo_access_denied');
    await _pumpSheet(tester, fixture, picker);

    await tester.tap(find.text('Chọn từ thư viện'));
    await tester.pumpAndSettle();

    expect(find.textContaining('thư viện ảnh'), findsOneWidget);
  });

  testWidgets('the preview cross drops the picked photo', (tester) async {
    final _AvatarFixture fixture = await _readyFixture();
    addTearDown(fixture.dispose);
    final AvatarController controller = AvatarController(
      fixture.service,
      fixture.profile,
      picker: _FakePicker()..galleryValue = _pick(Uint8List.fromList(<int>[1])),
    );
    addTearDown(controller.dispose);
    await controller.chooseGallery();
    await tester.pumpWidget(
      MaterialApp(home: AvatarPreviewView(controller: controller)),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Đóng xem trước'));
    await tester.pumpAndSettle();

    expect(controller.pick, isNull);
  });

  testWidgets('avatar photo without a url renders initials', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: const AvatarPhoto(url: null, initials: 'MA', size: 72)),
    );

    expect(find.text('MA'), findsOneWidget);
  });

  testWidgets(
    'double tap on the preview is accepted without leaving the page',
    (tester) async {
      final _AvatarFixture fixture = await _readyFixture();
      addTearDown(fixture.dispose);
      final Uint8List bytes = (await tester.runAsync(_fourQuarterImage))!;
      final AvatarController controller = AvatarController(
        fixture.service,
        fixture.profile,
        picker: _FakePicker()..galleryValue = _pick(bytes),
      );
      addTearDown(controller.dispose);
      await controller.chooseGallery();
      await tester.pumpWidget(
        MaterialApp(home: AvatarPreviewView(controller: controller)),
      );
      await tester.pump();

      final Finder preview = find.bySemanticsLabel(
        'Ảnh đại diện có thể kéo và thu phóng',
      );
      await tester.tap(preview);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(preview);
      await tester.pump(const Duration(milliseconds: 220));

      expect(find.byType(AvatarPreviewView), findsOneWidget);
    },
  );
}
