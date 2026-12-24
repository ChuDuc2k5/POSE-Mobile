import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/controllers/voice_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/voice_service.dart';

import 'voice_test_fakes.dart';

void main() {
  VoiceHarness harness() {
    final VoiceHarness value = VoiceHarness();
    addTearDown(value.dispose);
    return value;
  }

  test('starts in preparing state', () {
    final VoiceHarness value = harness();
    expect(value.controller.status, VoiceStatus.preparing);
  });

  test('granted permission starts listening', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    expect(value.controller.status, VoiceStatus.listening);
    expect(value.engine.listenCalls, 1);
  });

  test('denied permission is exposed', () async {
    final VoiceHarness value = VoiceHarness(permission: VoicePermission.denied);
    addTearDown(value.dispose);
    await value.prepare();
    expect(value.controller.status, VoiceStatus.denied);
    expect(value.engine.listenCalls, 0);
  });

  test('unavailable permission is exposed', () async {
    final VoiceHarness value = VoiceHarness(
      permission: VoicePermission.unavailable,
    );
    addTearDown(value.dispose);
    await value.prepare();
    expect(value.controller.status, VoiceStatus.unavailable);
  });

  test('recognition updates the user text', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('  tìm căn hộ  ');
    expect(value.controller.userText, 'tìm căn hộ');
  });

  test('sound level is clamped to the engine range', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.level(99);
    expect(value.controller.soundLevel.value, 1);
  });

  test('empty listening uses the configured timeout', () async {
    final VoiceHarness value = VoiceHarness(
      emptySilenceDuration: const Duration(seconds: 5),
    );
    addTearDown(value.dispose);
    await value.prepare();
    expect(value.timers.single.duration, const Duration(seconds: 5));
  });

  test('spoken listening uses the configured timeout', () async {
    final VoiceHarness value = VoiceHarness(
      silenceDuration: const Duration(milliseconds: 700),
    );
    addTearDown(value.dispose);
    await value.prepare();
    value.engine.result('căn hộ');
    expect(value.timers.last.duration, const Duration(milliseconds: 700));
  });

  test('empty timeout pauses without sending', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.timer.fire();
    await settle();
    expect(value.controller.status, VoiceStatus.paused);
    expect(value.chat.sent, isEmpty);
  });

  test('spoken timeout sends the trimmed question', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('  tìm nhà  ');
    value.timer.fire();
    await settle();
    expect(value.chat.sent, <String>['tìm nhà']);
    expect(value.controller.status, VoiceStatus.thinking);
  });

  test('sending stops the microphone first', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('nhà phố');
    value.timer.fire();
    await settle();
    expect(value.engine.stopCalls, greaterThanOrEqualTo(1));
  });

  test('pending send keeps the controller thinking', () async {
    final VoiceHarness value = harness();
    value.chat.sendCompleter = Completer<void>();
    await value.prepare();
    value.engine.result('cần tư vấn');
    value.timer.fire();
    await settle();
    expect(value.controller.isThinking, isTrue);
    expect(value.controller.isListening, isFalse);
    value.chat.sendCompleter!.complete();
  });

  test('waking text follows chat state', () {
    final VoiceHarness value = harness();
    expect(value.controller.wakingText, isEmpty);
    value.chat.wakingValue = true;
    expect(value.controller.wakingText, isNotEmpty);
  });

  test('chat errors move voice to failed', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.fail('Không thể trả lời');
    expect(value.controller.status, VoiceStatus.failed);
    expect(value.controller.errorMessage, 'Không thể trả lời');
  });

  test('retry delegates to chat and returns to thinking', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.fail('Lỗi');
    await value.controller.retry();
    expect(value.chat.retryCalls, 1);
    expect(value.controller.status, VoiceStatus.thinking);
    expect(value.controller.errorMessage, isNull);
  });

  test('an answer from before the question is ignored', () async {
    final VoiceHarness value = harness();
    value.chat.answer('old', 'Câu trả lời cũ');
    await value.prepare();
    value.engine.result('câu hỏi mới');
    value.timer.fire();
    await settle();
    expect(value.engine.spoken, isEmpty);
  });

  test('new answers update answer text', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Kết quả phù hợp');
    expect(value.controller.answerText, 'Kết quả phù hợp');
  });

  test('source listings are counted', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer(
      'new',
      'Có một kết quả',
      sources: <ChatSource>[
        ChatSource(property: testProperty('one')),
        ChatSource(property: testProperty('two')),
      ],
    );
    expect(value.controller.hasListings, isTrue);
    expect(value.controller.listingCount, 2);
  });
}
