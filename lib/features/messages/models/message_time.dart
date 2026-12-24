import '../../appointment/utils/appointment_time.dart';

bool sameVietnamDay(DateTime a, DateTime b) {
  final DateTime left = vietnamTime(a);
  final DateTime right = vietnamTime(b);
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}

String messageClock(DateTime value) {
  final DateTime local = vietnamTime(value);
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String conversationTime(DateTime? value, DateTime now) {
  if (value == null) return '';
  if (sameVietnamDay(value, now)) return messageClock(value);
  if (sameVietnamDay(value, now.subtract(const Duration(days: 1)))) {
    return 'Hôm qua';
  }
  final DateTime local = vietnamTime(value);
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}';
}

String daySeparator(DateTime value, DateTime now) {
  if (sameVietnamDay(value, now)) return 'HÔM NAY';
  if (sameVietnamDay(value, now.subtract(const Duration(days: 1)))) {
    return 'HÔM QUA';
  }
  final DateTime local = vietnamTime(value);
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}
