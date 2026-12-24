import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/appointment/views/reschedule_sheet.dart';

import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

typedef Reply = FutureOr<ResponseBody> Function(RequestOptions request);

/// The visit is at 03:00 on Wednesday 23/12 in Vietnam; "now" is 01:00.
void main() {
  late AppointmentFixture fixture;
  late Map<String, dynamic> row;
  late Reply onMove;
  late Reply onSlots;
  tearDown(() => fixture.dispose());

  ResponseBody slotsFor(RequestOptions request) {
    final String date = request.queryParameters['date'] as String;
    Map<String, dynamic> slot(int hour, bool free) => <String, dynamic>{
      'start': '${date}T0$hour:00:00.000Z',
      'end': '${date}T0${hour + 1}:00:00.000Z',
      'available': free,
    };
    return jsonResponse(<String, dynamic>{
      'date': date,
      'slots': <Map<String, dynamic>>[slot(2, true), slot(3, false)],
    });
  }

  ResponseBody refuse(int status, String code, String message) => jsonResponse(
    <String, String>{'code': code, 'message': message},
    statusCode: status,
  );

  setUp(() {
    row = appointmentRow();
    onSlots = slotsFor;
    onMove = (RequestOptions request) {
      row = <String, dynamic>{
        ...row,
        'starts_at': (request.data as Map<String, dynamic>)['start'],
        'status': 'SCHEDULED',
      };
      return jsonResponse(<String, dynamic>{'item': row});
    };
    fixture = AppointmentFixture((RequestOptions request) async {
      return switch (request.path) {
        '/customer/appointments' => jsonResponse(
          appointmentPage(<Map<String, dynamic>>[row]),
        ),
        '/customer/appointments/appointment-1' => jsonResponse(
          <String, dynamic>{'item': row},
        ),
        '/customer/appointments/appointment-1/slots' => await onSlots(request),
        '/customer/appointments/appointment-1/reschedule' => await onMove(
          request,
        ),
        _ => throw StateError('Unexpected request: ${request.path}'),
      };
    });
  });

  Iterable<RequestOptions> moves() => fixture.adapter.requests.where(
    (RequestOptions request) => request.path.endsWith('/reschedule'),
  );

  Future<void> open(WidgetTester tester) async {
    await fixture.pump(tester);
    await tester.tap(find.text('Căn Aurora'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đổi lịch'));
    await tester.pumpAndSettle();
    expect(find.byType(RescheduleSheet), findsOneWidget);
  }

  Future<void> pickAndConfirm(WidgetTester tester) async {
    await tester.tap(find.text('09:00 - 10:00'));
    await tester.pump();
    await tester.tap(find.text('Xác nhận đổi lịch'));
    await tester.pumpAndSettle();
  }

  testWidgets('moves the visit and shows the new time everywhere', (
    WidgetTester tester,
  ) async {
    await open(tester);
    expect(find.textContaining('Lịch hiện tại: 03:00'), findsOneWidget);
    expect(find.textContaining('Trần Hoàng'), findsWidgets);
    await tester.tap(find.text('24/12'));
    await tester.pumpAndSettle();
    await pickAndConfirm(tester);

    expect(find.byType(RescheduleSheet), findsNothing);
    expect(moves().single.data, <String, dynamic>{
      'start': '2026-12-24T02:00:00.000Z',
      'from': '2026-12-22T20:00:00.000Z',
    });
    expect(find.textContaining('Thứ Năm, 24/12/2026'), findsOneWidget);
    expect(
      find.text('Đã đổi lịch hẹn. Chuyên viên sẽ xác nhận lại.'),
      findsOneWidget,
    );
    final int lists = fixture.adapter.requests
        .where((RequestOptions r) => r.path == '/customer/appointments')
        .length;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      fixture.adapter.requests.where(
        (RequestOptions r) => r.path == '/customer/appointments',
      ),
      hasLength(greaterThan(lists)),
    );
    expect(find.textContaining('09:00'), findsWidgets);
    expect(find.text('Chờ xác nhận'), findsWidgets);
  });

  testWidgets('needs a free slot before it can be confirmed', (
    WidgetTester tester,
  ) async {
    await open(tester);
    PrimaryButton button() => tester.widget(find.byType(PrimaryButton));
    expect(button().onPressed, isNull);
    await tester.tap(find.text('10:00 - 11:00'));
    await tester.pump();
    expect(button().onPressed, isNull);
    await tester.tap(find.text('09:00 - 10:00'));
    await tester.pump();
    expect(button().onPressed, isNotNull);
    await tester.tap(find.text('24/12'));
    await tester.pumpAndSettle();
    expect(button().onPressed, isNull);
  });

  testWidgets('a slot taken meanwhile reloads the hours', (
    WidgetTester tester,
  ) async {
    onMove = (_) => refuse(409, 'APPOINTMENT_OVERLAP', 'Vừa có người đặt.');
    await open(tester);
    await pickAndConfirm(tester);
    expect(find.text('Vừa có người đặt.'), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (RequestOptions r) => r.path.endsWith('/slots'),
      ),
      hasLength(2),
    );
    expect(find.text('Thử lại'), findsNothing);
  });

  testWidgets('a visit the advisor changed is shown again', (
    WidgetTester tester,
  ) async {
    onMove = (_) {
      row = appointmentRow(hours: 30);
      return refuse(409, 'APPOINTMENT_CHANGED', 'Lịch vừa được thay đổi.');
    };
    await open(tester);
    await pickAndConfirm(tester);
    expect(find.text('Lịch vừa được thay đổi.'), findsOneWidget);
    await tester.tap(find.text('Xem lại lịch hẹn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Thứ Năm, 24/12/2026'), findsOneWidget);
  });

  testWidgets('after a lost reply, closing shows what the server has', (
    WidgetTester tester,
  ) async {
    onMove = (RequestOptions request) {
      row = appointmentRow(hours: 30, status: 'SCHEDULED');
      throw DioException.connectionError(
        requestOptions: request,
        reason: 'lost',
      );
    };
    await open(tester);
    await pickAndConfirm(tester);
    expect(find.byType(RescheduleSheet), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng đổi lịch'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Thứ Năm, 24/12/2026'), findsOneWidget);
  });

  testWidgets('hours that fail to load can be tried again', (
    WidgetTester tester,
  ) async {
    onSlots = (_) => refuse(400, 'INVALID_INPUT', 'Ngày hẹn không hợp lệ.');
    await open(tester);
    expect(find.text('Ngày hẹn không hợp lệ.'), findsOneWidget);
    onSlots = slotsFor;
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('09:00 - 10:00'), findsOneWidget);
    expect(find.text('Ngày hẹn không hợp lệ.'), findsNothing);
  });

  testWidgets('cannot be closed or sent twice while sending', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> reply = Completer<ResponseBody>();
    onMove = (_) => reply.future;
    await open(tester);
    await tester.tap(find.text('09:00 - 10:00'));
    await tester.pump();
    await tester.tap(find.text('Xác nhận đổi lịch'));
    await tester.pump();
    await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(RescheduleSheet), findsOneWidget);
    expect(moves(), hasLength(1));
    row = appointmentRow(hours: 30);
    reply.complete(jsonResponse(<String, dynamic>{'item': row}));
    await tester.pumpAndSettle();
    expect(find.byType(RescheduleSheet), findsNothing);
  });

  for (final (String status, int hours) in <(String, int)>[
    ('CANCELLED', 2),
    ('COMPLETED', 2),
    ('CONFIRMED', -2),
  ]) {
    testWidgets('$status at $hours h cannot be moved', (
      WidgetTester tester,
    ) async {
      row = appointmentRow(status: status, hours: hours);
      await fixture.pump(tester);
      fixture.router.push('/appointments/appointment-1');
      await tester.pumpAndSettle();
      expect(find.text('Nhắn chuyên viên'), findsOneWidget);
      expect(find.text('Đổi lịch'), findsNothing);
    });
  }

  testWidgets('fits a small phone with large text', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    expect(tester.takeException(), isNull);
  });
}
