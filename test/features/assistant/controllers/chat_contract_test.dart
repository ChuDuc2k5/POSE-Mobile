import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/storage/secure_store.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';

import '../../../support/test_doubles.dart';

/// Contract with the TERAVA server. The shapes below are the ones the server
/// really sends, so these cases describe the app's side of the agreement.
typedef Reply = FutureOr<ResponseBody> Function(RequestOptions options);

Map<String, dynamic> listing(String id, {int? number}) => <String, dynamic>{
  'id': id,
  'code': 'CODE-$id',
  'name': 'Căn $id',
  'location': 'Quận 7',
  'price': 3000000000,
  'availability': 'Available',
  'transaction_type': 'Sale',
  'number': ?number,
};

Map<String, dynamic> answer(
  String reply, {
  Map<String, dynamic> more = const <String, dynamic>{},
}) => <String, dynamic>{
  'session': <String, dynamic>{'id': 's1'},
  'reply': reply,
  'sources': <dynamic>[],
  'related': <dynamic>[],
  'pending_actions': <dynamic>[],
  'action': null,
  ...more,
};

ResponseBody events(List<(String, Object)> items) => ResponseBody.fromString(
  items
      .map(
        ((String, Object) e) => 'event: ${e.$1}\ndata: ${jsonEncode(e.$2)}\n\n',
      )
      .join(),
  200,
  headers: <String, List<String>>{
    Headers.contentTypeHeader: <String>['text/event-stream; charset=utf-8'],
  },
);

class Bench {
  Bench(this.replies) {
    adapter = FakeHttpAdapter((RequestOptions options) async {
      final Reply reply = replies.length > 1
          ? replies.removeAt(0)
          : replies.first;
      return reply(options);
    });
    final Dio dio = Dio()..httpClientAdapter = adapter;
    service = AssistantService(ApiClient(dio, const AppConfig()));
    chat = ChatController(
      service,
      instantResponses: true,
      onHistoryChanged: () => historyChanges++,
      onFavoriteSaved: savedIds.addAll,
      onSessionGone: gone.add,
    );
    addTearDown(chat.dispose);
  }

  final List<Reply> replies;
  late final FakeHttpAdapter adapter;
  late final AssistantService service;
  late final ChatController chat;
  int historyChanges = 0;
  final List<String> savedIds = <String>[];
  final List<String> gone = <String>[];

  Map<String, dynamic> body(int index) =>
      Map<String, dynamic>.from(adapter.requests[index].data as Map);
  List<String> history(int index) => (body(index)['history'] as List)
      .map((dynamic turn) => (turn as Map)['content'] as String)
      .toList();
  ChatMessage get last => chat.messages.last;
}

Reply ok(Object value) =>
    (_) => jsonResponse(value);
Reply status(int code, [String? name]) =>
    (_) => jsonResponse(<String, dynamic>{
      'message': 'Lỗi $code',
      'code': ?name,
    }, statusCode: code);
Reply network(DioExceptionType type) =>
    (RequestOptions options) =>
        throw DioException(requestOptions: options, type: type);

void main() {
  group('request', () {
    test('history is oldest first and leaves out the sent message', () async {
      final Bench b = Bench(<Reply>[
        ok(answer('Đáp 1')),
        ok(answer('Đáp 2')),
        ok(answer('Đáp 3')),
      ]);
      await b.chat.send('Hỏi 1');
      await b.chat.send('Hỏi 2');
      await b.chat.send('Hỏi 3');
      expect(b.history(0), isEmpty);
      expect(b.history(1), <String>['Hỏi 1', 'Đáp 1']);
      expect(b.history(2), <String>['Hỏi 1', 'Đáp 1', 'Hỏi 2', 'Đáp 2']);
      expect(b.body(2)['message'], 'Hỏi 3');
      expect(b.body(2)['session_id'], 's1');
      expect(b.body(0).containsKey('session_id'), isFalse);
      expect(b.body(0)['store_transcript'], isTrue);
    });

    test('history keeps the ten latest turns', () async {
      final Bench b = Bench(<Reply>[ok(answer('Đáp'))]);
      for (int i = 0; i < 7; i++) {
        await b.chat.send('Hỏi $i');
      }
      expect(b.history(6), hasLength(10));
      expect(b.history(6).first, 'Hỏi 1');
      expect(b.history(6)[8], 'Hỏi 5');
    });

    test('the same question asked twice stays in the history once', () async {
      final Bench b = Bench(<Reply>[ok(answer('Đáp'))]);
      await b.chat.send('Còn không?');
      await b.chat.send('Còn không?');
      expect(b.history(1), <String>['Còn không?', 'Đáp']);
    });

    test(
      'cards of the last answer are sent, related ones as fallback',
      () async {
        final Bench b = Bench(<Reply>[
          ok(
            answer(
              'A',
              more: <String, dynamic>{
                'sources': <dynamic>[listing('p1', number: 1)],
                'related': <dynamic>[listing('p9')],
              },
            ),
          ),
          ok(
            answer(
              'B',
              more: <String, dynamic>{
                'related': <dynamic>[listing('p2')],
              },
            ),
          ),
          ok(answer('C')),
        ]);
        await b.chat.send('1');
        await b.chat.send('2');
        await b.chat.send('3');
        final List<dynamic> turns = b.body(2)['history'] as List<dynamic>;
        expect(((turns[1] as Map)['sources'] as List).single['id'], 'p1');
        expect(((turns[3] as Map)['sources'] as List).single['id'], 'p2');
        for (final dynamic turn in turns) {
          expect(
            (turn as Map).keys.toSet().difference(<String>{
              'role',
              'content',
              'sources',
            }),
            isEmpty,
          );
        }
      },
    );

    test('criteria survive an answer without them', () async {
      final Bench b = Bench(<Reply>[
        ok(
          answer(
            'A',
            more: <String, dynamic>{
              'criteria': <String, dynamic>{'location': 'Quận 7'},
            },
          ),
        ),
        ok(answer('B')),
        ok(answer('C')),
      ]);
      await b.chat.send('1');
      await b.chat.send('2');
      await b.chat.send('3');
      expect(b.body(2)['criteria'], <String, dynamic>{'location': 'Quận 7'});
    });
  });

  group('retry', () {
    test('502 is sent once more, with one question on screen', () async {
      final Bench b = Bench(<Reply>[status(502), ok(answer('Đáp'))]);
      await b.chat.send('Hỏi');
      expect(b.adapter.requests, hasLength(2));
      expect(b.chat.messages, hasLength(2));
      expect(b.last.text, 'Đáp');
    });

    test('503 twice fails and leaves no spinner', () async {
      final Bench b = Bench(<Reply>[status(503), status(503)]);
      await b.chat.send('Hỏi');
      expect(b.adapter.requests, hasLength(2));
      expect(b.last.status, ChatStatus.failed);
      expect(b.chat.busy, isFalse);
      expect(b.chat.waking, isFalse);
      expect(b.chat.error, isNotEmpty);
      expect(b.chat.offline, isFalse);
    });

    for (final DioExceptionType type in <DioExceptionType>[
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    ]) {
      test('$type is never repeated without the user', () async {
        final Bench b = Bench(<Reply>[network(type), ok(answer('Đáp'))]);
        await b.chat.send('Hỏi');
        expect(b.adapter.requests, hasLength(1));
        expect(b.last.status, ChatStatus.failed);
        await b.chat.retry();
        expect(b.adapter.requests, hasLength(2));
        expect(b.history(1), isEmpty);
        expect(b.chat.messages, hasLength(2));
        expect(b.last.text, 'Đáp');
        expect(b.chat.error, isNull);
      });
    }

    test('conflict starts a new session once', () async {
      final Bench b = Bench(<Reply>[
        ok(answer('A')),
        status(409, 'SESSION_CONFLICT'),
        ok(
          answer(
            'B',
            more: <String, dynamic>{
              'session': <String, dynamic>{'id': 's2'},
            },
          ),
        ),
      ]);
      await b.chat.send('1');
      await b.chat.send('2');
      expect(b.body(2).containsKey('session_id'), isFalse);
      expect(b.history(2), <String>['1', 'A']);
      expect(b.chat.sessionId, 's2');
      expect(b.historyChanges, 2);
    });

    test('a conflict that stays ends as an error', () async {
      final Bench b = Bench(<Reply>[status(409, 'SESSION_CONFLICT')]);
      await b.chat.send('1');
      expect(b.adapter.requests, hasLength(2));
      expect(b.last.status, ChatStatus.failed);
    });

    test('400 is not repeated and shows the server message', () async {
      final Bench b = Bench(<Reply>[status(400, 'INVALID_INPUT')]);
      await b.chat.send('1');
      expect(b.adapter.requests, hasLength(1));
      expect(b.chat.error, 'Lỗi 400');
      expect(b.chat.offline, isFalse);
    });
  });

  group('answer', () {
    final Map<String, dynamic> booking = <String, dynamic>{
      'type': 'booking_form',
      'property': listing('p1'),
    };
    final Map<String, dynamic> pending = <String, dynamic>{
      'id': 'a1',
      'tool': 'save_favorite',
      'summary_vi': 'Lưu CODE-p1 vào yêu thích',
      'status': 'Pending',
      'expires_at': '2099-01-01T00:00:00Z',
    };
    final Map<String, dynamic> clarify = <String, dynamic>{
      'needed': true,
      'question': 'Tầm giá?',
      'options': <String>['Dưới 3 tỷ'],
    };

    Future<ChatMessage> json() async {
      final Bench b = Bench(<Reply>[
        ok(
          answer(
            'Chào **bạn**',
            more: <String, dynamic>{
              'sources': <dynamic>[listing('p1', number: 1)],
              'related': <dynamic>[listing('p2')],
              'pending_actions': <dynamic>[pending],
              'action': booking,
              'clarify': clarify,
            },
          ),
        ),
      ]);
      await b.chat.send('Hỏi');
      return b.last;
    }

    Future<ChatMessage> stream() async {
      final Bench b = Bench(<Reply>[
        (_) => events(<(String, Object)>[
          (
            'meta',
            <String, dynamic>{
              'session_id': 's1',
              'sources': <dynamic>[listing('p1', number: 1)],
              'related': <dynamic>[listing('p2')],
              'clarify': clarify,
            },
          ),
          ('delta', <String, dynamic>{'text': 'Chào '}),
          ('delta', <String, dynamic>{'text': '**bạn**'}),
          ('action', <String, dynamic>{'action': pending}),
          ('action', <String, dynamic>{'action': booking}),
          ('done', <String, dynamic>{'message': 'Chào **bạn**'}),
        ]),
      ]);
      await b.chat.send('Hỏi');
      expect(b.chat.sessionId, 's1');
      return b.last;
    }

    for (final (String, Future<ChatMessage> Function()) kind
        in <(String, Future<ChatMessage> Function())>[
          ('json', json),
          ('stream', stream),
        ]) {
      test('${kind.$1}: cards, choices, one action and the booking', () async {
        final ChatMessage m = await kind.$2();
        expect(m.status, ChatStatus.done);
        expect(m.text, 'Chào **bạn**');
        expect(m.sources.single.property.id, 'p1');
        expect(m.related.single.property.id, 'p2');
        expect(m.choices!.options, <String>['Dưới 3 tỷ']);
        expect(m.actions.map((ChatAction a) => a.id), <String>['a1']);
        expect(m.actions.single.state, ChatActionState.pending);
        expect(m.booking?.id, 'p1');
      });
    }

    test('stream that breaks off is a failure that keeps its text', () async {
      final Bench b = Bench(<Reply>[
        (_) => events(<(String, Object)>[
          ('meta', <String, dynamic>{'session_id': 's1'}),
          ('delta', <String, dynamic>{'text': 'Một nửa'}),
        ]),
      ]);
      await b.chat.send('Hỏi');
      expect(b.last.status, ChatStatus.failed);
      expect(b.last.text, 'Một nửa');
      expect(b.chat.error, isNotEmpty);
      expect(b.chat.busy, isFalse);
    });

    test('an action without a summary gets a readable one', () async {
      final Bench b = Bench(<Reply>[
        ok(
          answer(
            'A',
            more: <String, dynamic>{
              'pending_actions': <dynamic>[
                <String, dynamic>{
                  'id': 'a1',
                  'tool': 'save_favorite',
                  'args': <String, dynamic>{'code': 'CODE-p1'},
                },
              ],
            },
          ),
        ),
      ]);
      await b.chat.send('Hỏi');
      expect(b.last.actions.single.summary, contains('CODE-p1'));
    });
  });

  group('confirming', () {
    Future<Bench> ready(Reply decision, [Reply? next]) async {
      final Bench b = Bench(<Reply>[
        ok(
          answer(
            'A',
            more: <String, dynamic>{
              'sources': <dynamic>[listing('p1')],
              'pending_actions': <dynamic>[
                <String, dynamic>{
                  'id': 'a1',
                  'tool': 'save_favorite',
                  'summary_vi': 'Lưu căn',
                  'status': 'Pending',
                },
              ],
            },
          ),
        ),
        decision,
        ?next,
      ]);
      await b.chat.send('Hỏi');
      return b;
    }

    test(
      'keeps id, tool and summary: the server sends only a status',
      () async {
        final Bench b = await ready(
          ok(<String, dynamic>{
            'action': <String, dynamic>{
              'status': 'confirmed',
              'result': <String, dynamic>{},
            },
            'message': 'Đã xử lý yêu cầu của bạn.',
          }),
        );
        await b.chat.confirmAction('a1');
        final ChatAction a = b.last.actions.single;
        expect(
          b.adapter.requests.last.path,
          endsWith('/ai/actions/a1/confirm'),
        );
        expect(a.id, 'a1');
        expect(a.tool, 'save_favorite');
        expect(a.summary, 'Lưu căn');
        expect(a.state, ChatActionState.confirmed);
        expect(a.message, 'Đã xử lý yêu cầu của bạn.');
        expect(b.savedIds, <String>['p1']);
      },
    );

    test('an answer without a status counts as what was asked', () async {
      final Bench b = await ready(
        ok(<String, dynamic>{
          'action': <String, dynamic>{'favorite_id': 'f1'},
        }),
      );
      await b.chat.confirmAction('a1');
      expect(b.last.actions.single.state, ChatActionState.confirmed);
    });

    test('cancel saves nothing', () async {
      final Bench b = await ready(
        ok(<String, dynamic>{
          'action': <String, dynamic>{'status': 'cancelled'},
        }),
      );
      await b.chat.cancelAction('a1');
      expect(b.adapter.requests.last.path, endsWith('/ai/actions/a1/cancel'));
      expect(b.last.actions.single.state, ChatActionState.cancelled);
      expect(b.savedIds, isEmpty);
    });

    test('410 is expired, 500 can be tried again', () async {
      final Bench gone = await ready(status(410, 'ACTION_EXPIRED'));
      await gone.chat.confirmAction('a1');
      expect(gone.last.actions.single.state, ChatActionState.expired);
      final Bench b = await ready(
        status(500),
        ok(<String, dynamic>{
          'action': <String, dynamic>{'status': 'confirmed'},
        }),
      );
      await b.chat.confirmAction('a1');
      expect(b.last.actions.single.state, ChatActionState.failed);
      expect(b.last.actions.single.summary, 'Lưu căn');
      await b.chat.confirmAction('a1');
      expect(b.last.actions.single.state, ChatActionState.confirmed);
    });

    test('a double tap is one request', () async {
      final Bench b = await ready(
        ok(<String, dynamic>{
          'action': <String, dynamic>{'status': 'confirmed'},
        }),
      );
      await Future.wait(<Future<void>>[
        b.chat.confirmAction('a1'),
        b.chat.confirmAction('a1'),
      ]);
      expect(b.adapter.requests, hasLength(2));
    });
  });

  group('stopping and opening', () {
    test('stop ends the wait, leaves no invented text', () async {
      final Completer<ResponseBody> late = Completer<ResponseBody>();
      final Bench b = Bench(<Reply>[(_) => late.future, ok(answer('B'))]);
      final Future<void> sending = b.chat.send('1');
      await pumpEventQueue();
      expect(b.chat.busy, isTrue);
      await b.chat.stop();
      expect(b.last.status, ChatStatus.stopped);
      expect(b.last.text, isEmpty);
      late.complete(jsonResponse(answer('Muộn')));
      await sending.timeout(const Duration(seconds: 2));
      expect(b.last.text, isEmpty);
      await b.chat.send('2');
      expect(b.last.text, 'B');
      expect(b.history(1), <String>['1']);
    });

    test('an old request does not switch off the new wake-up hint', () async {
      final List<void Function()> timers = <void Function()>[];
      final List<Timer> made = <Timer>[];
      final List<Completer<ResponseBody>> waits = <Completer<ResponseBody>>[];
      final FakeHttpAdapter adapter = FakeHttpAdapter((_) {
        waits.add(Completer<ResponseBody>());
        return waits.last.future;
      });
      final ChatController chat = ChatController(
        AssistantService(
          ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
        ),
        instantResponses: true,
        timerFactory: (Duration d, void Function() run) {
          timers.add(run);
          made.add(Timer(const Duration(hours: 1), run));
          return made.last;
        },
      );
      addTearDown(chat.dispose);
      unawaited(chat.send('1'));
      await pumpEventQueue();
      chat.startNew();
      unawaited(chat.send('2'));
      await pumpEventQueue();
      expect(made.last.isActive, isTrue);
      timers.last();
      expect(chat.waking, isTrue);
      await chat.stop();
      expect(chat.waking, isFalse);
    });

    test('open shows the stored messages without old buttons', () async {
      final Bench b = Bench(<Reply>[
        ok(<String, dynamic>{
          'session': <String, dynamic>{
            'id': 's7',
            'messages': <dynamic>[
              <String, dynamic>{'role': 'user', 'content': 'Hỏi'},
              <String, dynamic>{
                'role': 'assistant',
                'content': 'Đáp',
                'sources': <dynamic>[listing('p1')],
              },
            ],
          },
        }),
        ok(answer('Tiếp')),
      ]);
      await b.chat.open('s7');
      expect(b.chat.opening, isFalse);
      expect(b.chat.messages, hasLength(2));
      expect(
        b.chat.messages.map((ChatMessage m) => m.id).toSet(),
        hasLength(2),
        reason: 'every message needs its own id',
      );
      expect(b.last.sources.single.property.id, 'p1');
      await b.chat.send('Tiếp?');
      expect(b.body(1)['session_id'], 's7');
      expect(b.history(1), <String>['Hỏi', 'Đáp']);
      expect(b.historyChanges, 0);
    });

    test('open: 404 is reported, another failure can be retried', () async {
      final Bench missing = Bench(<Reply>[status(404)]);
      await missing.chat.open('s7');
      expect(missing.gone, <String>['s7']);
      expect(missing.chat.error, 'Cuộc trò chuyện không còn tồn tại.');
      expect(missing.chat.sessionId, isNull);
      final Bench b = Bench(<Reply>[
        network(DioExceptionType.connectionError),
        ok(<String, dynamic>{
          'session': <String, dynamic>{
            'id': 's7',
            'messages': <dynamic>[
              <String, dynamic>{'role': 'user', 'content': 'Hỏi'},
            ],
          },
        }),
      ]);
      await b.chat.open('s7');
      expect(b.chat.error, isNotEmpty);
      expect(b.chat.offline, isTrue);
      expect(b.chat.opening, isFalse);
      await b.chat.retry();
      expect(b.chat.messages, hasLength(1));
    });

    test('startNew while opening ends the loading', () async {
      final Completer<ResponseBody> late = Completer<ResponseBody>();
      final Bench b = Bench(<Reply>[(_) => late.future]);
      final Future<void> opening = b.chat.open('s7');
      await pumpEventQueue();
      b.chat.startNew();
      expect(b.chat.opening, isFalse);
      late.complete(
        jsonResponse(<String, dynamic>{
          'session': <String, dynamic>{'id': 's7'},
        }),
      );
      await opening;
      expect(b.chat.sessionId, isNull);
    });
  });

  group('specialist', () {
    test('the key is kept after a failure and new after success', () async {
      final Bench b = Bench(<Reply>[
        ok(answer('A')),
        status(500),
        ok(<String, dynamic>{'message': 'Đã nhận'}),
        ok(<String, dynamic>{'message': 'Đã nhận'}),
      ]);
      expect((await b.chat.requestHandoff()).sent, isFalse);
      expect(b.adapter.requests, isEmpty);
      await b.chat.send('1');
      expect((await b.chat.requestHandoff()).sent, isFalse);
      expect((await b.chat.requestHandoff()).message, 'Đã nhận');
      await b.chat.requestHandoff();
      expect(b.body(1)['request_key'], b.body(2)['request_key']);
      expect(b.body(3)['request_key'], isNot(b.body(2)['request_key']));
    });

    test('unverified phone is told apart', () async {
      final Bench b = Bench(<Reply>[
        ok(answer('A')),
        status(403, 'PHONE_VERIFICATION_REQUIRED'),
      ]);
      await b.chat.send('1');
      expect((await b.chat.requestHandoff()).needsPhone, isTrue);
    });
  });

  group('history list', () {
    (HistoryController, FakeHttpAdapter, SecureStore) history(
      Reply reply, {
      String Function()? user,
      MemorySecureStore? store,
    }) {
      final FakeHttpAdapter adapter = FakeHttpAdapter(
        (RequestOptions o) async => reply(o),
      );
      final SecureStore resolved = store ?? MemorySecureStore();
      final HistoryController controller = HistoryController(
        AssistantService(
          ApiClient(Dio()..httpClientAdapter = adapter, const AppConfig()),
        ),
        resolved,
        userId: user ?? () => 'u1',
        now: () => DateTime.utc(2026, 12, 24, 3),
      );
      addTearDown(controller.dispose);
      return (controller, adapter, resolved);
    }

    Map<String, dynamic> row(String id, String at) => <String, dynamic>{
      'id': id,
      'title': 'Phiên $id',
      'updated_at': at,
    };
    ResponseBody rows() => jsonResponse(<String, dynamic>{
      'items': <dynamic>[
        row('old', '2026-10-01T00:00:00Z'),
        row('month', '2026-12-02T00:00:00Z'),
        row('week', '2026-12-22T05:00:00Z'),
        // 17:30 UTC is already the next day in Vietnam.
        row('today', '2026-12-23T17:30:00Z'),
        row('later', '2026-12-24T02:00:00Z'),
      ],
    });

    test('groups by the Vietnamese calendar, newest first', () async {
      final (HistoryController c, _, _) = history((_) => rows());
      await c.load();
      expect(
        <String, List<String>>{
          for (final HistoryGroup g in c.groups())
            g.label: g.items.map((ChatSessionSummary i) => i.id).toList(),
        },
        <String, List<String>>{
          'HÔM NAY': <String>['later', 'today'],
          'TUẦN NÀY': <String>['week'],
          'THÁNG NÀY': <String>['month'],
          'CŨ HƠN': <String>['old'],
        },
      );
    });

    test('pins belong to one user', () async {
      final MemorySecureStore store = MemorySecureStore();
      final (HistoryController a, _, _) = history((_) => rows(), store: store);
      await a.load();
      await a.togglePin('old');
      expect(a.groups().first.label, 'ĐÃ GHIM');
      final (HistoryController b, _, _) = history(
        (_) => rows(),
        store: store,
        user: () => 'u2',
      );
      await b.load();
      expect(b.groups().first.label, isNot('ĐÃ GHIM'));
      final (HistoryController again, _, _) = history(
        (_) => rows(),
        store: store,
      );
      await again.load();
      expect(again.groups().first.items.single.id, 'old');
    });

    test('a failed delete brings back row and pin', () async {
      final (HistoryController c, _, _) = history(
        (RequestOptions o) => o.method == 'DELETE'
            ? jsonResponse(<String, dynamic>{
                'message': 'Chưa xoá được',
              }, statusCode: 500)
            : rows(),
      );
      await c.load();
      await c.togglePin('old');
      expect(await c.delete('old'), 'Chưa xoá được');
      expect(c.items, hasLength(5));
      expect(c.groups().first.items.single.id, 'old');
      expect(c.groups().first.items.single.pinned, isTrue);
    });

    test('nothing of the former user comes back after clear', () async {
      final Completer<ResponseBody> late = Completer<ResponseBody>();
      final Completer<ResponseBody> lateDelete = Completer<ResponseBody>();
      bool first = true;
      final (HistoryController c, _, _) = history((RequestOptions o) {
        if (o.method == 'DELETE') return lateDelete.future;
        if (first) {
          first = false;
          return rows();
        }
        return late.future;
      });
      await c.load();
      final Future<String?> deleting = c.delete('old');
      final Future<void> loading = c.load();
      await pumpEventQueue();
      c.clear();
      expect(c.loading, isFalse);
      late.complete(rows());
      lateDelete.complete(
        jsonResponse(<String, dynamic>{'message': 'x'}, statusCode: 500),
      );
      await Future.wait(<Future<void>>[loading, deleting]);
      expect(c.items, isEmpty);
      expect(c.groups(), isEmpty);
    });
  });
}
