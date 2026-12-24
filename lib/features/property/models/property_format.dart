import 'property.dart';

String priceLabel(Property property) {
  final double? price = property.price;
  if (price == null || price <= 0) {
    return 'Liên hệ';
  }
  final bool month = property.pricePeriod == 'Month';
  final String value;
  if (property.currency != 'VND') {
    value = '${_grouped(price)} ${property.currency}';
  } else if (price >= 1e9 || _rounded(price / 1e6, 2) >= 1000) {
    value = '${_decimal(price / 1e9, 2)} tỷ';
  } else if (price >= 1e6) {
    value = '${_decimal(price / 1e6, 2)} triệu';
  } else {
    value = '${_grouped(price)} ₫';
  }
  return month ? '$value/tháng' : value;
}

String? unitPriceLabel(Property property) {
  if (property.transactionType != TransactionType.sale ||
      property.currency != 'VND' ||
      property.area == null ||
      property.area! <= 0 ||
      property.price == null ||
      property.price! < 1e8) {
    return null;
  }
  final double value = property.price! / property.area! / 1e6;
  return '~ ${_decimal(value, value >= 10 ? 0 : 1)} tr/m²';
}

String? areaLabel(double? area) {
  return area == null || area <= 0 ? null : '${_decimal(area, 1)} m²';
}

String? bedroomsLabel(int? bedrooms) {
  return bedrooms == null || bedrooms <= 0 ? null : '$bedrooms PN';
}

String formatPhotoPrice(num value, {String? transactionType}) {
  final double price = value.toDouble();
  final String result;
  if (price >= 1e9) {
    result = '${_decimal(price / 1e9, 2)} tỷ';
  } else if (price >= 1e6) {
    result = '${_decimal(price / 1e6, 1)} triệu';
  } else {
    result = '${_grouped(price)} ₫';
  }
  return transactionType?.toLowerCase() == 'rent' ? '$result/tháng' : result;
}

String formatPhotoArea(num value) => '${_decimal(value.toDouble(), 1)} m²';

String formatPhotoUnitPrice(num value) {
  final double millions = value.toDouble() / 1e6;
  return '${_decimal(millions, 1)} tr/m²';
}

String groupedPhotoNumber(num value) => _grouped(value.toDouble());

String _decimal(double value, int places) {
  final double rounded = _rounded(value, places);
  final String raw = rounded.toStringAsFixed(places);
  String trimmed = raw.replaceFirst(RegExp(r'\.0+$'), '');
  trimmed = trimmed.replaceFirstMapped(
    RegExp(r'(\.\d*?)0+$'),
    (Match match) => match.group(1)!,
  );
  return trimmed.replaceAll('.', ',');
}

double _rounded(double value, int places) {
  final double factor = places == 1 ? 10 : 100;
  return (value * factor).roundToDouble() / factor;
}

String _grouped(double value) {
  final String whole = value.round().toString();
  final StringBuffer result = StringBuffer();
  for (int i = 0; i < whole.length; i++) {
    if (i > 0 && (whole.length - i) % 3 == 0) {
      result.write('.');
    }
    result.write(whole[i]);
  }
  return result.toString();
}
