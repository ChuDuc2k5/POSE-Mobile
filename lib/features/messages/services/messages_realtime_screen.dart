part of 'messages_realtime.dart';

class _Screen {
  _Screen(this.reload, this.conversationId);
  final Future<void> Function() reload;
  final String? conversationId;
  bool visible = true;

  /// Whether it was on screen at the last check, to reload it when it returns.
  bool shown = false;
}
