import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/network/api_exception.dart';
import 'package:pose_mobile/core/network/server_event.dart';

void main() {
  test('parses split chunks, CRLF, comments, and a final event', () async {
    final List<int> vietnamese = utf8.encode('đ');
    final List<List<int>> chunks = <List<int>>[
      utf8.encode('event: one\r\ndata: {"text":"'),
      <int>[...vietnamese.sublist(0, 1)],
      <int>[vietnamese[1], ...utf8.encode('"}\r\n\r\n: keepalive\n')],
      utf8.encode('event: empty\ndata:\n\n'),
      utf8.encode('event: two\ndata: {"value":2}'),
    ];

    final List<ServerEvent> events = await parseServerEvents(
      Stream<List<int>>.fromIterable(chunks),
    ).toList();

    expect(events, hasLength(2));
    expect(events[0].type, 'one');
    expect(events[0].data['text'], 'đ');
    expect(events[1].type, 'two');
    expect(events[1].data['value'], 2);
  });

  test('malformed JSON emits one malformed exception', () async {
    final Stream<ServerEvent> stream = parseServerEvents(
      Stream<List<int>>.value(utf8.encode('data: {bad}\n\n')),
    );

    await expectLater(
      stream.toList(),
      throwsA(
        isA<ApiException>().having(
          (ApiException error) => error.kind,
          'kind',
          ApiFailureKind.malformed,
        ),
      ),
    );
  });
}
