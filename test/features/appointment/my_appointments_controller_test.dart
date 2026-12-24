import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/features/appointment/controllers/my_appointments_controller.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';

import '../../support/test_doubles.dart';

final DateTime _now = DateTime.utc(2026, 12, 22, 18);

Map<String, dynamic> _row(String id, int hours, String status) =>
    <String, dynamic>{
      'id': id,
      'starts_at': _now.add(Duration(hours: hours)).toIso8601String(),
      'status': status,
      'property': <String, String>{'name': id},
    };

Map<String, dynamic> _page(List<Map<String, dynamic>> rows) =>
    <String, dynamic>{'items': rows, 'pageSize': 1};

void main() {
  late FakeHttpAdapter adapter;
  late MyAppointmentsController controller;

  MyAppointmentsController makeController(
    Future<ResponseBody> Function(RequestOptions request) handler,
  ) {
    final Dio dio = Dio()
      ..httpClientAdapter = adapter = FakeHttpAdapter(handler);
    return MyAppointmentsController(
      AppointmentService(ApiClient(dio, const AppConfig())),
      clock: () => _now,
    );
  }

  tearDown(() => controller.dispose());

  test('splits mixed pages and sorts each tab in UTC order', () async {
    final Map<String, Map<int, List<Map<String, dynamic>>>> pages = {
      'upcoming': {
        1: <Map<String, dynamic>>[_row('cancel-new', 9, 'CANCELLED')],
        2: <Map<String, dynamic>>[_row('later', 5, 'SCHEDULED')],
        3: <Map<String, dynamic>>[_row('sooner', 2, 'CONFIRMED')],
      },
      'past': {
        1: <Map<String, dynamic>>[_row('cancel-old', -8, 'CANCELLED')],
        2: <Map<String, dynamic>>[_row('older', -5, 'COMPLETED')],
        3: <Map<String, dynamic>>[_row('recent', -1, 'SCHEDULED')],
      },
    };
    controller = makeController((request) async {
      expect(request.path, '/customer/appointments');
      final String scope = request.queryParameters['scope'] as String;
      final int page = int.parse(request.queryParameters['page'] as String);
      return jsonResponse(
        _page(pages[scope]![page] ?? <Map<String, dynamic>>[]),
      );
    });
    await controller.load();
    expect(
      controller.items(AppointmentListTab.upcoming).map((e) => e.id),
      <String>['later'],
    );
    expect(adapter.requests.map((e) => e.queryParameters['page']), <Object?>[
      '1',
      '2',
    ]);
    await controller.loadMore(AppointmentListTab.upcoming);
    expect(
      controller.items(AppointmentListTab.upcoming).map((e) => e.id),
      <String>['sooner', 'later'],
    );
    await controller.select(AppointmentListTab.past);
    await controller.loadMore(AppointmentListTab.past);
    expect(controller.items(AppointmentListTab.past).map((e) => e.id), <String>[
      'recent',
      'older',
    ]);
    await controller.select(AppointmentListTab.cancelled);
    expect(controller.error, isNull);
    expect(
      controller.items(AppointmentListTab.cancelled).map((e) => e.id),
      <String>['cancel-new', 'cancel-old'],
    );
    await controller.loadMore(AppointmentListTab.cancelled);
    expect(
      adapter.requests
          .where((e) => e.queryParameters['scope'] == 'past')
          .map((e) => e.queryParameters['page']),
      <Object?>['1', '2', '3', '4'],
    );
  });

  test(
    'cancelled tab reports a failed scope instead of a complete list',
    () async {
      controller = makeController((request) async {
        expect(request.path, '/customer/appointments');
        if (request.queryParameters['scope'] == 'past') {
          return jsonResponse(<String, String>{
            'message': 'Máy chủ bận.',
          }, statusCode: 500);
        }
        return jsonResponse(
          _page(<Map<String, dynamic>>[_row('cancel-new', 2, 'CANCELLED')]),
        );
      });
      await controller.select(AppointmentListTab.cancelled);
      expect(controller.error, 'Máy chủ bận.');
      expect(adapter.requests.map((e) => e.queryParameters['scope']), <Object?>[
        'upcoming',
        'past',
      ]);
    },
  );

  test('a refresh ignores an older page answer', () async {
    final first = Completer<ResponseBody>();
    int calls = 0;
    controller = makeController((request) async {
      expect(request.path, '/customer/appointments');
      calls++;
      if (calls == 1) return first.future;
      return jsonResponse(
        _page(<Map<String, dynamic>>[_row('new', 1, 'CONFIRMED')]),
      );
    });
    final old = controller.load();
    await controller.load(refresh: true);
    first.complete(
      jsonResponse(_page(<Map<String, dynamic>>[_row('old', 2, 'CONFIRMED')])),
    );
    await old;
    expect(
      controller.items(AppointmentListTab.upcoming).map((e) => e.id),
      <String>['new'],
    );
    expect(adapter.requests, hasLength(2));
  });

  test('overlapping pages merge by id and use the newest answer', () async {
    controller = makeController((request) async {
      final int page = int.parse(request.queryParameters['page'] as String);
      return jsonResponse(
        _page(switch (page) {
          1 => <Map<String, dynamic>>[_row('same', 1, 'SCHEDULED')],
          2 => <Map<String, dynamic>>[_row('same', 1, 'CONFIRMED')],
          3 => <Map<String, dynamic>>[_row('another', 2, 'CONFIRMED')],
          _ => <Map<String, dynamic>>[],
        }),
      );
    });
    await controller.load();
    await controller.loadMore(AppointmentListTab.upcoming);
    expect(
      controller.items(AppointmentListTab.upcoming).map((item) => item.id),
      <String>['same', 'another'],
    );
    expect(
      controller.items(AppointmentListTab.upcoming).first.status.name,
      'confirmed',
    );
    expect(adapter.requests.map((e) => e.queryParameters['page']), <Object?>[
      '1',
      '2',
      '3',
    ]);
  });

  test('an id crossing scopes uses the latest scope answer', () async {
    controller = makeController((request) async {
      final bool past = request.queryParameters['scope'] == 'past';
      return jsonResponse(
        _page(<Map<String, dynamic>>[
          _row('crossing', past ? -1 : 1, past ? 'SCHEDULED' : 'CONFIRMED'),
        ]),
      );
    });
    await controller.select(AppointmentListTab.past);
    expect(controller.items(AppointmentListTab.past).single.id, 'crossing');
    await controller.select(AppointmentListTab.upcoming);
    expect(controller.items(AppointmentListTab.past), isEmpty);
    expect(
      controller.items(AppointmentListTab.upcoming).single.status.name,
      'confirmed',
    );
  });

  test('failed refresh retains the visible rows and offers retry', () async {
    final Completer<ResponseBody> pending = Completer<ResponseBody>();
    int calls = 0;
    controller = makeController((request) async {
      calls++;
      if (calls == 1) {
        return jsonResponse(
          _page(<Map<String, dynamic>>[_row('existing', 1, 'CONFIRMED')]),
        );
      }
      return pending.future;
    });
    await controller.load();
    final Future<void> refresh = controller.load(refresh: true);
    expect(controller.loading, isTrue);
    expect(controller.items(AppointmentListTab.upcoming).single.id, 'existing');
    pending.complete(
      jsonResponse(<String, String>{
        'message': 'Máy chủ bận.',
      }, statusCode: 500),
    );
    await refresh;
    expect(controller.items(AppointmentListTab.upcoming).single.id, 'existing');
    expect(controller.error, 'Máy chủ bận.');
  });

  test('failed next page retains rows and retry resumes that page', () async {
    int pageTwoCalls = 0;
    controller = makeController((request) async {
      final int page = int.parse(request.queryParameters['page'] as String);
      if (page == 1) {
        return jsonResponse(
          _page(<Map<String, dynamic>>[_row('existing', 1, 'CONFIRMED')]),
        );
      }
      pageTwoCalls++;
      if (pageTwoCalls == 1) {
        return jsonResponse(<String, String>{
          'message': 'Trang tiếp theo lỗi.',
        }, statusCode: 500);
      }
      return jsonResponse(
        _page(<Map<String, dynamic>>[_row('next', 2, 'CONFIRMED')]),
      );
    });
    await controller.load();
    await controller.loadMore(AppointmentListTab.upcoming);
    expect(controller.items(AppointmentListTab.upcoming).single.id, 'existing');
    expect(controller.loadMoreError, 'Trang tiếp theo lỗi.');
    await controller.retryMore();
    expect(controller.loadMoreError, isNull);
    expect(
      controller.items(AppointmentListTab.upcoming).map((e) => e.id),
      <String>['existing', 'next'],
    );
    expect(pageTwoCalls, 2);
  });
}
