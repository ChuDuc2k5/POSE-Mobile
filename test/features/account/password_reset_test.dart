import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/account/controllers/password_reset_controller.dart';
import 'package:pose_mobile/features/account/views/widgets/password_reset_card.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';

class MockAuthApiService extends Mock implements AuthApiService {}

class MockInboxLauncher extends Mock implements EmailInboxLauncher {}

void main() {
  late MockAuthApiService auth;
  late MockInboxLauncher inbox;
  late DateTime now;

  PasswordResetController createController(String email) {
    return PasswordResetController(
      auth,
      inbox,
      email,
      clock: () => now,
      timerFactory: (Duration duration, void Function(Timer timer) callback) =>
          Timer(const Duration(days: 1), () {}),
    );
  }

  setUp(() {
    auth = MockAuthApiService();
    inbox = MockInboxLauncher();
    now = DateTime.utc(2026, 12, 24, 10);
  });

  test('keeps the session email available for the view text', () {
    final PasswordResetController controller = createController(
      ' user@example.com ',
    );
    expect(controller.email, 'user@example.com');
    controller.dispose();
  });

  test('does not request a reset when the session email is empty', () async {
    final PasswordResetController controller = createController('');
    await controller.send();

    verifyNever(() => auth.forgot(any()));
    expect(controller.error, contains('Không tìm thấy email'));
    controller.dispose();
  });

  test('sends the exact session email', () async {
    final PasswordResetController controller = createController(
      'user@example.com',
    );
    when(() => auth.forgot('user@example.com'))
        .thenAnswer((_) async => 'Đã gửi.');
    await controller.send();

    verify(() => auth.forgot('user@example.com')).called(1);
    expect(controller.message, 'Đã gửi.');
    controller.dispose();
  });

  test('success starts a visible sixty-second resend countdown', () async {
    final PasswordResetController controller = createController(
      'user@example.com',
    );
    when(() => auth.forgot(any())).thenAnswer((_) async => 'Kiểm tra hộp thư.');
    await controller.send();

    expect(controller.canResend, isFalse);
    expect(controller.retryRemaining.inSeconds, 60);
    now = now.add(const Duration(seconds: 7));
    controller.refreshCountdown();
    expect(controller.retryRemaining.inSeconds, 53);
    controller.dispose();
  });

  test('resend is disabled until the countdown ends', () async {
    final PasswordResetController controller = createController(
      'user@example.com',
    );
    when(() => auth.forgot(any())).thenAnswer((_) async => 'Đã gửi.');
    await controller.send();
    await controller.send();
    verify(() => auth.forgot(any())).called(1);
    now = now.add(const Duration(seconds: 60));
    await controller.send();
    verify(() => auth.forgot(any())).called(1);
    controller.dispose();
  });

  test(
    'reports an unavailable mailbox without exposing the exception',
    () async {
      final PasswordResetController controller = createController(
        'user@example.com',
      );
      when(() => inbox.open()).thenThrow(StateError('platform detail'));
      final bool opened = await controller.openInbox();

      expect(opened, isFalse);
      expect(
        controller.error,
        'Không tìm thấy ứng dụng email trên thiết bị này.',
      );
      expect(controller.error, isNot(contains('platform detail')));
      controller.dispose();
    },
  );

  test('shows the API message for a failed request', () async {
    final PasswordResetController controller = createController(
      'user@example.com',
    );
    when(() => auth.forgot(any())).thenThrow(
      const ApiException(
        kind: ApiFailureKind.validation,
        message: 'Email không hợp lệ.',
      ),
    );
    await controller.send();

    expect(controller.error, 'Email không hợp lệ.');
    controller.dispose();
  });

  test(
    'falls back to friendly Vietnamese for an unknown request failure',
    () async {
      final PasswordResetController controller = createController(
        'user@example.com',
      );
      when(() => auth.forgot(any())).thenThrow(StateError('private detail'));
      await controller.send();

      expect(controller.error, contains('Không thể gửi liên kết'));
      expect(controller.error, isNot(contains('private detail')));
      controller.dispose();
    },
  );

  testWidgets('password card fits 320 px at 1.3 text scale with keyboard', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            textScaler: TextScaler.linear(1.3),
            viewInsets: EdgeInsets.only(bottom: 280),
          ),
          child: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(24),
              child: PasswordResetCard(email: 'long.user@example.com'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('long.user@example.com'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });
}
