/// Null when the number cannot be dialled.
Uri? advisorPhoneUri(String? phone) {
  final String digits = (phone ?? '').replaceAll(RegExp(r'[\s().-]'), '');
  return RegExp(r'^\+?\d{8,15}$').hasMatch(digits)
      ? Uri(scheme: 'tel', path: digits)
      : null;
}
