String formatPhone(String phone) {
  final String value = phone.trim();
  if (value.isEmpty) return '';
  if (!value.startsWith('+84')) return value;
  final String digits = value.substring(3).replaceAll(RegExp(r'\D'), '');
  if (digits.isEmpty) return '+84';
  final List<String> groups = <String>[];
  for (int end = digits.length; end > 0; end -= 3) {
    final int start = end - 3 < 0 ? 0 : end - 3;
    groups.add(digits.substring(start, end));
  }
  return '+84 ${groups.reversed.join(' ')}';
}
