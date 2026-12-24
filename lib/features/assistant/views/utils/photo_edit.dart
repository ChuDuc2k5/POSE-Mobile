class PhotoEditException implements Exception {
  const PhotoEditException(this.message);

  final String message;

  @override
  String toString() => message;
}

num? parsePhotoPrice(String value) {
  final String input = _clean(value).replaceAll(RegExp(r'/\s*thang$'), '');
  if (input.isEmpty) return null;
  num? result;
  final Match? billion = RegExp(
    r'^(\d+(?:[,.]\d+)?)\s*ty(?:\s+(\d+(?:[,.]\d+)?)(?:\s*(trieu))?)?$',
  ).firstMatch(input);
  if (billion != null) {
    if (_ambiguousBillionNumber(billion.group(1)!)) {
      throw const PhotoEditException('Bạn ghi rõ số tỷ, ví dụ 6,1 tỷ.');
    }
    final String? remainder = billion.group(2);
    if (remainder == null) {
      result = _decimal(billion.group(1)!) * 1000000000;
    } else {
      final bool explicitMillion = billion.group(3) != null;
      if (!explicitMillion && !_validBillionRemainder(remainder)) {
        throw const PhotoEditException(
          'Bạn ghi rõ phần triệu, ví dụ 4 tỷ 850.',
        );
      }
      result =
          _decimal(billion.group(1)!) * 1000000000 +
          _decimal(remainder) * 1000000;
    }
  } else {
    final Match? million = RegExp(r'^(\d+(?:[,.]\d+)?)\s*(?:trieu|tr)$')
        .firstMatch(input);
    if (million != null) {
      result = _decimal(million.group(1)!) * 1000000;
    } else if (_hasCurrencyUnit(input)) {
      result = _groupedInteger(
        input.replaceFirst(RegExp(_currencyUnit), '').trim(),
      );
    } else {
      result = _groupedInteger(input);
      if (result == null || result < 100000) {
        throw const PhotoEditException('Bạn ghi kèm đơn vị, ví dụ 5,2 tỷ.');
      }
    }
  }
  if (result == null || result <= 0 || result > 1000000000000000) {
    throw const PhotoEditException('Giá không hợp lệ.');
  }
  return result;
}

num? parsePhotoArea(String value) {
  final String input = _clean(value).replaceAll(RegExp(r'm2|m²'), '').trim();
  if (input.isEmpty) return null;
  final num? result = _areaNumber(input.replaceAll(' ', ''));
  if (result == null || result <= 0 || result > 1000000) {
    throw const PhotoEditException('Diện tích không hợp lệ.');
  }
  return result;
}

int? parsePhotoBedrooms(String value) {
  final String input = _clean(value).replaceAll(RegExp(r'\s*pn$'), '').trim();
  if (input.isEmpty) return null;
  final int? result = int.tryParse(input);
  if (result == null || result < 1 || result > 100) {
    throw const PhotoEditException('Số phòng ngủ không hợp lệ.');
  }
  return result;
}

String? parsePhotoLocation(String value) => _limitedText(value, 300, 'Khu vực');

String? parsePhotoLegal(String value) => _limitedText(value, 240, 'Pháp lý');

String? _limitedText(String value, int limit, String label) {
  final String result = value.trim();
  if (result.isEmpty) return null;
  if (result.length > limit) {
    throw PhotoEditException('$label tối đa $limit ký tự.');
  }
  return result;
}

String _clean(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll('tỷ', 'ty')
    .replaceAll('tỉ', 'ty')
    .replaceAll('triệu', 'trieu')
    .replaceAll('tháng', 'thang')
    .replaceAll('vnđ', 'vnd');

const String _currencyUnit = r'(?:đồng|vnd|đ|₫)';

bool _hasCurrencyUnit(String input) =>
    RegExp('$_currencyUnit\$').hasMatch(input);

bool _validBillionRemainder(String value) {
  final String compact = value.replaceAll(RegExp(r'\s+'), '');
  return RegExp(r'^\d{3}$').hasMatch(compact);
}

bool _ambiguousBillionNumber(String value) =>
    RegExp(r'^\d{1,3}\.\d{3}$').hasMatch(value);

num _decimal(String value) {
  final String compact = value.replaceAll(' ', '');
  final bool commaDecimal = compact.contains(',');
  final bool dottedDecimal =
      compact.contains('.') &&
      compact.lastIndexOf('.') == compact.indexOf('.') &&
      compact.length - compact.indexOf('.') - 1 != 3;
  final String normalized = commaDecimal
      ? compact.replaceAll('.', '').replaceAll(',', '.')
      : dottedDecimal
      ? compact
      : compact.replaceAll('.', '');
  final num? result = num.tryParse(normalized);
  if (result == null) {
    throw const PhotoEditException('Giá không hợp lệ.');
  }
  return result;
}

num? _groupedInteger(String value) {
  final String compact = value.replaceAll(RegExp(r'\s+'), '');
  if (compact.isEmpty) return null;
  if (compact.contains(',') ||
      (compact.contains('.') &&
          !RegExp(r'^\d{1,3}(?:\.\d{3})+$').hasMatch(compact))) {
    return null;
  }
  return int.tryParse(compact.replaceAll('.', ''));
}

num? _areaNumber(String value) {
  if (RegExp(r'^\d{1,3}(?:\.\d{3})+$').hasMatch(value)) {
    return num.tryParse(value.replaceAll('.', ''));
  }
  final String normalized = value.contains(',')
      ? value.replaceAll('.', '').replaceAll(',', '.')
      : value;
  return num.tryParse(normalized);
}
