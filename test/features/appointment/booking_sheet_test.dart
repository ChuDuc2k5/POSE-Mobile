import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/appointment/controllers/appointment_controller.dart';
import 'package:pose_mobile/features/appointment/models/appointment_slot.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';
import 'package:pose_mobile/features/appointment/views/booking_sheet.dart';
import 'package:pose_mobile/features/property/models/property.dart';

Property bookingProperty() {
  return Property.fromJson(<String, dynamic>{
    'id': '11111111-1111-4111-8111-111111111111',
    'name': 'Căn hộ trung tâm',
    'price': 1000000000,
    'currency': 'VND',
    'transaction_type': 'Sale',
    'price_period': 'Total',
  });
}

void main() {
  testWidgets('sheet fits at 320 px and text scale 1.3', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final AppointmentController controller =
        AppointmentController(
            AppointmentService(ApiClient(Dio(), const AppConfig())),
            propertyId: bookingProperty().id,
            clock: () => DateTime.utc(2026, 12, 22),
          )
          ..status = AppointmentStatus.loaded
          ..slots = <AppointmentSlot>[
            AppointmentSlot.fromJson(<String, dynamic>{
              'start': '2026-12-23T08:00:00+07:00',
              'end': '2026-12-23T09:00:00+07:00',
              'available': true,
            }),
          ];
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BookingSheet(
            property: bookingProperty(),
            service: AppointmentService(ApiClient(Dio(), const AppConfig())),
            controller: controller,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('CHỌN NGÀY'), findsOneWidget);
    expect(find.text('CHỌN GIỜ'), findsOneWidget);
    expect(find.text('Xác nhận đặt lịch'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
