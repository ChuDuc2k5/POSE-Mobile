String notificationRelativeTime(DateTime createdAt, DateTime now) {
  final DateTime created = createdAt.toLocal();
  final DateTime current = now.toLocal();
  final Duration difference = current.difference(created);
  if (difference.inMinutes < 1) return 'Vừa xong';
  if (_sameDay(created, current)) {
    if (difference.inHours < 1) return '${difference.inMinutes} phút trước';
    return '${difference.inHours} giờ trước';
  }
  final DateTime yesterday = DateTime(
    current.year,
    current.month,
    current.day - 1,
  );
  if (_sameDay(created, yesterday)) return 'Hôm qua';
  final String day = _twoDigits(created.day);
  final String month = _twoDigits(created.month);
  if (created.year == current.year) return '$day/$month';
  return '$day/$month/${created.year}';
}

String notificationFullDate(DateTime value) {
  final DateTime local = value.toLocal();
  return '${_twoDigits(local.day)}/${_twoDigits(local.month)}/${local.year} '
      '${_twoDigits(local.hour)}:${_twoDigits(local.minute)}';
}

bool notificationIsToday(DateTime createdAt, DateTime now) {
  return _sameDay(createdAt.toLocal(), now.toLocal());
}

String _twoDigits(int value) => value.toString().padLeft(2, '0');

bool _sameDay(DateTime left, DateTime right) {
  return left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;
}
