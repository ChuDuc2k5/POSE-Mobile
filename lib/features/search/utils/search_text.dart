class SearchTextSegment {
  const SearchTextSegment(this.text, {this.highlighted = false});

  final String text;
  final bool highlighted;
}

String foldSearchText(String value) {
  const Map<String, String> replacements = <String, String>{
    'á': 'a',
    'à': 'a',
    'ả': 'a',
    'ã': 'a',
    'ạ': 'a',
    'ă': 'a',
    'ắ': 'a',
    'ằ': 'a',
    'ẳ': 'a',
    'ẵ': 'a',
    'ặ': 'a',
    'â': 'a',
    'ấ': 'a',
    'ầ': 'a',
    'ẩ': 'a',
    'ẫ': 'a',
    'ậ': 'a',
    'đ': 'd',
    'é': 'e',
    'è': 'e',
    'ẻ': 'e',
    'ẽ': 'e',
    'ẹ': 'e',
    'ê': 'e',
    'ế': 'e',
    'ề': 'e',
    'ể': 'e',
    'ễ': 'e',
    'ệ': 'e',
    'í': 'i',
    'ì': 'i',
    'ỉ': 'i',
    'ĩ': 'i',
    'ị': 'i',
    'ó': 'o',
    'ò': 'o',
    'ỏ': 'o',
    'õ': 'o',
    'ọ': 'o',
    'ô': 'o',
    'ố': 'o',
    'ồ': 'o',
    'ổ': 'o',
    'ỗ': 'o',
    'ộ': 'o',
    'ơ': 'o',
    'ớ': 'o',
    'ờ': 'o',
    'ở': 'o',
    'ỡ': 'o',
    'ợ': 'o',
    'ú': 'u',
    'ù': 'u',
    'ủ': 'u',
    'ũ': 'u',
    'ụ': 'u',
    'ư': 'u',
    'ứ': 'u',
    'ừ': 'u',
    'ử': 'u',
    'ữ': 'u',
    'ự': 'u',
    'ý': 'y',
    'ỳ': 'y',
    'ỷ': 'y',
    'ỹ': 'y',
    'ỵ': 'y',
  };
  final String lower = value.toLowerCase();
  final StringBuffer result = StringBuffer();
  for (final int rune in lower.runes) {
    final String character = String.fromCharCode(rune);
    result.write(replacements[character] ?? character);
  }
  return result.toString();
}

List<SearchTextSegment> highlightSearchText(String value, String query) {
  final String foldedQuery = foldSearchText(query.trim());
  if (foldedQuery.isEmpty) {
    return <SearchTextSegment>[SearchTextSegment(value)];
  }
  final String foldedValue = foldSearchText(value);
  final int matchStart = foldedValue.indexOf(foldedQuery);
  if (matchStart < 0) {
    return <SearchTextSegment>[SearchTextSegment(value)];
  }

  final List<int> offsets = <int>[0];
  int offset = 0;
  for (final int rune in value.runes) {
    offset += String.fromCharCode(rune).length;
    offsets.add(offset);
  }
  final int start = _foldedOffsetToOriginal(offsets, value, matchStart);
  final int end = _foldedOffsetToOriginal(
    offsets,
    value,
    matchStart + foldedQuery.length,
  );
  return <SearchTextSegment>[
    if (start > 0) SearchTextSegment(value.substring(0, start)),
    SearchTextSegment(value.substring(start, end), highlighted: true),
    if (end < value.length) SearchTextSegment(value.substring(end)),
  ];
}

int _foldedOffsetToOriginal(List<int> offsets, String value, int target) {
  int foldedOffset = 0;
  int runeIndex = 0;
  for (final int rune in value.runes) {
    if (foldedOffset >= target) return offsets[runeIndex];
    foldedOffset += foldSearchText(String.fromCharCode(rune)).length;
    runeIndex++;
    if (foldedOffset >= target) return offsets[runeIndex];
  }
  return value.length;
}
