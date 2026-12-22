import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/app/app.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/auth/views/sign_in_view.dart';
import 'package:pose_mobile/features/auth/views/sign_up_view.dart';
import 'package:pose_mobile/features/auth/views/widgets/auth_alert.dart';
import 'package:pose_mobile/features/auth/views/widgets/auth_page.dart';
import 'package:pose_mobile/core/widgets/entrance.dart';

import '../../../support/app_harness.dart';

void main() {
  testWidgets('welcome sign-in works before entrance settles', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness();
    addTearDown(harness.dispose);
    unawaited(harness.sessions.restore());
    await tester.pumpWidget(
      TeravaApp(key: UniqueKey(), dependencies: harness.dependencies),
    );
    await tester.pump();
    await tester.pump();
    final Finder signIn = find.byType(ElevatedButton).first;
    expect(signIn, findsOneWidget);
    await tester.tap(signIn);
    await tester.pumpAndSettle();
    expect(find.byType(SignInView), findsOneWidget);
  });

  testWidgets('typing and showing an error does not replay entrance', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = _wrongPassword();
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    await tester.pump(const Duration(milliseconds: 16));
    expect(_entranceOpacities(tester), everyElement(1));
    await tester.tap(find.byType(ElevatedButton).last);
    for (int frame = 0; frame < 20; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      expect(_entranceOpacities(tester), everyElement(1));
    }
    expect(find.byType(AuthAlert), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('tab pill slides from the old side to the new one', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.tap(find.byType(ElevatedButton).first);
    await _pumpUntilShown(tester, find.byType(SignInView));
    expect(_pillX(tester, find.byType(SignInView)), -1);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đăng ký'));
    final Finder signUp = find.byType(SignUpView);
    await _pumpUntilShown(tester, signUp);
    expect(_pillX(tester, signUp), -1);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_pillX(tester, signUp), inExclusiveRange(-1, 1));
    await tester.pumpAndSettle();
    expect(_pillX(tester, signUp), 1);

    await tester.tap(find.text('Đăng nhập').first);
    await _pumpUntilShown(tester, find.byType(SignInView));
    expect(_pillX(tester, find.byType(SignInView)), 1);
    await tester.pumpAndSettle();
    expect(_pillX(tester, find.byType(SignInView)), -1);
  });

  testWidgets('the same wrong-password error shakes on both submits', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = _wrongPassword();
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'wrong');
    for (int attempt = 0; attempt < 2; attempt++) {
      await tester.tap(find.byType(ElevatedButton).last);
      double widest = 0;
      for (int frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        widest = math.max(widest, _alertShift(tester).abs());
      }
      expect(widest, greaterThan(1), reason: 'attempt $attempt');
      await tester.pumpAndSettle();
      expect(_alertShift(tester), closeTo(0, .001));
    }
  });

  testWidgets('one primary tap sends exactly one haptic call', (
    WidgetTester tester,
  ) async {
    final List<MethodCall> calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (
          MethodCall call,
        ) async {
          calls.add(call);
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: PrimaryButton(label: 'Continue', onPressed: () {}),
      ),
    );
    await tester.tap(find.byType(ElevatedButton));
    expect(
      calls.where((MethodCall call) => call.method == 'HapticFeedback.vibrate'),
      hasLength(1),
    );
  });

  testWidgets('auth routes expose a stable page and busy dimming scope', (
    WidgetTester tester,
  ) async {
    final AppHarness harness = AppHarness();
    addTearDown(harness.dispose);
    await harness.pump(tester);
    await tester.tap(find.byType(ElevatedButton).first);
    await tester.pumpAndSettle();
    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.byType(Entrance), findsAtLeastNWidgets(4));
  });
}

AppHarness _wrongPassword() {
  return AppHarness(
    handler: (RequestOptions options) async {
      await Future<void>.delayed(const Duration(milliseconds: 80));
      if (options.path.endsWith('/auth/mobile/signin')) {
        return jsonResponse(<String, String>{
          'message': 'Wrong password',
        }, statusCode: 401);
      }
      return jsonResponse(<String, String>{'message': 'ok'});
    },
  );
}

Future<void> _pumpUntilShown(WidgetTester tester, Finder page) async {
  for (int frame = 0; frame < 5 && page.evaluate().isEmpty; frame++) {
    await tester.pump();
  }
  expect(page, findsOneWidget);
}

List<double> _entranceOpacities(WidgetTester tester) {
  return find
      .byType(Entrance)
      .evaluate()
      .map(
        (Element element) => tester
            .widget<Opacity>(
              find
                  .descendant(
                    of: find.byWidget(element.widget),
                    matching: find.byType(Opacity),
                  )
                  .first,
            )
            .opacity,
      )
      .toList();
}

double _pillX(WidgetTester tester, Finder page) {
  final Finder align = find.descendant(
    of: find.descendant(of: page, matching: find.byType(AnimatedAlign)),
    matching: find.byType(Align),
  );
  return (tester.widget<Align>(align.first).alignment as Alignment).x;
}

double _alertShift(WidgetTester tester) {
  final Finder shift = find.descendant(
    of: find.byType(AuthAlert),
    matching: find.byType(Transform),
  );
  if (shift.evaluate().isEmpty) {
    return 0;
  }
  return tester.widget<Transform>(shift.first).transform.getTranslation().x;
}
