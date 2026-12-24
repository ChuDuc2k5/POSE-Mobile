import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/appointment/views/widgets/cancel_appointment_dialog.dart';

import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

void main() {
  late AppointmentFixture fixture;
  tearDown(() => fixture.dispose());

  Future<void> open(
    WidgetTester tester, {
    Future<ResponseBody> Function(RequestOptions request)? onCancel,
    String Function()? status,
    int Function()? detailStatus,
  }) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(
          appointmentPage(<Map<String, dynamic>>[
            appointmentRow(status: status?.call() ?? 'CONFIRMED'),
          ]),
        );
      }
      if (request.path == '/customer/appointments/appointment-1') {
        final int code = detailStatus?.call() ?? 200;
        if (code != 200) {
          return jsonResponse(<String, String>{
            'message': 'Không còn lịch hẹn.',
          }, statusCode: code);
        }
        return jsonResponse(<String, dynamic>{
          'item': appointmentRow(status: status?.call() ?? 'CONFIRMED'),
        });
      }
      if (request.path == '/customer/appointments/appointment-1/cancel') {
        expect(request.method, 'POST');
        return onCancel?.call(request) ?? jsonResponse(<String, String>{});
      }
      throw StateError('Unexpected request: ${request.path}');
    });
    await fixture.pump(tester);
    await tester.tap(find.text('Căn Aurora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Huỷ lịch'));
    await tester.pumpAndSettle();
    expect(find.byType(CancelAppointmentDialog), findsOneWidget);
  }

  for (final (String option, String body) in <(String, String)>[
    ('Tôi bận vào thời gian này', 'Tôi bận vào thời gian này'),
    ('Đã tìm được căn khác', 'Đã tìm được căn khác'),
    ('Muốn đổi sang căn khác', 'Muốn đổi sang căn khác'),
    ('Lý do khác', 'Lý do khác'),
  ]) {
    testWidgets('cancel sends the selected reason: $option', (tester) async {
      await open(tester);
      if (option != 'Tôi bận vào thời gian này') {
        await tester.ensureVisible(find.text(option));
        await tester.tap(find.text(option));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      final RequestOptions post = fixture.adapter.requests.singleWhere(
        (request) => request.path.endsWith('/cancel'),
      );
      expect(post.data, <String, dynamic>{'reason': body});
      expect(find.text('Đã huỷ lịch hẹn.'), findsOneWidget);
      expect(find.text('LÝ DO HUỶ'), findsOneWidget);
      expect(find.text('Huỷ lịch'), findsNothing);
    });
  }

  testWidgets('custom reason sends typed text and double tap sends once', (
    tester,
  ) async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    await open(tester, onCancel: (_) => pending.future);
    await tester.ensureVisible(find.text('Lý do khác'));
    await tester.tap(find.text('Lý do khác'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Cần đi công tác');
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      fixture.adapter.requests.where((e) => e.path.endsWith('/cancel')),
      hasLength(1),
    );
    expect(fixture.adapter.requests.last.data, <String, dynamic>{
      'reason': 'Cần đi công tác',
    });
    expect(find.byType(CancelAppointmentDialog), findsOneWidget);
    pending.complete(jsonResponse(<String, String>{}));
    await tester.pumpAndSettle();
    expect(find.text('Đã huỷ lịch hẹn.'), findsOneWidget);
  });

  testWidgets('409 closes, shows server message, and reloads detail', (
    tester,
  ) async {
    await open(
      tester,
      onCancel: (_) async => jsonResponse(<String, String>{
        'code': 'NOT_CANCELLABLE',
        'message': 'Quá giờ huỷ.',
      }, statusCode: 409),
    );
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.byType(CancelAppointmentDialog), findsNothing);
    expect(find.text('Quá giờ huỷ.'), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (e) => e.path == '/customer/appointments/appointment-1',
      ),
      hasLength(2),
    );
  });

  testWidgets('404 reloads into the not found state', (tester) async {
    bool missing = false;
    await open(
      tester,
      detailStatus: () => missing ? 404 : 200,
      onCancel: (_) async {
        missing = true;
        return jsonResponse(<String, String>{
          'code': 'NOT_FOUND',
          'message': 'Không còn lịch hẹn.',
        }, statusCode: 404);
      },
    );
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy lịch hẹn.'), findsOneWidget);
    expect(find.byType(CancelAppointmentDialog), findsNothing);
  });

  testWidgets('timeout reloads before a second try and keeps the choice', (
    tester,
  ) async {
    int sends = 0;
    await open(
      tester,
      onCancel: (request) async {
        sends++;
        if (sends == 1) {
          throw DioException(
            requestOptions: request,
            type: DioExceptionType.connectionTimeout,
          );
        }
        return jsonResponse(<String, String>{});
      },
    );
    await tester.tap(find.text('Đã tìm được căn khác'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(find.byType(CancelAppointmentDialog), findsOneWidget);
    expect(find.text('Đã tìm được căn khác'), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (e) => e.path == '/customer/appointments/appointment-1',
      ),
      hasLength(2),
    );
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(sends, 2);
    expect(find.text('Đã huỷ lịch hẹn.'), findsOneWidget);
  });

  testWidgets('list refreshes after cancellation and moves the card', (
    tester,
  ) async {
    bool cancelled = false;
    await open(
      tester,
      status: () => 'CONFIRMED',
      onCancel: (_) async {
        cancelled = true;
        return jsonResponse(<String, String>{});
      },
    );
    await tester.tap(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(cancelled, isTrue);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa có lịch xem nhà sắp tới.'), findsOneWidget);
    await tester.tap(find.text('Đã huỷ'));
    await tester.pumpAndSettle();
    expect(find.text('Căn Aurora'), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (e) =>
            e.path == '/customer/appointments' &&
            e.queryParameters['scope'] == 'past',
      ),
      isNotEmpty,
    );
  });

  testWidgets('cancel dialog fits 320 px with text scale and keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    await tester.ensureVisible(find.text('Lý do khác'));
    await tester.tap(find.text('Lý do khác'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.enterText(find.byType(TextField), 'Cần đổi lịch');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CancelAppointmentDialog), findsOneWidget);
    expect(find.byType(PrimaryButton), findsOneWidget);
    await tester.ensureVisible(find.byType(PrimaryButton));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.byType(PrimaryButton)).dy, lessThan(360));
  });

  testWidgets('cancel choices expose exclusive radio semantics', (
    tester,
  ) async {
    await open(tester);
    Semantics reason = tester.widget<Semantics>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Lý do khác',
      ),
    );
    expect(reason.properties.inMutuallyExclusiveGroup, isTrue);
    expect(reason.properties.checked, isFalse);
    await tester.tap(find.text('Lý do khác'));
    await tester.pumpAndSettle();
    reason = tester.widget<Semantics>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Lý do khác',
      ),
    );
    expect(reason.properties.checked, isTrue);
  });
}
