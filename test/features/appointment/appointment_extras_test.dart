import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/appointment/models/my_appointment.dart';
import 'package:pose_mobile/features/appointment/utils/advisor_phone.dart';
import 'package:pose_mobile/features/appointment/utils/calendar_event.dart';
import 'package:pose_mobile/features/appointment/views/review_sheet.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../support/app_harness.dart' show RecordingUrlLauncherPlatform;
import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

void main() {
  late AppointmentFixture fixture;
  late RecordingUrlLauncherPlatform launcher;
  int reviewStatus = 200;

  Future<void> open(WidgetTester tester, Map<String, dynamic> row) async {
    launcher = RecordingUrlLauncherPlatform();
    final UrlLauncherPlatform previous = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = previous);
    fixture = AppointmentFixture((RequestOptions request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      if (request.path.endsWith('/review')) {
        return reviewStatus == 200
            ? jsonResponse(<String, dynamic>{
                'item': <String, dynamic>{...row, 'review': request.data},
              })
            : jsonResponse(<String, String>{
                'message': 'Chưa thể gửi đánh giá.',
              }, statusCode: reviewStatus);
      }
      return jsonResponse(<String, dynamic>{'item': row});
    });
    addTearDown(fixture.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 1100);
    addTearDown(tester.view.reset);
    await fixture.pump(tester);
    fixture.router.push('/appointments/appointment-1');
    await tester.pumpAndSettle();
  }

  setUp(() => reviewStatus = 200);

  test('only dials numbers a phone can call', () {
    expect(advisorPhoneUri('0901 234.567').toString(), 'tel:0901234567');
    expect(advisorPhoneUri('+84 901-234-567').toString(), 'tel:+84901234567');
    for (final String? bad in <String?>[null, '', '123', '*21*0901#', 'abc']) {
      expect(advisorPhoneUri(bad), isNull, reason: '$bad');
    }
  });

  test('a calendar entry lasts an hour when the end is unknown', () {
    final CalendarEvent event = CalendarEvent.of(
      MyAppointment.fromJson(appointmentRow())!,
      location: 'Quận 7',
    );
    expect(event.title, 'Xem nhà: Căn Aurora');
    expect(event.end.difference(event.start), const Duration(hours: 1));
    expect(
      event.webUri.queryParameters['dates'],
      '20261222T200000Z/20261222T210000Z',
    );
    expect(event.webUri.queryParameters['location'], 'Quận 7');
  });

  testWidgets('calls the advisor and adds an open visit to the calendar', (
    tester,
  ) async {
    await open(tester, <String, dynamic>{
      ...appointmentRow(),
      'sales_phone': '0901234567',
    });
    expect(find.text('0901234567'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Gọi chuyên viên'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Thêm vào lịch điện thoại'));
    await tester.tap(find.text('Thêm vào lịch điện thoại'));
    await tester.pumpAndSettle();
    expect(launcher.launchedUrls.first, 'tel:0901234567');
    expect(
      launcher.launchedUrls.last,
      startsWith('https://calendar.google.com/calendar/render?'),
    );
    launcher.launchResult = false;
    await tester.tap(find.bySemanticsLabel('Gọi chuyên viên'));
    await tester.pump();
    expect(find.textContaining('Không thể mở cuộc gọi'), findsOneWidget);
    expect(find.text('Đánh giá buổi xem'), findsNothing);
  });

  testWidgets('hides call and calendar when they do not apply', (tester) async {
    await open(tester, appointmentRow(hours: -30, status: 'COMPLETED'));
    expect(find.bySemanticsLabel('Gọi chuyên viên'), findsNothing);
    expect(find.text('Thêm vào lịch điện thoại'), findsNothing);
    expect(find.text('Đánh giá buổi xem'), findsOneWidget);
  });

  testWidgets('a finished visit can be reviewed and corrected', (tester) async {
    await open(tester, appointmentRow(hours: -30, status: 'COMPLETED'));
    await tester.ensureVisible(find.text('Đánh giá buổi xem'));
    await tester.tap(find.text('Đánh giá buổi xem'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNull,
    );
    await tester.tap(find.byTooltip('4 sao'));
    await tester.pump();
    expect(find.text('Hài lòng'), findsOneWidget);
    reviewStatus = 503;
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewSheet), findsOneWidget);
    expect(find.text('Chưa thể gửi đánh giá.'), findsOneWidget);
    reviewStatus = 200;
    await tester.tap(find.text('Gửi đánh giá'));
    await tester.pumpAndSettle();
    final RequestOptions sent = fixture.adapter.requests.last;
    expect(sent.method, 'PUT');
    expect(sent.data, <String, dynamic>{'rating': 4, 'comment': ''});
    expect(find.byType(ReviewSheet), findsNothing);
    expect(find.text('Cảm ơn bạn đã đánh giá.'), findsOneWidget);
    expect(find.text('Sửa đánh giá'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Bạn đã đánh giá 4 trên 5 sao'),
      findsOneWidget,
    );
  });
}
