import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/features/account/views/change_password_view.dart';
import 'package:pose_mobile/features/auth/controllers/session_controller.dart';
import 'package:pose_mobile/features/auth/services/auth_api_service.dart';
import 'package:pose_mobile/features/auth/services/email_inbox_launcher.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/core/widgets/secondary_button.dart';
import 'package:provider/provider.dart';

class ViewAuthApi extends Mock implements AuthApiService {}

class ViewSession extends Mock implements SessionController {}

class ViewInbox implements EmailInboxLauncher {
  int calls = 0;
  Object? failure;

  @override
  Future<void> open() async {
    calls++;
    if (failure != null) throw failure!;
  }
}

void main() {
  late ViewAuthApi auth;
  late ViewSession session;
  late ViewInbox inbox;
  late DateTime now;
  late void Function() tick;

  setUp(() {
    auth = ViewAuthApi();
    session = ViewSession();
    inbox = ViewInbox();
    now = DateTime.utc(2026, 12, 24, 10);
    when(() => session.api).thenReturn(auth);
    when(() => session.email).thenReturn('user@example.com');
  });

  Future<void> pumpPassword(
    WidgetTester tester, {
    String? email = 'user@example.com',
    bool reduced = false,
    bool keyboard = false,
  }) async {
    when(() => session.email).thenReturn(email);
    await tester.pumpWidget(
      ChangeNotifierProvider<SessionController>.value(
        value: session,
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                builder: (_, _) => ChangePasswordView(
                  inboxLauncher: inbox,
                  clock: () => now,
                  timerFactory: (_, callback) {
                    final Timer timer = Timer(const Duration(days: 1), () {});
                    tick = () => callback(timer);
                    return timer;
                  },
                ),
              ),
            ],
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              disableAnimations: reduced,
              textScaler: const TextScaler.linear(1.3),
              viewInsets: keyboard
                  ? const EdgeInsets.only(bottom: 280)
                  : EdgeInsets.zero,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> sendReset(WidgetTester tester, {String message = 'sent'}) async {
    when(() => auth.forgot('user@example.com'))
        .thenAnswer((_) async => message);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('page shows the session address in its explanation and card', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    expect(find.textContaining('user@example.com'), findsWidgets);
  });

  testWidgets('send button calls the reset endpoint once and shows success', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    await sendReset(tester, message: 'server sentence');
    verify(() => auth.forgot('user@example.com')).called(1);
    expect(find.text('server sentence'), findsOneWidget);
    expect(find.byType(SecondaryButton), findsOneWidget);
  });

  testWidgets('mailbox failure becomes a snackbar without platform detail', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    await sendReset(tester);
    inbox.failure = StateError('platform detail');
    await tester.tap(find.byType(SecondaryButton));
    await tester.pump();
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.textContaining('platform detail'), findsNothing);
  });

  testWidgets('resend is locked at one minute and becomes active at expiry', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    await sendReset(tester);
    expect(find.textContaining('01:00'), findsOneWidget);
    now = now.add(const Duration(seconds: 60));
    tick();
    await tester.pump();
    expect(find.text('Gửi lại'), findsOneWidget);
  });

  testWidgets('active resend sends the address again', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    await sendReset(tester);
    now = now.add(const Duration(seconds: 60));
    tick();
    await tester.pump();
    when(() => auth.forgot('user@example.com'))
        .thenAnswer((_) async => 'sent again');
    await tester.tap(find.byType(LinkButton));
    await tester.pump();
    await tester.pump();
    verify(() => auth.forgot('user@example.com')).called(2);
  });

  testWidgets('server error is shown without exposing exception details', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    when(() => auth.forgot('user@example.com')).thenThrow(
      const ApiException(
        kind: ApiFailureKind.validation,
        message: 'Email invalid',
      ),
    );
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    expect(find.text('Email invalid'), findsOneWidget);
    expect(find.textContaining('platform detail'), findsNothing);
  });

  testWidgets('empty session address shows an error and sends no request', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester, email: '');
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    verifyNever(() => auth.forgot(any()));
    expect(find.textContaining('Không'), findsWidgets);
  });

  testWidgets('mailbox launcher is called on the success view', (
    WidgetTester tester,
  ) async {
    await pumpPassword(tester);
    await sendReset(tester);
    await tester.tap(find.byType(SecondaryButton));
    await tester.pump();
    expect(inbox.calls, 1);
  });

  testWidgets('password page fits 320 px with keyboard and reduced motion', (
    WidgetTester tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await pumpPassword(tester, reduced: true, keyboard: true);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });
}
