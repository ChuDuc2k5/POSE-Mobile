import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/features/account/controllers/profile_controller.dart';
import 'package:pose_mobile/features/account/models/profile.dart';
import 'package:pose_mobile/features/account/services/account_service.dart';
import 'package:pose_mobile/features/account/views/phone_verify_view.dart';
import 'package:pose_mobile/features/account/views/widgets/otp_code_input.dart';
import 'package:pose_mobile/features/account/views/widgets/phone_number_field.dart';
import 'package:pose_mobile/features/account/views/widgets/phone_status_pill.dart';
import 'package:pose_mobile/core/widgets/link_button.dart';
import 'package:pose_mobile/core/widgets/motion_icon_button.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:provider/provider.dart';

class ViewAccountService extends Mock implements AccountService {}

class ViewProfileController extends Mock implements ProfileController {}

Profile _profile({String phone = '+84912345678', bool verified = false}) =>
    Profile(
      name: 'Minh Anh',
      phone: phone,
      phoneVerified: verified,
      notificationsEnabled: true,
      version: 3,
    );

void main() {
  late ViewAccountService service;
  late ViewProfileController profile;
  late DateTime now;
  late void Function() tick;

  setUpAll(() {
    registerFallbackValue(_profile());
  });

  setUp(() {
    service = ViewAccountService();
    profile = ViewProfileController();
    now = DateTime.utc(2026, 12, 24, 10);
    when(() => profile.profile).thenReturn(_profile());
    when(() => profile.load()).thenAnswer((_) async {});
    when(() => profile.replace(any())).thenReturn(null);
  });

  Future<void> pumpPhone(
    WidgetTester tester, {
    Profile? initial,
    bool missingProfile = false,
    bool reduced = false,
    bool keyboard = false,
  }) async {
    if (missingProfile) {
      when(() => profile.profile).thenReturn(null);
    } else if (initial != null) {
      when(() => profile.profile).thenReturn(initial);
    }
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AccountService>.value(value: service),
          ChangeNotifierProvider<ProfileController>.value(value: profile),
        ],
        child: MaterialApp.router(
          routerConfig: GoRouter(
            routes: <RouteBase>[
              GoRoute(
                path: '/',
                builder: (_, _) => PhoneVerifyView(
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

  Future<void> openOtp(WidgetTester tester) async {
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    await tester.pump();
    expect(find.byType(OtpCodeInput), findsOneWidget);
  }

  testWidgets('valid number enables send and saves before sending SMS', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester, initial: _profile(phone: '+84987654321'));
    when(() => profile.save(phone: '+84912345678'))
        .thenAnswer((_) async => null);
    when(() => service.sendPhoneCode()).thenAnswer((_) async => 'sent');
    await tester.enterText(find.byType(TextField), '912345678');
    await tester.pump();
    expect(find.byType(PrimaryButton), findsOneWidget);
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    verifyInOrder(<void Function()>[
      () => profile.save(phone: '+84912345678'),
      () => service.sendPhoneCode(),
    ]);
  });

  testWidgets('OTP page shows the formatted international number', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    expect(find.textContaining('+84 912 345 678'), findsOneWidget);
  });

  testWidgets('typing six digits verifies exactly once', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    when(() => service.verifyPhone('123456')).thenAnswer(
      (_) async =>
          PhoneVerified(message: 'verified', profile: _profile(verified: true)),
    );
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.pump();
    verify(() => service.verifyPhone('123456')).called(1);
    expect(find.byType(PhoneStatusPill), findsOneWidget);
  });

  testWidgets('wrong code clears the field and keeps focus', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    when(() => service.verifyPhone('111111'))
        .thenThrow(StateError('private detail'));
    await tester.enterText(find.byType(TextField), '111111');
    await tester.pump();
    await tester.pump();
    final TextField field = tester.widget(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
    expect(tester.binding.focusManager.primaryFocus?.hasFocus, isTrue);
    expect(find.textContaining('Mã xác minh'), findsWidgets);
  });

  testWidgets('pasted six digits use the same single verification path', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    when(() => service.verifyPhone('654321')).thenAnswer(
      (_) async =>
          PhoneVerified(message: '', profile: _profile(verified: true)),
    );
    await tester.enterText(find.byType(TextField), '654321');
    await tester.pump();
    await tester.pump();
    verify(() => service.verifyPhone('654321')).called(1);
  });

  testWidgets('backspace removes one OTP digit', (WidgetTester tester) async {
    await pumpPhone(tester);
    await openOtp(tester);
    await tester.enterText(find.byType(TextField), '12345');
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    final TextField field = tester.widget(find.byType(TextField));
    expect(field.controller!.text, '1234');
  });

  testWidgets('resend countdown unlocks after the injected clock advances', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    expect(find.textContaining('00:45'), findsOneWidget);
    now = now.add(const Duration(seconds: 45));
    tick();
    await tester.pump();
    expect(find.text('Gửi lại mã'), findsOneWidget);
  });

  testWidgets('resumed lifecycle refreshes the countdown immediately', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    now = now.add(const Duration(seconds: 5));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.textContaining('00:40'), findsOneWidget);
  });

  testWidgets('back button returns from OTP to phone step', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    await tester.tap(find.byType(MotionIconButton));
    await tester.pump();
    expect(find.byType(PhoneNumberField), findsOneWidget);
  });

  testWidgets('verified profile offers change-number editing', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester, initial: _profile(verified: true));
    expect(find.byType(PhoneStatusPill), findsOneWidget);
    await tester.tap(find.byType(LinkButton));
    await tester.pump();
    expect(find.byType(PhoneNumberField), findsOneWidget);
  });

  testWidgets('success view omits the duplicate server sentence', (
    WidgetTester tester,
  ) async {
    await pumpPhone(tester);
    await openOtp(tester);
    when(() => service.verifyPhone('123456')).thenAnswer(
      (_) async => PhoneVerified(
        message: 'server sentence',
        profile: _profile(verified: true),
      ),
    );
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    await tester.pump();
    expect(find.text('Xong'), findsOneWidget);
    expect(find.text('server sentence'), findsNothing);
  });

  testWidgets('profile load failure is shown on the page', (
    WidgetTester tester,
  ) async {
    profile = ViewProfileController();
    when(() => profile.profile).thenReturn(null);
    when(() => profile.error).thenReturn('profile failed');
    when(() => profile.load()).thenAnswer((_) async {});
    await pumpPhone(tester, missingProfile: true);
    await tester.pump();
    expect(find.text('profile failed'), findsOneWidget);
  });

  testWidgets(
    'phone page stays usable at 320 px with keyboard and reduced motion',
    (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      await pumpPhone(tester, reduced: true, keyboard: true);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );
}
