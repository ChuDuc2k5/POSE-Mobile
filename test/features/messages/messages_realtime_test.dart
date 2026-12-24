import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/messages/services/messages_realtime.dart';

class FakeMessagesRealtime implements MessagesRealtime {
  final StreamController<Map<String, dynamic>> stream =
      StreamController<Map<String, dynamic>>.broadcast(sync: true);
  int connects = 0;
  int disconnects = 0;
  String token = 'first-token';
  final List<String> connectedTokens = <String>[];
  final List<String> typed = <String>[];
  bool online = false;

  @override
  bool get connected => online;
  @override
  Stream<Map<String, dynamic>> get events => stream.stream;
  @override
  Future<void> connect() async {
    connects++;
    connectedTokens.add(token);
  }

  @override
  void disconnect() {
    online = false;
    disconnects++;
  }

  @override
  void typing(String id) {
    typed.add(id);
  }

  void connectedNow() {
    online = true;
    stream.add(<String, dynamic>{'event': 'connect'});
  }

  void disconnectedNow() {
    online = false;
    stream.add(<String, dynamic>{'event': 'disconnect'});
  }

  void close() {
    stream.close();
  }
}

class ManualPollTimer implements Timer {
  ManualPollTimer(this.callback);
  final void Function(Timer) callback;
  bool active = true;
  int ticks = 0;
  void fire() {
    if (active) {
      ticks++;
      callback(this);
    }
  }

  @override
  bool get isActive => active;
  @override
  int get tick => ticks;
  @override
  void cancel() {
    active = false;
  }
}

void main() {
  test('owner connects only for selected visible foreground screen', () async {
    final FakeMessagesRealtime realtime = FakeMessagesRealtime();
    final List<ManualPollTimer> timers = <ManualPollTimer>[];
    final MessagesRealtimeOwner owner = MessagesRealtimeOwner(
      realtime,
      timerFactory: (_, callback) {
        final ManualPollTimer timer = ManualPollTimer(callback);
        timers.add(timer);
        return timer;
      },
    );
    int reloads = 0;
    final Object list = Object();
    owner.enter(
      list,
      reload: () async {
        reloads++;
      },
    );
    expect(realtime.connects, 0);
    owner.setSelected(true);
    expect(realtime.connects, 1);
    await pumpEventQueue();
    expect(reloads, 1);
    timers.last.fire();
    await pumpEventQueue();
    expect(reloads, 2);
    realtime.connectedNow();
    await pumpEventQueue();
    expect(reloads, 3);
    expect(timers.last.isActive, isFalse);
    owner.setForeground(false);
    expect(realtime.connected, isFalse);
    realtime.token = 'fresh-token';
    owner.setForeground(true);
    expect(realtime.connects, 2);
    expect(realtime.connectedTokens, <String>['first-token', 'fresh-token']);
    owner.setSelected(false);
    expect(realtime.connected, isFalse);
    owner.dispose();
    realtime.close();
  });

  test(
    'conversation on top controls connection and polling stops on hide',
    () async {
      final FakeMessagesRealtime realtime = FakeMessagesRealtime();
      ManualPollTimer? poll;
      final MessagesRealtimeOwner owner = MessagesRealtimeOwner(
        realtime,
        timerFactory: (_, callback) => poll = ManualPollTimer(callback),
      );
      int reloads = 0;
      final Object screen = Object();
      owner.enter(
        screen,
        conversationId: 'c1',
        reload: () async {
          reloads++;
        },
      );
      expect(owner.isConversationVisible('c1'), isTrue);
      expect(realtime.connects, 1);
      poll!.fire();
      await pumpEventQueue();
      expect(reloads, 2);
      owner.setVisible(screen, false);
      expect(owner.isConversationVisible('c1'), isFalse);
      expect(poll!.isActive, isFalse);
      owner.setVisible(screen, true);
      expect(realtime.connects, 2);
      owner.signOut();
      expect(owner.isConversationVisible('c1'), isFalse);
      expect(poll!.isActive, isFalse);
      owner.dispose();
      realtime.close();
    },
  );
}
