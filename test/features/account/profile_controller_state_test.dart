import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';

class _Service extends Mock implements AccountService {}

class _Session extends Mock implements SessionController {}

Profile _profile({
  String name = 'Minh Anh',
  String phone = '+84 909 123 456',
  int version = 1,
}) => Profile(
  name: name,
  phone: phone,
  phoneVerified: true,
  notificationsEnabled: true,
  version: version,
);

ApiException _error() =>
    const ApiException(kind: ApiFailureKind.unknown, message: 'Lỗi máy chủ.');

void main() {
  late _Service service;
  late ProfileController controller;
  bool disposedInTest = false;

  setUp(() {
    service = _Service();
    controller = ProfileController(service, _Session());
  });

  tearDown(() {
    if (!disposedInTest) controller.dispose();
  });

  test('replace keeps a new phone for a later save', () async {
    controller.replace(_profile(phone: '+84 111 111 111'));
    controller.replace(_profile(phone: '+84 222 222 222', version: 3));
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: '+84 222 222 222',
        notificationsEnabled: true,
        version: 3,
      ),
    ).thenAnswer((_) async => ProfileResult(profile: _profile(version: 4)));
    await controller.save(name: 'Tên mới');
    verify(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: '+84 222 222 222',
        notificationsEnabled: true,
        version: 3,
      ),
    ).called(1);
  });

  test('clear removes data and messages', () async {
    controller.replace(_profile());
    controller.clear();
    expect(controller.profile, isNull);
    expect(controller.error, isNull);
    expect(controller.message, isNull);
  });

  test('dispose ignores a late answer safely', () async {
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    int notifications = 0;
    controller.addListener(() => notifications++);
    final Future<void> load = controller.load();
    disposedInTest = true;
    controller.dispose();
    pending.complete(ProfileResult(profile: _profile()));
    await load;
    expect(notifications, 1);
  });

  test('loading is false after a failed request', () async {
    when(() => service.profile()).thenThrow(_error());
    await controller.load();
    expect(controller.loading, isFalse);
  });

  test('saving is false after a failed request', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenThrow(_error());
    await controller.save(name: 'Tên mới');
    expect(controller.saving, isFalse);
  });

  test(
    'clearing a loaded profile makes a forced load possible again',
    () async {
      when(() => service.profile())
          .thenAnswer((_) async => ProfileResult(profile: _profile()));
      await controller.load();
      controller.clear();
      await controller.load(force: true);
      verify(() => service.profile()).called(2);
    },
  );

  test(
    'a save answer updates the notification value from the server',
    () async {
      controller.replace(_profile());
      when(
        () => service.updateProfile(
          name: 'Tên mới',
          phone: any(named: 'phone'),
          notificationsEnabled: false,
          version: 1,
        ),
      ).thenAnswer(
        (_) async => ProfileResult(
          profile: Profile(
            name: 'Tên mới',
            phone: _profile().phone,
            phoneVerified: true,
            notificationsEnabled: false,
            version: 2,
          ),
        ),
      );
      await controller.save(name: 'Tên mới', notificationsEnabled: false);
      expect(controller.profile?.notificationsEnabled, isFalse);
    },
  );

  test('a successful save clears the saving state and error', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'Tên mới',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenAnswer((_) async => ProfileResult(profile: _profile(version: 2)));
    expect(await controller.save(name: 'Tên mới'), isNull);
    expect(controller.saving, isFalse);
    expect(controller.error, isNull);
  });

  test('load reports a pending request before the answer arrives', () async {
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    final Future<void> load = controller.load();
    expect(controller.loading, isTrue);
    pending.complete(ProfileResult(profile: _profile()));
    await load;
    expect(controller.loading, isFalse);
  });

  test('saving without a profile does not call the service', () async {
    final String? result = await controller.save(name: 'TÃªn má»›i');
    expect(result, isNotNull);
    verifyNever(
      () => service.updateProfile(
        name: any(named: 'name'),
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: any(named: 'version'),
      ),
    );
  });

  test('replacing a profile clears a previous error and message', () async {
    when(() => service.profile()).thenThrow(_error());
    await controller.load();
    controller.replace(_profile());
    expect(controller.error, isNull);
    expect(controller.message, isNull);
  });

  test('forced load clears the old error while it is pending', () async {
    when(() => service.profile()).thenThrow(_error());
    await controller.load();
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    final Future<void> load = controller.load(force: true);
    expect(controller.error, isNull);
    pending.complete(ProfileResult(profile: _profile()));
    await load;
  });

  test('a second save while saving does not issue another request', () async {
    controller.replace(_profile());
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(
      () => service.updateProfile(
        name: 'TÃªn má»›i',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenAnswer((_) => pending.future);
    final Future<String?> first = controller.save(name: 'TÃªn má»›i');
    final String? second = await controller.save(name: 'TÃªn má»›i');
    expect(second, isNotNull);
    verify(
      () => service.updateProfile(
        name: 'TÃªn má»›i',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).called(1);
    pending.complete(ProfileResult(profile: _profile(version: 2)));
    await first;
  });

  test('clear ignores a load answer from before the clear', () async {
    final Completer<ProfileResult> pending = Completer<ProfileResult>();
    when(() => service.profile()).thenAnswer((_) => pending.future);
    final Future<void> load = controller.load();
    controller.clear();
    pending.complete(ProfileResult(profile: _profile()));
    await load;
    expect(controller.profile, isNull);
  });

  test(
    'a conflict reloads the current profile and keeps the conflict error',
    () async {
      controller.replace(_profile());
      when(
        () => service.updateProfile(
          name: 'TÃªn má»›i',
          phone: any(named: 'phone'),
          notificationsEnabled: any(named: 'notificationsEnabled'),
          version: 1,
        ),
      ).thenThrow(
        const ApiException(
          kind: ApiFailureKind.unknown,
          message: 'Xung Ä‘á»™t.',
          status: 409,
        ),
      );
      when(
        () => service.profile(),
      ).thenAnswer((_) async => ProfileResult(profile: _profile(version: 2)));
      final String? result = await controller.save(name: 'TÃªn má»›i');
      expect(result, isNotNull);
      expect(controller.profile?.version, 2);
      expect(controller.error, isNotNull);
    },
  );

  test('an unknown save failure exposes a retryable error', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'TÃªn má»›i',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenThrow(StateError('offline'));
    final String? result = await controller.save(name: 'TÃªn má»›i');
    expect(result, isNotNull);
    expect(controller.error, isNotNull);
    expect(controller.saving, isFalse);
  });

  test('a successful save stores the server message', () async {
    controller.replace(_profile());
    when(
      () => service.updateProfile(
        name: 'TÃªn má»›i',
        phone: any(named: 'phone'),
        notificationsEnabled: any(named: 'notificationsEnabled'),
        version: 1,
      ),
    ).thenAnswer(
      (_) async => ProfileResult(
        profile: _profile(name: 'TÃªn má»›i', version: 2),
        message: 'ÄÃ£ lÆ°u.',
      ),
    );
    expect(await controller.save(name: 'TÃªn má»›i'), isNull);
    expect(controller.message, 'ÄÃ£ lÆ°u.');
  });
}
