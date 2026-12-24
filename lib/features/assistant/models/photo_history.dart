class ParsedPhotoMessage {
  const ParsedPhotoMessage({required this.text, required this.photoCount});

  final String text;
  final int photoCount;
}

ParsedPhotoMessage parseStoredPhotoMessage(String value) {
  final RegExp photoMarker = RegExp(r'\[Ảnh\s+\d+\s*:', unicode: true);
  final Iterable<Match> markers = photoMarker.allMatches(value);
  final int count = markers.length;
  if (count == 0) return ParsedPhotoMessage(text: value, photoCount: 0);
  final String first = value.substring(0, markers.first.start).trimRight();
  return ParsedPhotoMessage(
    text: first == 'Đọc ảnh bất động sản' ? '' : first,
    photoCount: count,
  );
}
