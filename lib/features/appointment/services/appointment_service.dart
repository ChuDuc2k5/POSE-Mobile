import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/wake_up_retry.dart';
import '../models/appointment_slot.dart';
import '../models/my_appointment.dart';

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

  /// One page of the customer's viewings; `past` lists those already started.
  Future<MyAppointmentPage> mine({
    bool past = false,
    int page = 1,
    void Function()? onWaking,
  }) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get(
        '/customer/appointments',
        query: <String, String>{
          'scope': past ? 'past' : 'upcoming',
          'page': '$page',
        },
      ),
      onWaking: onWaking,
    );
    return MyAppointmentPage.fromJson(response);
  }

  Future<MyAppointment> detail(String id, {void Function()? onWaking}) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/customer/appointments/$id'),
      onWaking: onWaking,
    );
    return _item(response);
  }

  /// Free hours of the advisor who already takes this visit.
  Future<AppointmentSlots> rescheduleSlots(
    String id,
    DateTime date, {
    void Function()? onWaking,
  }) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get(
        '/customer/appointments/$id/slots',
        query: <String, String>{'date': _dateQuery(date)},
      ),
      onWaking: onWaking,
    );
    return AppointmentSlots.fromJson(response);
  }

  /// [from] is the time shown to the customer: the server refuses the move
  /// when an advisor changed it meanwhile.
  Future<MyAppointment> reschedule(
    String id, {
    required String start,
    required DateTime from,
    void Function()? onWaking,
  }) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.post(
        '/customer/appointments/$id/reschedule',
        body: <String, dynamic>{
          'start': start,
          'from': from.toUtc().toIso8601String(),
        },
      ),
      onWaking: onWaking,
    );
    return _item(response);
  }

  /// Sending again replaces the earlier review.
  Future<MyAppointment> review(
    String id, {
    required int rating,
    required String comment,
  }) async {
    final Map<String, dynamic> response = await client.put(
      '/customer/appointments/$id/review',
      body: <String, dynamic>{'rating': rating, 'comment': comment},
    );
    return _item(response);
  }

  static MyAppointment _item(Map<String, dynamic> response) {
    final Object? item = response['item'];
    final MyAppointment? result = item is Map
        ? MyAppointment.fromJson(Map<String, dynamic>.from(item))
        : null;
    if (result == null) {
      throw const ApiException(
        kind: ApiFailureKind.malformed,
        message: 'Không đọc được lịch hẹn. Vui lòng thử lại.',
      );
    }
    return result;
  }

  Future<void> cancel(String id, {String reason = ''}) async {
    await client.post(
      '/customer/appointments/$id/cancel',
      body: <String, dynamic>{'reason': reason},
    );
  }

  static String _dateQuery(DateTime date) {
    final DateTime value = date.toUtc();
    return '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
  }
}
