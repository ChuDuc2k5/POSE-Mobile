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

  test('related listings are counted', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer(
      'new',
      'Có kết quả liên quan',
      related: <ChatSource>[ChatSource(property: testProperty('related'))],
    );
    expect(value.controller.hasListings, isTrue);
    expect(value.controller.listingCount, 1);
  });

  test('speech removes markdown marks and citations', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', '# **Kết quả** [1]');
    await settle();
    expect(value.engine.spoken.single, 'Kết quả');
  });

  test('speech is limited to three sentences', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Một. Hai. Ba. Bốn.');
    await settle();
    expect(value.engine.spoken, <String>['Một.', 'Hai.', 'Ba.']);
  });

  test('speaking stops the microphone', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Câu trả lời');
    await settle();
    expect(value.engine.stopCalls, greaterThanOrEqualTo(2));
  });

  test('delayed speech exposes speaking state', () async {
    final VoiceHarness value = harness();
    value.engine.speakCompleter = Completer<void>();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Đang đọc');
    await settle();
    expect(value.controller.isSpeaking, isTrue);
    value.engine.speakCompleter!.complete();
  });

  test('orb tap interrupts speech and listens again', () async {
    final VoiceHarness value = harness();
    value.engine.speakCompleter = Completer<void>();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Đang đọc');
    await settle();
    final int beforeInterrupt = value.engine.stopSpeakingCalls;
    await value.controller.orbTapped();
    expect(value.engine.stopSpeakingCalls, beforeInterrupt + 1);
    expect(value.controller.isListening, isTrue);
    value.engine.speakCompleter!.complete();
  });

  test('orb tap pauses listening', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.orbTapped();
    expect(value.controller.status, VoiceStatus.paused);
    expect(value.engine.stopCalls, 1);
  });

  test('lifecycle pause stops both voice channels', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.pauseForLifecycle();
    expect(value.controller.status, VoiceStatus.paused);
    expect(value.engine.stopCalls, 1);
    expect(value.engine.stopSpeakingCalls, 1);
  });

  test('lifecycle resume keeps the safe paused state', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.pauseForLifecycle();
    await value.controller.resumeAfterLifecycle();
    expect(value.controller.status, VoiceStatus.paused);
  });

  test('interrupted engine status pauses listening', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.status(VoiceEngineStatus.interrupted);
    await settle();
    expect(value.controller.status, VoiceStatus.paused);
  });

  test('unavailable engine status is surfaced', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.status(VoiceEngineStatus.unavailable);
    expect(value.controller.status, VoiceStatus.unavailable);
  });

  test('results arriving after pause are ignored', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.pause();
    value.engine.result('đến muộn');
    expect(value.controller.userText, isEmpty);
  });

  test('dispose stops active audio', () async {
    final VoiceHarness value = VoiceHarness();
    await value.prepare();
    value.controller.dispose();
    await settle();
    expect(value.engine.stopCalls, 1);
    expect(value.engine.stopSpeakingCalls, 1);
    value.chat.dispose();
  });

  test('continue listening resumes after pause', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.pause();
    await value.controller.continueListening();
    expect(value.controller.isListening, isTrue);
    expect(value.engine.listenCalls, 2);
  });

  test('recognizer completion with text keeps the send timer', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.engine.status(VoiceEngineStatus.done);
    await settle();
    expect(value.controller.isListening, isTrue);
    expect(value.timer.duration, const Duration(milliseconds: 1500));
  });

  test('blank recognition keeps the empty timeout', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    final ManualTimer first = value.timer;
    value.engine.result('   ');
    expect(value.controller.userText, isEmpty);
    expect(value.timer, same(first));
    expect(value.timer.duration, const Duration(seconds: 8));
  });

  test('streaming answers update text without speaking', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    value.engine.result('câu hỏi');
    value.timer.fire();
    await settle();
    value.chat.answer('new', 'Đang nhận dữ liệu', status: ChatStatus.streaming);
    expect(value.controller.answerText, 'Đang nhận dữ liệu');
    expect(value.engine.spoken, isEmpty);
  });

  test('pausing an already paused controller is idempotent', () async {
    final VoiceHarness value = harness();
    await value.prepare();
    await value.controller.pause();
    final int stops = value.engine.stopCalls;
    await value.controller.pause();
    expect(value.controller.status, VoiceStatus.paused);
    expect(value.engine.stopCalls, stops);
  });
}
