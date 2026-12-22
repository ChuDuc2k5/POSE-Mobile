import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/appointment/controllers/appointment_controller.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';

import '../../support/test_doubles.dart';

const String appointmentPropertyId = '11111111-1111-4111-8111-111111111111';

Map<String, dynamic> slotsJson({bool includeSales = false}) {
  return <String, dynamic>{
    'date': '2026-12-23',
    'slots': <dynamic>[
      <String, dynamic>{
        'start': '2026-12-23T08:00:00+07:00',
        'end': '2026-12-23T09:00:00+07:00',
        'available': true,
      },
      <String, dynamic>{
        'start': '2026-12-23T09:00:00+07:00',
        'end': '2026-12-23T10:00:00+07:00',
        'available': false,
      },
    ],
    'sales': includeSales
        ? <dynamic>[
            <String, dynamic>{
              'id': 'sales-1',
              'name': 'Nguyễn An',
              'reason': 'Phù hợp khung giờ',
              'recommended': true,
            },
          ]
        : <dynamic>[],
  };
}

void main() {
  test('uses Vietnam date, exact booking body, and selected sales', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        if (options.path == '/mobile/appointments/slots') {
          return jsonResponse(
            slotsJson(includeSales: options.queryParameters['start'] != null),
          );
        }
        return jsonResponse(<String, dynamic>{});
      });
    final AppointmentController controller = AppointmentController(
      AppointmentService(ApiClient(dio, const AppConfig())),
      propertyId: appointmentPropertyId,
      clock: () => DateTime.utc(2026, 12, 22, 18),
      requestKeyFactory: () => 'key-1',
    );
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.days.first, DateTime.utc(2026, 12, 23));
    expect(requests.first.queryParameters['date'], '2026-12-23');

    await controller.selectSlot(controller.slots.first);
    controller.selectSales(controller.sales.single);
    final bool sent = await controller.confirm(
      phone: '+84 912 345 678',
      note: 'Gọi trước khi đến',
    );

    expect(sent, isTrue);
    final RequestOptions post = requests.last;
    expect(post.path, '/ai/appointments');
    expect(post.data, <String, dynamic>{
      'property_id': appointmentPropertyId,
      'start': '2026-12-23T08:00:00+07:00',
      'end': '2026-12-23T09:00:00+07:00',
      'request_key': 'key-1',
      'phone': '0912345678',
      'note': 'Gọi trước khi đến',
      'sales_id': 'sales-1',
    });
  });

  test('keeps the request key after network failure and changes it after slot change', () async {
    final List<RequestOptions> requests = <RequestOptions>[];
    int postCalls = 0;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        requests.add(options);
        if (options.path == '/mobile/appointments/slots') {
          return jsonResponse(slotsJson());
        }
        postCalls++;
        if (postCalls == 1) {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        return jsonResponse(<String, dynamic>{});
      });
    int keyNumber = 0;
    final AppointmentController controller = AppointmentController(
      AppointmentService(ApiClient(dio, const AppConfig())),
      propertyId: appointmentPropertyId,
      clock: () => DateTime.utc(2026, 12, 23),
      requestKeyFactory: () => 'key-${++keyNumber}',
    );
    addTearDown(controller.dispose);

    await controller.load();
    await controller.selectSlot(controller.slots.first);
    await controller.confirm(phone: '0912345678');
    await controller.confirm(phone: '0912345678');

    final List<RequestOptions> posts = requests
        .where((RequestOptions value) => value.path == '/ai/appointments')
        .toList();
    expect(posts, hasLength(2));
    expect(posts[0].data['request_key'], 'key-1');
    expect(posts[1].data['request_key'], 'key-1');

    await controller.selectDay(controller.days[1]);
    expect(controller.requestKey, isNull);
  });

  test('409 clears the choice and reloads the selected day', () async {
    int slotRequests = 0;
    final Dio dio = Dio()
      ..httpClientAdapter = FakeHttpAdapter((RequestOptions options) async {
        if (options.path == '/mobile/appointments/slots') {
          slotRequests++;
          return jsonResponse(slotsJson());
        }
        return jsonResponse(<String, dynamic>{
          'code': 'APPOINTMENT_OVERLAP',
          'message': 'Khung giờ vừa có người đặt.',
        }, statusCode: 409);
      });
    final AppointmentController controller = AppointmentController(
      AppointmentService(ApiClient(dio, const AppConfig())),
      propertyId: appointmentPropertyId,
      clock: () => DateTime.utc(2026, 12, 23),
      requestKeyFactory: () => 'key-1',
    );
    addTearDown(controller.dispose);

    await controller.load();
    await controller.selectSlot(controller.slots.first);
    await controller.confirm(phone: '0912345678');

    expect(controller.selectedSlot, isNull);
    expect(controller.errorMessage, 'Khung giờ vừa có người đặt.');
    expect(slotRequests, 3);
  });

  test('phone validation accepts normalized Vietnam mobiles only', () {
    expect(normalizeVietnamesePhone(' +84 (912) 345-678 '), '0912345678');
    expect(normalizeVietnamesePhone('0912345678'), '0912345678');
    expect(normalizeVietnamesePhone('0123456789'), isNull);
    expect(normalizeVietnamesePhone('091234567'), isNull);
  });
}
