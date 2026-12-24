import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/voice_text.dart';

class VoiceAnswer extends StatefulWidget {
  const VoiceAnswer({super.key, required this.text, required this.spokenIndex});

  final String text;
  final int spokenIndex;

  @override
  State<VoiceAnswer> createState() => _VoiceAnswerState();
}

class _VoiceAnswerState extends State<VoiceAnswer> {
  List<GlobalKey> _sentenceKeys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureSpokenVisible());
  }

  @override
  void didUpdateWidget(covariant VoiceAnswer oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureSpokenVisible());
  }

  @override
  Widget build(BuildContext context) {
    final List<String> sentences = splitVoiceSentences(widget.text);
    if (_sentenceKeys.length != sentences.length) {
      _sentenceKeys = List<GlobalKey>.generate(
        sentences.length,
        (_) => GlobalKey(),
      );
    }
    return Semantics(
      container: true,
      label: 'Trợ lý AI. ${cleanVoiceText(widget.text)}',
      child: ExcludeSemantics(
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'TRỢ LÝ AI',
                style: AppTextStyles.mono(color: AppColors.onDarkMuted),
              ),
              const SizedBox(height: 8),
              for (int index = 0; index < sentences.length; index++)
                Text(
                  sentences[index],
                  key: _sentenceKeys[index],
                  style: AppTextStyles.body.copyWith(
                    color: index == widget.spokenIndex
                        ? AppColors.onDark
                        : AppColors.onDarkMuted,
                    fontSize: 16,
                    height: 1.5,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _ensureSpokenVisible() {
    if (!mounted ||
        widget.spokenIndex < 0 ||
        widget.spokenIndex >= _sentenceKeys.length) {
      return;
    }
    final BuildContext? sentenceContext =
        _sentenceKeys[widget.spokenIndex].currentContext;
    if (sentenceContext == null) return;
    Scrollable.ensureVisible(
      sentenceContext,
      duration: AppMotion.duration(
        sentenceContext,
        const Duration(milliseconds: 200),
      ),
      alignment: .5,
    );
  }
}
