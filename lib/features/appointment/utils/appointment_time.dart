DateTime vietnamTime(DateTime utc) => utc.toUtc().add(const Duration(hours: 7));

String appointmentTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';

String appointmentWeekday(DateTime value) {
  const days = <String>[
    'Thứ Hai',
    'Thứ Ba',
    'Thứ Tư',
    'Thứ Năm',
    'Thứ Sáu',
    'Thứ Bảy',
    'Chủ Nhật',
  ];
  return days[value.weekday - 1];
}

String appointmentDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

String advisorInitials(String? name) {
  if (name == null || name.trim().isEmpty) return '?';
  final words = name.trim().split(RegExp(r'\s+'));
  return words.length == 1
      ? words.first.substring(0, 1).toUpperCase()
      : '${words.first[0]}${words.last[0]}'.toUpperCase();
}
