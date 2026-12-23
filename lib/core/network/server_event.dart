import 'dart:async';
import 'dart:convert';

import 'api_exception.dart';

class ServerEvent {
  const ServerEvent({required this.type, required this.data});

  final String type;
  final Map<String, dynamic> data;
}

Stream<ServerEvent> parseServerEvents(Stream<List<int>> bytes) async* {
  final StringBuffer buffer = StringBuffer();
  String? eventType;
  final StringBuffer data = StringBuffer();

  void addLine(String line) {
    if (line.endsWith('\r')) {
      line = line.substring(0, line.length - 1);
    }
    if (line.isEmpty) {
      return;
    }
    if (line.startsWith(':')) {
      return;
    }
    final int separator = line.indexOf(':');
    final String field = separator < 0 ? line : line.substring(0, separator);
    String value = separator < 0 ? '' : line.substring(separator + 1);
    if (value.startsWith(' ')) {
      value = value.substring(1);
    }
    if (field == 'event') {
      eventType = value;
    } else if (field == 'data') {
      if (data.isNotEmpty) data.write('\n');
      data.write(value);
    }
  }

  ServerEvent? finishEvent() {
    if (data.isEmpty) {
      eventType = null;
      return null;
    }
    final String raw = data.toString();
    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) throw const FormatException();
      final ServerEvent event = ServerEvent(
        type: eventType ?? 'message',
        data: Map<String, dynamic>.from(decoded),
      );
      eventType = null;
      data.clear();
      return event;
    } on FormatException {
      throw const ApiException(
        kind: ApiFailureKind.malformed,
        message: 'Dữ liệu từ máy chủ không hợp lệ.',
      );
    }
  }

  await for (final String chunk in utf8.decoder.bind(bytes)) {
    buffer.write(chunk);
    final String current = buffer.toString();
    final List<String> lines = current.split('\n');
    buffer
      ..clear()
      ..write(lines.removeLast());
    for (final String line in lines) {
      if (line.endsWith('\r')) {
        final String normalized = line.substring(0, line.length - 1);
        if (normalized.isEmpty) {
          final ServerEvent? event = finishEvent();
          if (event != null) yield event;
        } else {
          addLine(normalized);
        }
      } else if (line.isEmpty) {
        final ServerEvent? event = finishEvent();
        if (event != null) yield event;
      } else {
        addLine(line);
      }
    }
  }
  final String tail = buffer.toString();
  if (tail.isNotEmpty) addLine(tail);
  final ServerEvent? event = finishEvent();
  if (event != null) yield event;
}
