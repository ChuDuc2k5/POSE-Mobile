import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/appointment/controllers/appointment_controller.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';
import 'package:pose_mobile/features/appointment/views/booking_sheet.dart';
import 'package:pose_mobile/features/property/models/property.dart';

import '../../support/test_doubles.dart';

const String _property = '11111111-1111-4111-8111-111111111111';

typedef _Answer = FutureOr<ResponseBody> Function(RequestOptions request);

void main() {
  late List<RequestOptions> posts;
  late List<RequestOptions> reads;
  late _Answer onPost;
  _Answer? onRead;

  Map<String, dynamic> slots(
    String date, {
    bool full = false,
    bool sales = false,
  }) {
    return <String, dynamic>{
      'date': date,
      'slots': <dynamic>[
        for (final (String from, String to, bool free)
            in <(String, String, bool)>[
              ('08', '09', true),
              ('09', '10', false),
              ('10', '11', true),
            ])
          <String, dynamic>{
            'start': '${date}T$from:00:00+07:00',
            'end': '${date}T$to:00:00+07:00',
            'available': free && !full,
          },
      ],
      'sales': <dynamic>[
        if (sales)
          <String, dynamic>{
            'id': 'sales-1',
            'name': 'Nguyễn An',
            'reason': 'Phụ trách khu vực',
          },
      ],
    };
  }

  ResponseBody normalRead(RequestOptions request) {
    return jsonResponse(
      slots(
        request.queryParameters['date'] as String,
        sales: request.queryParameters['start'] != null,
      ),
    );
  }

  ResponseBody refuse(int status, String code, String message) {
    return jsonResponse(<String, dynamic>{
      'code': code,
      'message': message,
    }, statusCode: status);
  }

  AppointmentService service() {
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions request) async {
        if (request.path == '/ai/appointments') {
          posts.add(request);
          return onPost(request);
        }
        reads.add(request);
        return (onRead ?? normalRead)(request);
      });
    return AppointmentService(ApiClient(dio, const AppConfig()));
  }

  setUp(() {
    posts = <RequestOptions>[];
    reads = <RequestOptions>[];
    onRead = null;
    onPost = (_) => jsonResponse(<String, dynamic>{'sales_name': 'Lê Bình'});
  });

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(393, 852),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int key = 0;
    final AppointmentService appointments = service();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () => showBookingSheet(
              context,
              Property.fromJson(<String, dynamic>{
                'id': _property,
                'name': 'Căn hộ Aurora',
                'price': 1000000000,
              }),
              service: appointments,
              clock: () => DateTime.utc(2026, 12, 22, 18),
              requestKeyFactory: () => 'key-${++key}',
            ),
            child: const Text('mở'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('mở'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> phone(WidgetTester tester, [String value = '0912345678']) async {
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, value);
    await tester.pumpAndSettle();
  }

  testWidgets('books with the default advisor and shows who takes the visit', (
    WidgetTester tester,
  ) async {
    await open(tester);
    expect(find.text('T4'), findsOneWidget);
    await tap(tester, '09:00 - 10:00');
    await phone(tester);
    await tap(tester, 'Xác nhận đặt lịch');
    expect(posts, isEmpty, reason: 'a taken slot cannot be chosen');

    await tap(tester, '10:00 - 11:00');
    await tap(tester, 'Xác nhận đặt lịch');
    expect(posts.single.data, <String, dynamic>{
      'property_id': _property,
      'start': '2026-12-23T10:00:00+07:00',
      'end': '2026-12-23T11:00:00+07:00',
      'request_key': 'key-1',
      'phone': '0912345678',
    });
    expect(find.text('Đã gửi yêu cầu đặt lịch'), findsOneWidget);
    expect(find.text('T4 23/12 · 10:00 - 11:00'), findsOneWidget);
    expect(find.text('Chuyên viên: Lê Bình'), findsOneWidget);
    await tap(tester, 'Xong');
    expect(find.byType(BookingSheet), findsNothing);
  });

  testWidgets('a wrong phone number is not sent', (WidgetTester tester) async {
    await open(tester);
    await tap(tester, '08:00 - 09:00');
    await phone(tester, '+84112345678');
    await tap(tester, 'Xác nhận đặt lịch');
    expect(posts, isEmpty);
    expect(
      find.text('Số điện thoại di động Việt Nam không hợp lệ.'),
      findsOneWidget,
    );
  });

  testWidgets('sends once and stays open while the answer is on its way', (
    WidgetTester tester,
  ) async {
    final Completer<ResponseBody> answer = Completer<ResponseBody>();
    onPost = (_) => answer.future;
    await open(tester);
    await tap(tester, '08:00 - 09:00');
    await phone(tester);
    final Finder confirm = find.text('Xác nhận đặt lịch');
    await tester.tap(confirm);
    await tester.tap(confirm, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Đang gửi…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.tapAt(const Offset(200, 5));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(BookingSheet), findsOneWidget);
    expect(posts, hasLength(1));
    answer.complete(jsonResponse(<String, dynamic>{}));
    await tester.pumpAndSettle();
    expect(find.text('Đã gửi yêu cầu đặt lịch'), findsOneWidget);
  });

  testWidgets('a tap outside closes the sheet when nothing is being sent', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await tester.tapAt(const Offset(200, 5));
    await tester.pumpAndSettle();
    expect(find.byType(BookingSheet), findsNothing);
  });

  testWidgets('a slot taken meanwhile is cleared and the day is reloaded', (
    WidgetTester tester,
  ) async {
    onPost = (_) => refuse(409, 'APPOINTMENT_OVERLAP', 'Khung giờ đã có lịch.');
    await open(tester);
    await tap(tester, '08:00 - 09:00');
    await phone(tester);
    final int before = reads.length;
    await tap(tester, 'Xác nhận đặt lịch');
    expect(find.text('Khung giờ đã có lịch.'), findsOneWidget);
    expect(find.text('CHUYÊN VIÊN TƯ VẤN'), findsNothing);
    expect(reads.length, before + 1);
    expect(find.text('0912345678'), findsOneWidget);
  });

  testWidgets('a phone refusal keeps the chosen time', (
    WidgetTester tester,
  ) async {
    onPost = (_) =>
        refuse(409, 'IDENTITY_REVIEW_REQUIRED', 'Số đã gắn với khách khác.');
    await open(tester);
    await tap(tester, '08:00 - 09:00');
    await phone(tester);
    final int before = reads.length;
    await tap(tester, 'Xác nhận đặt lịch');
    expect(find.text('Số đã gắn với khách khác.'), findsOneWidget);
    expect(find.text('CHUYÊN VIÊN TƯ VẤN'), findsOneWidget);
    expect(reads.length, before);
  });

  testWidgets('a full day says so once', (WidgetTester tester) async {
    onRead = (RequestOptions request) => jsonResponse(
      slots(request.queryParameters['date'] as String, full: true),
    );
    await open(tester);
    expect(
      find.text('Ngày này đã kín lịch, vui lòng chọn ngày khác.'),
      findsOneWidget,
    );
  });

  testWidgets('failed slots and failed advisors can be loaded again', (
    WidgetTester tester,
  ) async {
    onRead = (_) => refuse(500, 'X', 'Máy chủ bận.');
    await open(tester);
    expect(find.text('Máy chủ bận.'), findsOneWidget);
    onRead = null;
    await tap(tester, 'Thử lại');
    onRead = (_) => refuse(500, 'X', 'Máy chủ bận.');
    await tap(tester, '08:00 - 09:00');
    onRead = null;
    await tap(tester, 'Tải lại chuyên viên');
    expect(find.text('Nguyễn An'), findsOneWidget);
    expect(find.text('Máy chủ bận.'), findsNothing);
  });

  testWidgets('the form fits a small phone with the keyboard open', (
    WidgetTester tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester, size: const Size(320, 640));
    await tap(tester, '08:00 - 09:00');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await phone(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('Xác nhận đặt lịch')).bottom,
      lessThanOrEqualTo(360),
    );
    expect(
      tester.getRect(find.byType(TextField).first).bottom,
      lessThanOrEqualTo(360),
    );
  });

  test('an earlier day that answers late is ignored', () async {
    final Completer<ResponseBody> slow = Completer<ResponseBody>();
    onRead = (RequestOptions request) {
      return request.queryParameters['date'] == '2026-12-23'
          ? slow.future
          : normalRead(request);
    };
    final AppointmentController controller = AppointmentController(
      service(),
      propertyId: _property,
      clock: () => DateTime.utc(2026, 12, 22, 18),
    );
    addTearDown(controller.dispose);
    final Future<void> first = controller.load();
    await controller.selectDay(controller.days[1]);
    slow.complete(jsonResponse(slots('2026-12-23')));
    await first;
    expect(controller.slots.first.startIso, startsWith('2026-12-24'));
  });
}
