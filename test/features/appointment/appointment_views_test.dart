// ignore_for_file: depend_on_referenced_packages

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/appointment/views/appointment_detail_view.dart';
import 'package:pose_mobile/features/appointment/views/my_appointments_view.dart';
import 'package:pose_mobile/features/appointment/views/widgets/appointment_card.dart';
import 'package:pose_mobile/features/appointment/views/widgets/appointment_status_pill.dart';
import 'package:pose_mobile/core/widgets/hover_lift.dart';
import 'package:pose_mobile/core/widgets/primary_button.dart';
import 'package:pose_mobile/features/notifications/models/notification_target.dart';
import 'package:pose_mobile/features/notifications/views/notification_navigation.dart';
import 'package:pose_mobile/features/property/views/widgets/property_image.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

import '../../support/app_harness.dart' show RecordingUrlLauncherPlatform;
import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

void main() {
  late AppointmentFixture fixture;
  tearDown(() => fixture.dispose());

  testWidgets('list shows status labels and Vietnam date across midnight', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      expect(request.queryParameters['scope'], 'upcoming');
      return jsonResponse(
        appointmentPage(<Map<String, dynamic>>[
          appointmentRow(id: 'scheduled', hours: 0, status: 'SCHEDULED'),
          appointmentRow(id: 'completed', hours: 3, status: 'COMPLETED'),
          appointmentRow(id: 'confirmed', hours: 1),
          appointmentRow(id: 'cancelled', hours: 2, status: 'CANCELLED'),
        ]),
      );
    });
    await fixture.pump(tester);
    expect(find.byType(MyAppointmentsView), findsOneWidget);
    expect(find.text('TH 12'), findsNWidgets(3));
    expect(find.text('01:00 · Thứ Tư'), findsOneWidget);
    expect(find.text('Chờ xác nhận'), findsOneWidget);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
    expect(find.text('Đã huỷ'), findsOneWidget); // Tab label only.
    expect(find.text('cancelled'), findsNothing);
    expect(fixture.adapter.requests, hasLength(1));
  });

  testWidgets('past waiting label, empty state, and server error retry', (
    tester,
  ) async {
    bool fail = false;
    fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      if (fail) {
        return jsonResponse(<String, String>{
          'message': 'Máy chủ bận.',
        }, statusCode: 500);
      }
      if (request.queryParameters['scope'] == 'past') {
        return jsonResponse(
          appointmentPage(<Map<String, dynamic>>[
            appointmentRow(id: 'past', hours: -1, status: 'SCHEDULED'),
          ]),
        );
      }
      return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
    });
    await fixture.pump(tester);
    expect(find.text('Bạn chưa có lịch xem nhà sắp tới.'), findsOneWidget);
    expect(find.text('Tìm bất động sản'), findsOneWidget);
    await tester.tap(find.text('Đã qua'));
    await tester.pumpAndSettle();
    expect(find.text('Đã qua giờ hẹn'), findsOneWidget);
    fail = true;
    await tester.drag(find.byType(ListView), const Offset(0, 350));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ bận.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Đã qua giờ hẹn'), findsOneWidget);
  });

  testWidgets('cancelled tab hides partial data if either scope fails', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      if (request.queryParameters['scope'] == 'past') {
        return jsonResponse(<String, String>{
          'message': 'Máy chủ bận.',
        }, statusCode: 500);
      }
      return jsonResponse(
        appointmentPage(<Map<String, dynamic>>[
          appointmentRow(
            id: 'cancelled',
            propertyName: 'Căn đã huỷ',
            status: 'CANCELLED',
          ),
        ]),
      );
    });
    await fixture.pump(tester);
    await tester.tap(find.text('Đã huỷ'));
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ bận.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.text('Căn đã huỷ'), findsNothing);
  });

  testWidgets('past and cancelled tabs show their own empty messages', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
    });
    await fixture.pump(tester);
    await tester.tap(find.text('Đã qua'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lịch hẹn nào đã qua.'), findsOneWidget);
    await tester.tap(find.text('Đã huỷ'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa có lịch hẹn nào bị huỷ.'), findsOneWidget);
    expect(
      fixture.adapter.requests.map((e) => e.queryParameters['scope']),
      <Object?>['upcoming', 'past'],
    );
  });

  testWidgets('detail omits missing home, advisor, end, and map', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      if (request.path == '/customer/appointments/appointment-1') {
        return jsonResponse(<String, dynamic>{
          'item': appointmentRow(
            hours: 0,
            propertyId: 'home-removed',
            propertyName: null,
            advisor: null,
            notes: 'Đến đúng giờ.',
          ),
        });
      }
      expect(request.path, '/mobile/catalog/properties/home-removed');
      return jsonResponse(<String, String>{
        'message': 'Nhà đã gỡ.',
      }, statusCode: 404);
    });
    await fixture.pump(tester);
    fixture.router.push('/appointments/appointment-1');
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentDetailView), findsOneWidget);
    expect(find.text('Lịch xem nhà'), findsOneWidget);
    expect(find.text('Đang sắp xếp chuyên viên'), findsOneWidget);
    expect(find.text('01:00 · Thứ Tư, 23/12/2026'), findsOneWidget);
    expect(find.text('Đến đúng giờ.'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsNothing);
    expect(find.text('LÝ DO HUỶ'), findsNothing);
    final TextButton photo = tester.widget<TextButton>(
      find
          .ancestor(
            of: find.byType(PropertyImage),
            matching: find.byType(TextButton),
          )
          .first,
    );
    expect(photo.onPressed, isNull);
  });

  testWidgets('detail map opens the exact encoded external URI', (
    tester,
  ) async {
    final RecordingUrlLauncherPlatform launcher =
        RecordingUrlLauncherPlatform();
    final UrlLauncherPlatform previous = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = launcher;
    addTearDown(() => UrlLauncherPlatform.instance = previous);
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      if (request.path == '/customer/appointments/appointment-1') {
        return jsonResponse(<String, dynamic>{
          'item': appointmentRow(propertyId: 'home-1'),
        });
      }
      expect(request.path, '/mobile/catalog/properties/home-1');
      return jsonResponse(<String, dynamic>{
        'item': <String, dynamic>{
          'id': 'home-1',
          'name': 'Căn Aurora',
          'location': 'Nguyễn Lương Bằng, Quận 7',
          'area': 72,
          'bedrooms': 2,
          'price': 4850000000,
        },
      });
    });
    await fixture.pump(tester);
    fixture.router.push('/appointments/appointment-1');
    await tester.pumpAndSettle();
    expect(find.text('72 m² · 2 PN · 4,85 tỷ'), findsOneWidget);
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    expect(
      launcher.launchedUrls.single,
      'https://www.google.com/maps/search/?api=1&query=Nguy%E1%BB%85n%20L%C6%B0%C6%A1ng%20B%E1%BA%B1ng%2C%20Qu%E1%BA%ADn%207',
    );
    launcher.launchResult = false;
    await tester.tap(find.text('Chỉ đường'));
    await tester.pump();
    expect(find.text('Không thể mở bản đồ.'), findsOneWidget);
  });

  testWidgets('detail 404 shows a back path and retryable errors', (
    tester,
  ) async {
    int status = 404;
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      expect(request.path, '/customer/appointments/appointment-1');
      return jsonResponse(<String, String>{
        'message': 'Máy chủ bận.',
      }, statusCode: status);
    });
    await fixture.pump(tester);
    fixture.router.push('/appointments/appointment-1');
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy lịch hẹn.'), findsOneWidget);
    expect(find.byTooltip('Quay lại'), findsOneWidget);
    fixture.router.pop();
    await tester.pumpAndSettle();
    status = 500;
    fixture.router.push('/appointments/appointment-1');
    await tester.pumpAndSettle();
    expect(find.text('Máy chủ bận.'), findsOneWidget);
    expect(find.text('Thử lại'), findsOneWidget);
  });

  testWidgets('appointment notification opens its detail request', (
    tester,
  ) async {
    const String id = '11111111-1111-4111-8111-111111111111';
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      expect(request.path, '/customer/appointments/$id');
      return jsonResponse(<String, dynamic>{'item': appointmentRow(id: id)});
    });
    await fixture.pump(tester);
    openNotificationTarget(
      fixture.router,
      const NotificationTarget(screen: 'appointment', id: id),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentDetailView), findsOneWidget);
    expect(find.text('Căn Aurora'), findsOneWidget);
    expect(fixture.adapter.requests.last.path, '/customer/appointments/$id');
  });

  testWidgets('short list loads later pages automatically', (tester) async {
    fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      final int page = int.parse(request.queryParameters['page'] as String);
      return jsonResponse(<String, dynamic>{
        'items': switch (page) {
          1 => <Map<String, dynamic>>[
            appointmentRow(id: 'first', propertyName: 'Căn đầu'),
          ],
          2 => <Map<String, dynamic>>[
            appointmentRow(id: 'second', propertyName: 'Căn sau'),
          ],
          _ => <Map<String, dynamic>>[],
        },
        'pageSize': 1,
      });
    });
    await fixture.pump(tester);
    expect(find.text('Căn đầu'), findsOneWidget);
    expect(find.text('Căn sau'), findsOneWidget);
    expect(
      fixture.adapter.requests.map((e) => e.queryParameters['page']),
      <Object?>['1', '2', '3'],
    );
  });

  testWidgets('next page failure stays below cards and retries that page', (
    tester,
  ) async {
    int pageTwoCalls = 0;
    fixture = AppointmentFixture((request) async {
      final int page = int.parse(request.queryParameters['page'] as String);
      if (page == 1) {
        return jsonResponse(<String, dynamic>{
          'items': <Map<String, dynamic>>[appointmentRow()],
          'pageSize': 1,
        });
      }
      if (page == 2 && ++pageTwoCalls == 1) {
        return jsonResponse(<String, String>{
          'message': 'Trang tiếp theo lỗi.',
        }, statusCode: 500);
      }
      return jsonResponse(<String, dynamic>{
        'items': page == 2
            ? <Map<String, dynamic>>[
                appointmentRow(id: 'second', propertyName: 'Căn sau'),
              ]
            : <Map<String, dynamic>>[],
        'pageSize': 1,
      });
    });
    await fixture.pump(tester);
    expect(find.text('Căn Aurora'), findsOneWidget);
    expect(find.text('Trang tiếp theo lỗi.'), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.pumpAndSettle();
    expect(find.text('Căn Aurora'), findsOneWidget);
    expect(find.text('Căn sau'), findsOneWidget);
    expect(pageTwoCalls, 2);
  });

  testWidgets('returning from unchanged detail keeps the loaded list', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(
          appointmentPage(<Map<String, dynamic>>[appointmentRow()]),
        );
      }
      expect(request.path, '/customer/appointments/appointment-1');
      return jsonResponse(<String, dynamic>{'item': appointmentRow()});
    });
    await fixture.pump(tester);
    await tester.tap(find.text('Căn Aurora'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Căn Aurora'), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (request) => request.path == '/customer/appointments',
      ),
      hasLength(1),
    );
  });

  testWidgets('detail without a pop path returns to account', (tester) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
      }
      return jsonResponse(<String, dynamic>{'item': appointmentRow()});
    });
    await fixture.pump(tester);
    fixture.router.go('/appointments/appointment-1');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Tài khoản'), findsOneWidget);
  });

  testWidgets('card has one label and spacing outside hover surface', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      return jsonResponse(
        appointmentPage(<Map<String, dynamic>>[appointmentRow()]),
      );
    });
    await fixture.pump(tester);
    final Semantics semantics = tester.widget<Semantics>(
      find
          .ancestor(
            of: find.byType(HoverLift),
            matching: find.byType(Semantics),
          )
          .first,
    );
    expect(semantics.properties.label, contains('Căn Aurora'));
    expect(semantics.properties.onTap, isNotNull);
    final Padding spacing = tester.widget<Padding>(
      find
          .descendant(
            of: find.byType(AppointmentCard),
            matching: find.byType(Padding),
          )
          .first,
    );
    expect(spacing.padding, const EdgeInsets.only(bottom: 12));
  });

  testWidgets('card and detail use the same status pill', (tester) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(
          appointmentPage(<Map<String, dynamic>>[appointmentRow()]),
        );
      }
      return jsonResponse(<String, dynamic>{'item': appointmentRow()});
    });
    await fixture.pump(tester);
    expect(find.byType(AppointmentStatusPill), findsOneWidget);
    await tester.tap(find.text('Căn Aurora'));
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentStatusPill), findsOneWidget);
    expect(find.text('Đã xác nhận'), findsOneWidget);
  });

  testWidgets('returning from detail preserves the scrolled page', (
    tester,
  ) async {
    fixture = AppointmentFixture((request) async {
      if (request.path == '/customer/appointments') {
        return jsonResponse(
          appointmentPage(<Map<String, dynamic>>[
            for (int index = 0; index < 12; index++)
              appointmentRow(
                id: 'appointment-$index',
                propertyName: 'Căn $index',
                hours: index + 1,
              ),
          ]),
        );
      }
      expect(request.path, '/customer/appointments/appointment-11');
      return jsonResponse(<String, dynamic>{
        'item': appointmentRow(
          id: 'appointment-11',
          propertyName: 'Căn 11',
          hours: 12,
        ),
      });
    });
    await fixture.pump(tester);
    await tester.scrollUntilVisible(find.text('Căn 11'), 200);
    await tester.pumpAndSettle();
    final double before = tester.getTopLeft(find.text('Căn 11')).dy;
    await tester.tap(find.text('Căn 11'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Căn 11')).dy, closeTo(before, 1));
    expect(
      fixture.adapter.requests.where(
        (request) => request.path == '/customer/appointments',
      ),
      hasLength(1),
    );
  });

  testWidgets('upcoming empty action uses a primary button', (tester) async {
    fixture = AppointmentFixture((request) async {
      return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
    });
    await fixture.pump(tester);
    expect(
      find.widgetWithText(PrimaryButton, 'Tìm bất động sản'),
      findsOneWidget,
    );
  });
}
