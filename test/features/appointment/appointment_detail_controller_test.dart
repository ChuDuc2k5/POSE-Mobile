import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/appointment/controllers/appointment_detail_controller.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';

import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

void main() {
  test('appointment load and cancellation do not await a slow home', () async {
    final Completer<ResponseBody> home = Completer<ResponseBody>();
    final FakeHttpAdapter adapter = FakeHttpAdapter((request) async {
      if (request.path == '/customer/appointments/appointment-1') {
        return jsonResponse(<String, dynamic>{
          'item': appointmentRow(propertyId: 'home-1'),
        });
      }
      if (request.path == '/mobile/catalog/properties/home-1') {
        return home.future;
      }
      if (request.path.endsWith('/cancel')) {
        expect(request.data, <String, dynamic>{
          'reason': 'Tôi bận vào thời gian này',
        });
        return jsonResponse(<String, String>{});
      }
      throw StateError('Unexpected request: ${request.path}');
    });
    final Dio dio = Dio()..httpClientAdapter = adapter;
    final ApiClient api = ApiClient(dio, const AppConfig());
    final AppointmentDetailController controller = AppointmentDetailController(
      AppointmentService(api),
      PropertyService(api),
      clock: () => appointmentNow,
    );
    addTearDown(controller.dispose);
    await controller.load('appointment-1');
    expect(controller.appointment?.id, 'appointment-1');
    expect(controller.loading, isFalse);
    expect(await controller.cancel('Tôi bận vào thời gian này'), isNull);
    expect(controller.change, AppointmentChange.cancelled);
    expect(
      adapter.requests.where((e) => e.path.endsWith('/cancel')),
      hasLength(1),
    );
    home.complete(
      jsonResponse(<String, String>{'message': 'Nhà đã gỡ.'}, statusCode: 404),
    );
  });

  test('refresh keeps a loaded home for the same property', () async {
    final Completer<ResponseBody> secondHome = Completer<ResponseBody>();
    int homeCalls = 0;
    final FakeHttpAdapter adapter = FakeHttpAdapter((request) async {
      if (request.path == '/customer/appointments/appointment-1') {
        return jsonResponse(<String, dynamic>{
          'item': appointmentRow(propertyId: 'home-1'),
        });
      }
      if (request.path == '/mobile/catalog/properties/home-1') {
        homeCalls++;
        if (homeCalls == 2) return secondHome.future;
        return jsonResponse(<String, dynamic>{
          'item': <String, dynamic>{
            'id': 'home-1',
            'name': 'Căn Aurora',
            'location': 'Quận 7',
          },
        });
      }
      throw StateError('Unexpected request: ${request.path}');
    });
    final Dio dio = Dio()..httpClientAdapter = adapter;
    final ApiClient api = ApiClient(dio, const AppConfig());
    final AppointmentDetailController controller = AppointmentDetailController(
      AppointmentService(api),
      PropertyService(api),
      clock: () => appointmentNow,
    );
    addTearDown(controller.dispose);
    final Completer<void> homeLoaded = Completer<void>();
    controller.addListener(() {
      if (controller.home != null && !homeLoaded.isCompleted) {
        homeLoaded.complete();
      }
    });
    await controller.load('appointment-1');
    await homeLoaded.future;
    await controller.load('appointment-1');
    expect(controller.home?.item.name, 'Căn Aurora');
    secondHome.complete(
      jsonResponse(<String, String>{'message': 'Nhà đã gỡ.'}, statusCode: 404),
    );
  });
}
