import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/services/voice_service.dart';

void main() {
  test('silence errors stop quietly', () {
    expect(
      classifyVoiceError('error_speech_timeout'),
      VoiceEngineErrorKind.silence,
    );
    expect(classifyVoiceError('error_no_match'), VoiceEngineErrorKind.silence);
  });

  test('permission errors are denied', () {
    expect(classifyVoiceError('error_permission'), VoiceEngineErrorKind.denied);
    expect(
      classifyVoiceError('error_speech_recognizer_request_not_authorized'),
      VoiceEngineErrorKind.denied,
    );
  });

  test('language and recognizer errors are unavailable', () {
    for (final String code in <String>[
      'error_language_not_supported',
      'error_language_unavailable',
      'error_assets_not_installed',
      'error_speech_recognizer_disabled',
    ]) {
      expect(classifyVoiceError(code), VoiceEngineErrorKind.unavailable);
    }
  });

  test('network server and rate errors show retry', () {
    for (final String code in <String>[
      'error_network',
      'error_network_timeout',
      'error_server',
      'error_server_disconnected',
      'error_too_many_requests',
    ]) {
      expect(classifyVoiceError(code), VoiceEngineErrorKind.network);
    }
  });

  test('other recognizer errors only pause', () {
    expect(classifyVoiceError('error_client'), VoiceEngineErrorKind.paused);
    expect(classifyVoiceError('error_busy'), VoiceEngineErrorKind.paused);
    expect(
      classifyVoiceError('error_request_cancelled'),
      VoiceEngineErrorKind.paused,
    );
  });

  test('sound levels normalize both platform ranges', () {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      expect(PluginVoiceEngine.normalizeSoundLevel(-50), 0);
      expect(PluginVoiceEngine.normalizeSoundLevel(-25), closeTo(.5, .001));
      expect(PluginVoiceEngine.normalizeSoundLevel(0), 1);
    } else {
      expect(PluginVoiceEngine.normalizeSoundLevel(-2), 0);
      expect(PluginVoiceEngine.normalizeSoundLevel(4), closeTo(.5, .001));
      expect(PluginVoiceEngine.normalizeSoundLevel(10), 1);
    }
    expect(PluginVoiceEngine.normalizeSoundLevel(99), 1);
  });

  test('error classification is case insensitive', () {
    expect(
      classifyVoiceError('ERROR_SPEECH_TIMEOUT'),
      VoiceEngineErrorKind.silence,
    );
    expect(classifyVoiceError('Error_Permission'), VoiceEngineErrorKind.denied);
  });

  test('network prefixes include service variants', () {
    expect(
      classifyVoiceError('error_network_connection_lost'),
      VoiceEngineErrorKind.network,
    );
    expect(
      classifyVoiceError('error_server_unavailable'),
      VoiceEngineErrorKind.network,
    );
  });

  test('unknown errors pause instead of retrying', () {
    expect(
      classifyVoiceError('error_unexpected_plugin_state'),
      VoiceEngineErrorKind.paused,
    );
  });

  test('normalization clamps very quiet levels', () {
    expect(PluginVoiceEngine.normalizeSoundLevel(-100), 0);
    expect(PluginVoiceEngine.normalizeSoundLevel(-50), 0);
  });

  test('normalization clamps loud levels', () {
    expect(PluginVoiceEngine.normalizeSoundLevel(10), 1);
    expect(PluginVoiceEngine.normalizeSoundLevel(100), 1);
  });

  test('recognition result preserves text and final state', () {
    const VoiceRecognitionResult result = VoiceRecognitionResult(
      text: 'xin chào',
      isFinal: true,
    );
    expect(result.text, 'xin chào');
    expect(result.isFinal, isTrue);
  });

  test('engine error can carry a retry message', () {
    const VoiceEngineError error = VoiceEngineError(
      VoiceEngineErrorKind.network,
      message: voiceNetworkError,
    );
    expect(error.kind, VoiceEngineErrorKind.network);
    expect(error.message, voiceNetworkError);
  });

  test('network retry copy is Vietnamese and stable', () {
    expect(
      voiceNetworkError,
      'Không kết nối được dịch vụ nhận dạng giọng nói.',
    );
  });
}
