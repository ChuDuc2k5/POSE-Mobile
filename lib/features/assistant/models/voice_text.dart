String cleanVoiceText(String text) {
  return text
      .replaceAll(RegExp(r'\[[0-9]+\]'), '')
      .replaceAll(RegExp(r'[*_`~]'), '')
      .replaceAll(RegExp(r'^\s*#+\s*', multiLine: true), '')
      .replaceAll(RegExp(r'^\s*[-•]\s*', multiLine: true), '')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r'\s*\r?\n\s*'), '\n')
      .replaceAllMapped(RegExp(r'\s+([,.!?;:])'), (Match match) => match[1]!)
      .trim();
}

List<String> splitVoiceSentences(String text) {
  final String clean = cleanVoiceText(text);
  if (clean.isEmpty) return const <String>[];
  return clean
      .split(RegExp(r'(?<=[.!?…])\s+|\r?\n+'))
      .map((String item) => item.trim())
      .where((String item) => item.isNotEmpty)
      .toList(growable: false);
}

List<String> spokenVoiceSentences(String text) {
  return splitVoiceSentences(text).take(3).toList(growable: false);
}
