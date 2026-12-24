import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/router/app_routes.dart';
import 'package:pose_mobile/features/appointment/services/appointment_service.dart';
import 'package:pose_mobile/features/appointment/views/appointment_detail_view.dart';
import 'package:pose_mobile/features/appointment/views/my_appointments_view.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/property/views/widgets/property_image.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../../support/test_doubles.dart';

final DateTime appointmentNow = DateTime.utc(2026, 12, 22, 18);

Map<String, dynamic> appointmentRow({
  String id = 'appointment-1',
  int hours = 2,
  String status = 'CONFIRMED',
  String? propertyId,
  String? propertyName = 'Căn Aurora',
  String? advisor = 'Trần Hoàng',
  String? end,
  String? notes,
  String? cancelReason,
}) => <String, dynamic>{
  'id': id,
  'starts_at': appointmentNow.add(Duration(hours: hours)).toIso8601String(),
  'ends_at': end,
  'status': status,
  'sales_name': advisor,
  'property': propertyId == null && propertyName == null
      ? null
      : <String, dynamic>{
          'id': propertyId,
          'name': propertyName,
          'thumbnail_id': null,
        },
  'notes': notes,
  'cancel_reason': cancelReason,
};

Map<String, dynamic> appointmentPage(List<Map<String, dynamic>> rows) =>
    <String, dynamic>{'items': rows, 'pageSize': 50};

class AppointmentFixture {
  AppointmentFixture(this.handler) {
    final Dio dio = Dio()
      ..httpClientAdapter = adapter = FakeHttpAdapter(handler);
    final ApiClient api = ApiClient(dio, const AppConfig());
    appointments = AppointmentService(api);
    properties = PropertyService(api);
    router = GoRouter(
      initialLocation: '/appointments',
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutePaths.account,
          builder: (_, _) => const Scaffold(body: Text('Tài khoản')),
        ),
        GoRoute(
          path: '/appointments',
          builder: (_, _) => MyAppointmentsView(clock: () => appointmentNow),
        ),
        GoRoute(
          path: '/appointments/:id',
          builder: (_, state) => AppointmentDetailView(
            id: state.pathParameters['id']!,
            clock: () => appointmentNow,
          ),
        ),
      ],
    );
  }

  final Future<ResponseBody> Function(RequestOptions request) handler;
  late final FakeHttpAdapter adapter;
  late final AppointmentService appointments;
  late final PropertyService properties;
  late final GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: <SingleChildWidget>[
          Provider<AppointmentService>.value(value: appointments),
          Provider<PropertyService>.value(value: properties),
        ],
        child: PropertyImageScope(
          builder: (_, _, _) => const ColoredBox(color: Colors.grey),
          child: MaterialApp.router(routerConfig: router),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void dispose() => router.dispose();
}
