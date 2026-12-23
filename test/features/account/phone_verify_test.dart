import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/account/controllers/phone_verify_controller.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/account/views/widgets/otp_code_input.dart';
import 'package:pose_mobile/features/account/views/widgets/phone_number_field.dart';

class MockAccountService extends Mock implements AccountService {}

class MockProfileController extends Mock implements ProfileController {}

Profile _profile({String phone = '+84912345678', bool verified = false}) =>
    Profile(
      name: 'Minh Anh',
      phone: phone,
      phoneVerified: verified,
      notificationsEnabled: true,
      version: 3,
    );

void main() {
  late MockAccountService service;
  late MockProfileController profile;
  late DateTime now;

  PhoneVerifyController createController({Profile? initial}) {
    final Profile? value = initial;
    when(() => profile.profile).thenReturn(value);
    when(() => profile.load()).thenAnswer((_) async {});
    return PhoneVerifyController(
      service,
      profile,
      clock: () => now,
      timerFactory: (Duration duration, void Function(Timer timer) callback) =>
          Timer(const Duration(days: 1), () {}),
    );
  }

  setUp(() {
    service = MockAccountService();
    profile = MockProfileController();
    now = DateTime.utc(2026, 12, 24, 10);
  });

  setUpAll(() {
    registerFallbackValue(_profile());
  });
  tearDown(() {
    reset(service);
    reset(profile);
  });
  test('normalizes a Vietnamese mobile with a leading zero', () {
    expect(PhoneVerifyController.normalize('0912 345 678'), '+84912345678');
  });
  test('accepts national, 84, plus 84, dots, and dashes', () {
    expect(PhoneVerifyController.normalize('912345678'), '+84912345678');
    expect(PhoneVerifyController.normalize('84-912.345.678'), '+84912345678');
    expect(PhoneVerifyController.normalize('+84 912 345 678'), '+84912345678');
  });
  test('rejects non-mobile prefixes and malformed lengths', () {
    expect(PhoneVerifyController.normalize('0123456789'), isNull);
    expect(PhoneVerifyController.normalize('+84212345678'), isNull);
    expect(PhoneVerifyController.normalize('91234567'), isNull);
  });
  test('formats the national number for the fixed +84 field', () {
    expect(PhoneVerifyController.formatNational('+84912345678'), '912 345 678');
    expect(
      PhoneVerifyController.formatInternational('0912345678'),
      '+84 912 345 678',
    );
  });
  test('saves a changed number before sending the SMS', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(phone: '+84987654321'),
    );
    when(() => profile.save(phone: '+84912345678'))
        .thenAnswer((_) async => null);
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');

    controller.setPhone('912345678');
    await controller.send();

    verifyInOrder(<void Function()>[
      () => profile.save(phone: '+84912345678'),
      () => service.sendPhoneCode(),
    ]);
    expect(controller.step, 2);
    expect(controller.saved, isTrue);
    controller.dispose();
  });
  test('does not save again when retrying SMS for the saved number', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(phone: '+84987654321'),
    );
    when(() => profile.save(phone: '+84912345678'))
        .thenAnswer((_) async => null);
    when(() => service.sendPhoneCode()).thenThrow(
      const ApiException(
        kind: ApiFailureKind.unavailable,
        message: 'SMS đang bận.',
      ),
    );
    controller.setPhone('912345678');
    await controller.send();

    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    await controller.send();

    verify(() => profile.save(phone: '+84912345678')).called(1);
    verify(() => service.sendPhoneCode()).called(2);
    expect(controller.step, 2);
    controller.dispose();
  });
  test('keeps step one and explains a saved-number SMS failure', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(phone: '+84987654321'),
    );
    when(() => profile.save(phone: '+84912345678'))
        .thenAnswer((_) async => null);
    when(() => service.sendPhoneCode()).thenThrow(
      const ApiException(
        kind: ApiFailureKind.unavailable,
        message: 'Không thể gửi SMS.',
      ),
    );
    controller.setPhone('912345678');
    await controller.send();

    expect(controller.step, 1);
    expect(controller.error, contains('Không thể gửi SMS.'));
    expect(controller.error, contains('Số đã được lưu nhưng chưa xác minh.'));
    controller.dispose();
  });
  test('loads a missing profile before using the phone field', () async {
    final MockProfileController missing = MockProfileController();
    final Profile loaded = _profile(phone: '+84987654321');
    int reads = 0;
    when(() => missing.profile).thenAnswer((_) => reads++ == 0 ? null : loaded);
    when(() => missing.load()).thenAnswer((_) async {});
    final PhoneVerifyController controller = PhoneVerifyController(
      service,
      missing,
      clock: () => now,
      timerFactory: (Duration duration, void Function(Timer timer) callback) =>
          Timer(const Duration(days: 1), () {}),
    );
    await controller.ensureProfile();

    verify(() => missing.load()).called(1);
    expect(controller.phone, '987 654 321');
    controller.dispose();
  });
  test('pasting six digits verifies exactly once', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(),
    );
    when(() => service.verifyPhone('123456')).thenAnswer(
      (_) async => PhoneVerified(
        message: 'Đã xác minh.',
        profile: _profile(verified: true),
      ),
    );
    when(() => profile.replace(any())).thenReturn(null);

    controller.setCodeFromInput('12a3456');
    await pumpEventQueue();

    verify(() => service.verifyPhone('123456')).called(1);
    expect(controller.code, '123456');
    expect(controller.success, 'Đã xác minh.');
    controller.dispose();
  });
  test(
    'wrong OTP clears the code and returns focus-ready error state',
    () async {
      final PhoneVerifyController controller = createController(
        initial: _profile(),
      );
      when(() => service.verifyPhone('111111')).thenThrow(
        const ApiException(
          kind: ApiFailureKind.validation,
          message: 'Mã không đúng.',
        ),
      );
      controller.setCodeFromInput('111111');
      await pumpEventQueue();

      expect(controller.code, isEmpty);
      expect(controller.error, contains('Mã không đúng.'));
      expect(controller.shakeNonce, 1);
      controller.dispose();
    },
  );

  test('429 on resend locks the resend link for sixty seconds', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(),
    );
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    controller.setPhone('912345678');
    await controller.send();
    now = now.add(const Duration(seconds: 45));
    when(() => service.sendPhoneCode()).thenThrow(
      const ApiException(
        kind: ApiFailureKind.rateLimited,
        status: 429,
        message: 'Thử lại sau.',
      ),
    );
    await controller.resend();

    expect(controller.canResend, isFalse);
    expect(controller.resendRemaining.inSeconds, 60);
    controller.dispose();
  });
  test('resend countdown derives from the injected clock', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(),
    );
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    controller.setPhone('912345678');
    await controller.send();
    expect(controller.resendRemaining.inSeconds, 45);
    now = now.add(const Duration(seconds: 10));
    controller.refreshCountdown();
    expect(controller.resendRemaining.inSeconds, 35);
    controller.dispose();
  });

  test('already verified and unchanged exposes the change-number state', () {
    final PhoneVerifyController controller = createController(
      initial: _profile(verified: true),
    );
    expect(controller.isAlreadyVerified, isTrue);
    controller.beginEditing();
    expect(controller.isAlreadyVerified, isFalse);
    controller.dispose();
  });

  test('back from step two returns to step one', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(),
    );
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    controller.setPhone('912345678');
    await controller.send();
    controller.back();

    expect(controller.step, 1);
    controller.dispose();
  });

  test('disposing while a verification is pending is safe', () async {
    final PhoneVerifyController controller = createController(
      initial: _profile(),
    );
    when(() => service.verifyPhone('123456')).thenAnswer(
      (_) async => PhoneVerified(
        message: 'Đã xác minh.',
        profile: _profile(verified: true),
      ),
    );
    controller.setCodeFromInput('123456');
    controller.dispose();
    await pumpEventQueue();
    verify(() => service.verifyPhone('123456')).called(1);
  });

  testWidgets(
    'phone and OTP widgets fit 320 px at 1.3 text scale with keyboard',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.3),
              viewInsets: EdgeInsets.only(bottom: 280),
            ),
            child: const Scaffold(
              body: Column(
                children: <Widget>[
                  PhoneNumberField(value: '912345678', onChanged: _noop),
                  OtpCodeInput(value: '123', onChanged: _noop),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );
}

void _noop(String value) {}
