import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';

class _AccountService extends Mock implements AccountService {}

class _SessionController extends Mock implements SessionController {}

Profile _profile({
  String name = 'Minh Anh',
  String phone = '+84 909 123 456',
  bool notifications = true,
  int version = 1,
}) {
  return Profile(
    name: name,
    phone: phone,
    phoneVerified: true,
    notificationsEnabled: notifications,
    version: version,
  );
}

ProfileResult _result(Profile value, {String message = ''}) =>
    ProfileResult(profile: value, message: message);

ApiException _failure(String message, {int? status}) => ApiException(
  kind: ApiFailureKind.unknown,
  message: message,
  status: status,
);

void main() {
  late _AccountService service;
  late ProfileController controller;

  setUp(() {
    service = _AccountService();
    controller = ProfileController(service, _SessionController());
  });

  tearDown(() => controller.dispose());

  test('loads profile data and server message', () async {
    when(() => service.profile())
        .thenAnswer((_) async => _result(_profile(), message: 'Đã tải.'));
    await controller.load();
    expect(controller.profile?.name, 'Minh Anh');
    expect(controller.message, 'Đã tải.');
    expect(controller.loading, isFalse);
  });

  test('does not request cached data without force', () async {
    when(() => service.profile()).thenAnswer((_) async => _result(_profile()));
    await controller.load();
    await controller.load();
    verify(() => service.profile()).called(1);
  });

  test('ignores force while a load is in progress', () async {
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    final Future<void> first = controller.load();
    await controller.load(force: true);
    verify(() => service.profile()).called(1);
    pending.complete(_result(_profile()));
    await first;
  });

  test('keeps the old profile when a refresh fails', () async {
    when(() => service.profile()).thenAnswer((_) async => _result(_profile()));
    await controller.load();
    when(() => service.profile()).thenThrow(_failure('Máy chủ bận.'));
    await controller.load(force: true);
    expect(controller.profile?.name, 'Minh Anh');
    expect(controller.error, 'Máy chủ bận.');
  });

  test('shows a fallback message for an unknown load failure', () async {
    when(() => service.profile()).thenThrow(StateError('offline'));
    await controller.load();
    expect(controller.error, contains('Không thể tải'));
  });

  test('saves all four profile fields and stores the answer', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: '+84 909 123 456',
        notificationsEnabled: true,
        version: 1,
      ),
    ).thenAnswer((_) async => _result(_profile(name: 'Tên mới', version: 2)));
    expect(await controller.save(name: 'Tên mới'), isNull);
    expect(controller.profile?.name, 'Tên mới');
    expect(controller.profile?.version, 2);
  });

  test('fills phone and notification defaults from current data', () async {
    controller.replace(
      _profile(phone: '+84 111 222 333', notifications: false),
    );
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: '+84 111 222 333',
        notificationsEnabled: false,
        version: 1,
      ),
    ).thenAnswer((_) async => _result(_profile(name: 'Tên mới')));
    await controller.save(name: 'Tên mới');
    verify(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: '+84 111 222 333',
        notificationsEnabled: false,
        version: 1,
      ),
    ).called(1);
  });

  test('returns a message when there is no profile to save', () async {
    expect(await controller.save(name: 'Tên mới'), isNotNull);
  });

  test('rejects a second save while the first is pending', () async {
    controller.replace(_profile());
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: any(named: 'version'),
      ),
    ).thenAnswer((_) => pending.future);
    final Future<String?> first = controller.save(name: 'Tên mới');
    expect(await controller.save(name: 'Khác'), contains('Đang lưu'));
    pending.complete(_result(_profile(name: 'Tên mới')));
    expect(await first, isNull);
  });

  test('a load during save does not cancel the save answer', () async {
    controller.replace(_profile());
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: any(named: 'version'),
      ),
    ).thenAnswer((_) => pending.future);
    final Future<String?> save = controller.save(name: 'Tên mới');
    await controller.load(force: true);
    verifyNever(() => service.profile());
    pending.complete(_result(_profile(name: 'Tên mới', version: 2)));
    expect(await save, isNull);
    expect(controller.profile?.name, 'Tên mới');
  });

  test('clear during save returns a message and drops the answer', () async {
    controller.replace(_profile());
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: any(named: 'version'),
      ),
    ).thenAnswer((_) => pending.future);
    final Future<String?> save = controller.save(name: 'Tên mới');
    controller.clear();
    pending.complete(_result(_profile(name: 'Tên mới')));
    expect(await save, isNotNull);
    expect(controller.profile, isNull);
  });

  test('drops a late load answer after clear', () async {
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    final Future<void> load = controller.load();
    controller.clear();
    pending.complete(_result(_profile()));
    await load;
    expect(controller.profile, isNull);
  });

  test('returns the server save message and keeps the error', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: any(named: 'version'),
      ),
    ).thenThrow(_failure('Tên đã được dùng.'));
    expect(await controller.save(name: 'Tên mới'), 'Tên đã được dùng.');
    expect(controller.error, 'Tên đã được dùng.');
  });

  test('reloads the latest version after a conflict', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên đã gõ',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenThrow(_failure('Hồ sơ đã đổi.', status: 409));
    when(() => service.profile()).thenAnswer(
      (_) async => _result(_profile(name: 'Tên máy chủ', version: 4)),
    );
    expect(await controller.save(name: 'Tên đã gõ'), 'Hồ sơ đã đổi.');
    expect(controller.profile?.version, 4);
    expect(controller.error, 'Hồ sơ đã đổi.');
  });

  test('keeps the conflict message when conflict reload fails', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên đã gõ',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenThrow(_failure('Hồ sơ đã đổi.', status: 409));
    when(() => service.profile()).thenThrow(_failure('Không có mạng.'));
    expect(await controller.save(name: 'Tên đã gõ'), 'Hồ sơ đã đổi.');
    expect(controller.error, 'Hồ sơ đã đổi.');
  });

  test('the next save uses the reloaded version after conflict', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên cũ',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenThrow(_failure('Hồ sơ đã đổi.', status: 409));
    when(
      () => service.profile(),
    ).thenAnswer((_) async => _result(_profile(name: 'Tên mới', version: 8)));
    await controller.save(name: 'Tên cũ');
    when(
      () => service.updateProfile(
        name: 'Tên cũ',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 8,
      ),
    ).thenAnswer((_) async => _result(_profile(name: 'Tên cũ', version: 9)));
    expect(await controller.save(name: 'Tên cũ'), isNull);
  });

  test('replace updates the current profile and clears the error', () async {
    when(() => service.profile()).thenThrow(_failure('Lỗi.'));
    await controller.load();
    controller.replace(_profile(name: 'Mới'));
    expect(controller.profile?.name, 'Mới');
    expect(controller.error, isNull);
  });
}
