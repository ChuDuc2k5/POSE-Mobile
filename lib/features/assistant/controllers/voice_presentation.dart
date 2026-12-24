import '../models/chat_models.dart';
import 'voice_controller.dart';

class VoicePresentation {
  VoicePresentation({
    required this.status,
    required this.userText,
    required this.answerText,
    required this.errorMessage,
    required this.spokenIndex,
    required this.currentAnswer,
    required this.wakingText,
  });

  final VoiceStatus Function() status;
  final String Function() userText;
  final String Function() answerText;
  final String? Function() errorMessage;
  final int Function() spokenIndex;
  final ChatMessage? Function() currentAnswer;
  final String Function() wakingText;

  VoiceStatus get voiceStatus => status();
  String get voiceUserText => userText();
  String get voiceAnswerText => answerText();
  String? get voiceErrorMessage => errorMessage();
  int get voiceSpokenIndex => spokenIndex();
  bool get isListening => status() == VoiceStatus.listening;
  bool get isSpeaking => status() == VoiceStatus.speaking;
  bool get isThinking => status() == VoiceStatus.thinking;
  bool get hasListings =>
      currentAnswer()?.sources.isNotEmpty == true ||
      currentAnswer()?.related.isNotEmpty == true;
  int get listingCount =>
      (currentAnswer()?.sources.length ?? 0) +
      (currentAnswer()?.related.length ?? 0);
  bool get hasConfirmationAction => currentAnswer()?.actions.isNotEmpty == true;
}
