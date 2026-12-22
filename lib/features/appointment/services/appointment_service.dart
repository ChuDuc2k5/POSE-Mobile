import '../../../core/network/api_client.dart';
import '../../../core/network/wake_up_retry.dart';
import '../models/appointment_slot.dart';

class AppointmentService {
  AppointmentService(this.client);

  final ApiClient client;

  Future<AppointmentSlots> slots(
    String propertyId,
    DateTime date, {
    String? start,
    void Function()? onWaking,
  }) async {
    final Map<String, String> query = <String, String>{
      'property_id': propertyId,
      'date': _dateQuery(date),
      // ignore: use_null_aware_elements
      if (start != null) 'start': start,
    };
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/mobile/appointments/slots', query: query),
      onWaking: onWaking,
    );
    return AppointmentSlots.fromJson(response);
  }

  /// Returns the name of the advisor who takes the visit, when known.
  Future<String?> createBooking(
    Map<String, dynamic> body, {
    void Function()? onWaking,
  }) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.post('/ai/appointments', body: body),
      onWaking: onWaking,
    );
    final Object? name = response['sales_name'];
    return name is String && name.trim().isNotEmpty ? name.trim() : null;
  }

  static String _dateQuery(DateTime date) {
    final DateTime value = date.toUtc();
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }
}
