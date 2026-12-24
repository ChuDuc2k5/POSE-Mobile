import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

enum VoicePermission { granted, denied, unavailable }

enum VoiceEngineStatus {
  listening,
  notListening,
  done,
  unavailable,
  interrupted,
}

enum VoiceEngineErrorKind { silence, denied, unavailable, network, paused }

class VoiceEngineError {
  const VoiceEngineError(this.kind, {this.message});

  final VoiceEngineErrorKind kind;
  final String? message;
}

const String voiceNetworkError =
    'Không kết nối được dịch vụ nhận dạng giọng nói.';

VoiceEngineErrorKind classifyVoiceError(String error) {
  final String code = error.toLowerCase();
  if (code == 'error_speech_timeout' || code == 'error_no_match') {
    return VoiceEngineErrorKind.silence;
  }
  if (code == 'error_permission' ||
      code == 'error_speech_recognizer_request_not_authorized') {
    return VoiceEngineErrorKind.denied;
  }
  if (code == 'error_language_not_supported' ||
      code == 'error_language_unavailable' ||
      code == 'error_assets_not_installed' ||
      code == 'error_speech_recognizer_disabled') {
    return VoiceEngineErrorKind.unavailable;
  }
  if (code.startsWith('error_network') ||
      code.startsWith('error_server') ||
      code == 'error_too_many_requests') {
    return VoiceEngineErrorKind.network;
  }
  return VoiceEngineErrorKind.paused;
}

class VoiceRecognitionResult {
  const VoiceRecognitionResult({required this.text, required this.isFinal});

  final String text;
  final bool isFinal;
}

abstract interface class VoiceEngine {
  Future<VoicePermission> initialize({
    required ValueChanged<VoiceRecognitionResult> onResult,
    required ValueChanged<double> onSoundLevel,
    ValueChanged<VoiceEngineStatus>? onStatus,
    ValueChanged<VoiceEngineError>? onError,
  });

  Future<bool> hasPermission();

  Future<void> listen();

  Future<void> stop();

  Future<void> speak(String text);

  Future<void> stopSpeaking();

  VoicePermission get permission => VoicePermission.denied;

  double get soundLevel => 0;
}

class VoiceTtsUnavailableException implements Exception {}

class PluginVoiceEngine implements VoiceEngine {
  PluginVoiceEngine({SpeechToText? speech, FlutterTts? tts})
    : _speech = speech ?? SpeechToText(),
      _tts = tts ?? FlutterTts();

  final SpeechToText _speech;
  final FlutterTts _tts;
  ValueChanged<VoiceRecognitionResult>? _onResult;
  ValueChanged<double>? _onSoundLevel;
  ValueChanged<VoiceEngineStatus>? _onStatus;
  ValueChanged<VoiceEngineError>? _onError;
  VoicePermission _permission = VoicePermission.denied;
  bool _ttsAvailable = false;

  @override
  VoicePermission get permission => _permission;

  @override
  double get soundLevel => normalizeSoundLevel(_speech.lastSoundLevel);

  @override
  Future<bool> hasPermission() => _speech.hasPermission;

  @override
  Future<VoicePermission> initialize({
    required ValueChanged<VoiceRecognitionResult> onResult,
    required ValueChanged<double> onSoundLevel,
    ValueChanged<VoiceEngineStatus>? onStatus,
    ValueChanged<VoiceEngineError>? onError,
  }) async {
    _onResult = onResult;
    _onSoundLevel = onSoundLevel;
    _onStatus = onStatus;
    _onError = onError;
    final bool available = await _speech.initialize(
      onStatus: (String value) => _onStatus?.call(_status(value)),
      onError: (SpeechRecognitionError error) {
        final VoiceEngineErrorKind kind = classifyVoiceError(error.errorMsg);
        _onError?.call(
          VoiceEngineError(
            kind,
            message: kind == VoiceEngineErrorKind.network
                ? voiceNetworkError
                : null,
          ),
        );
      },
    );
    if (!available) {
      final bool hasPermission = await _speech.hasPermission;
      _permission = hasPermission
          ? VoicePermission.unavailable
          : VoicePermission.denied;
      return _permission;
    }
    try {
      _ttsAvailable = await _tts.isLanguageAvailable('vi-VN') == true;
      if (_ttsAvailable) await _tts.setLanguage('vi-VN');
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {
      _ttsAvailable = false;
    }
    _permission = VoicePermission.granted;
    return _permission;
  }

  @visibleForTesting
  static double normalizeSoundLevel(double level) {
    final bool isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final double minimum = isIos ? -50 : -2;
    final double maximum = isIos ? 0 : 10;
    return ((level - minimum) / (maximum - minimum)).clamp(0, 1).toDouble();
  }

  @override
  Future<void> listen() async {
    await _speech.listen(
      listenOptions: SpeechListenOptions(
        localeId: 'vi-VN',
        partialResults: true,
        listenMode: ListenMode.confirmation,
      ),
      onResult: (SpeechRecognitionResult result) {
        _onResult?.call(
          VoiceRecognitionResult(
            text: result.recognizedWords,
            isFinal: result.finalResult,
          ),
        );
      },
      onSoundLevelChange: (double level) =>
          _onSoundLevel?.call(normalizeSoundLevel(level)),
    );
  }

  @override
  Future<void> stop() async {
    await _speech.stop();
  }

  @override
  Future<void> speak(String text) async {
    if (!_ttsAvailable) throw VoiceTtsUnavailableException();
    await _tts.speak(text);
  }

  @override
  Future<void> stopSpeaking() async {
    await _tts.stop();
  }

  VoiceEngineStatus _status(String value) {
    switch (value.toLowerCase()) {
      case 'listening':
        return VoiceEngineStatus.listening;
      case 'done':
        return VoiceEngineStatus.done;
      case 'notlistening':
        return VoiceEngineStatus.notListening;
      default:
        return VoiceEngineStatus.notListening;
    }
  }
}
