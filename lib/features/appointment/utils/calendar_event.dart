import '../models/my_appointment.dart';

/// The viewing as an entry for the phone's calendar.
class CalendarEvent {
  const CalendarEvent({
    required this.title,
    required this.start,
    required this.end,
    this.location = '',
    this.notes = '',
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final String location;
  final String notes;

  factory CalendarEvent.of(MyAppointment item, {String location = ''}) {
    final DateTime start = item.startsAt.toUtc();
    final DateTime? end = item.endsAt?.toUtc();
    return CalendarEvent(
      title: 'Xem nhà: ${item.propertyName ?? 'lịch hẹn TERAVA'}',
      start: start,
      end: end != null && end.isAfter(start)
          ? end
          : start.add(const Duration(hours: 1)),
      location: location,
      notes: item.advisorName == null
          ? 'Lịch hẹn đặt trên TERAVA.'
          : 'Chuyên viên: ${item.advisorName}. Lịch hẹn đặt trên TERAVA.',
    );
  }

  /// Opens the same entry on the web when the phone has no calendar app.
  Uri get webUri => Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': '${_stamp(start)}/${_stamp(end)}',
    if (location.isNotEmpty) 'location': location,
    'details': notes,
  });

  static String _stamp(DateTime time) =>
      '${time.toIso8601String().substring(0, 19).replaceAll(RegExp('[-:]'), '')}Z';
}
