import '../services/voice_service.dart';

Future<void> stopVoiceMicrophone(VoiceEngine engine) async {
  try {
    await engine.stop();
  } catch (_) {}
}

Future<void> stopVoiceAudio(VoiceEngine engine) {
  return Future.wait<void>(<Future<void>>[
    stopVoiceMicrophone(engine),
    engine.stopSpeaking(),
  ]);
}
