String formatCountdown(Duration remaining) {
  final int totalSeconds = remaining.inSeconds < 0 ? 0 : remaining.inSeconds;
  final int minutes = totalSeconds ~/ 60;
  final int seconds = totalSeconds % 60;
  return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
}
