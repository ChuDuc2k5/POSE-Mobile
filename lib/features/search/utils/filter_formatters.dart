String formatFilterRange({
  required double? min,
  required double? max,
  required bool price,
}) {
  if (price) {
    final double largest = (max ?? min ?? 0).abs();
    final String unit;
    final double divisor;
    if (largest >= 1000000000) {
      unit = 'tỷ';
      divisor = 1000000000;
    } else if (largest >= 1000000) {
      unit = 'triệu';
      divisor = 1000000;
    } else if (largest >= 1000) {
      unit = 'nghìn';
      divisor = 1000;
    } else {
      unit = '';
      divisor = 1;
    }
    String amount(double value) {
      final double scaled = value / divisor;
      final String text = scaled == scaled.roundToDouble()
          ? scaled.toStringAsFixed(0)
          : scaled.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
      return text.replaceAll('.', ',');
    }

    String value(double number) =>
        unit.isEmpty ? amount(number) : '${amount(number)} $unit';
    if (min == null) return 'Dưới ${value(max!)}';
    if (max == null) return 'Trên ${value(min)}';
    return '${amount(min)}–${amount(max)}${unit.isEmpty ? '' : ' $unit'}';
  }

  String number(double value) {
    final String text = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
    return text.replaceAll('.', ',');
  }

  if (min == null) return 'Dưới ${number(max!)} m²';
  if (max == null) return 'Trên ${number(min)} m²';
  return '${number(min)}–${number(max)} m²';
}
