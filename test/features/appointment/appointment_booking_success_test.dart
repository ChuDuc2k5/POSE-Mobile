import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pose_mobile/features/appointment/models/appointment_slot.dart';
import 'package:pose_mobile/features/appointment/views/my_appointments_view.dart';
import 'package:pose_mobile/features/appointment/views/widgets/booking_success.dart';

import '../../support/test_doubles.dart';
import 'appointment_fixture.dart';

void main() {
  testWidgets('booking success closes the sheet and opens the list', (
    tester,
  ) async {
    final AppointmentFixture fixture = AppointmentFixture((request) async {
      expect(request.path, '/customer/appointments');
      return jsonResponse(appointmentPage(<Map<String, dynamic>>[]));
    });
    addTearDown(fixture.dispose);
    await fixture.pump(tester);
    final BuildContext context = tester.element(
      find.byType(MyAppointmentsView),
    );
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => BookingSuccess(
        day: appointmentNow,
        slot: AppointmentSlot(
          start: appointmentNow,
          end: appointmentNow.add(const Duration(hours: 1)),
          startIso: appointmentNow.toIso8601String(),
          endIso: appointmentNow
              .add(const Duration(hours: 1))
              .toIso8601String(),
          available: true,
        ),
        onDone: () {},
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Xem lịch hẹn của tôi'));
    await tester.tap(find.text('Xem lịch hẹn của tôi'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingSuccess), findsNothing);
    expect(find.byType(MyAppointmentsView), findsOneWidget);
    expect(
      fixture.adapter.requests.where(
        (request) => request.path == '/customer/appointments',
      ),
      hasLength(2),
    );
  });
}
