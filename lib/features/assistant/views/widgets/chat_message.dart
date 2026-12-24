import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/entrance.dart';
import '../../../../core/widgets/motion_message.dart';
import '../../controllers/chat_controller.dart';
import '../../models/chat_models.dart' hide ChatChoices;
import '../utils/chat_text.dart';
import 'chat_action_card.dart';
import 'chat_cards.dart';
import 'chat_choices.dart';
import 'chat_related.dart';
import 'chat_states.dart';
import 'chat_photo_message.dart';
import 'photo_answer.dart';

class ChatMessageView extends StatefulWidget {
  const ChatMessageView({
    super.key,
    required this.message,
    this.choicesEnabled = false,
    this.selectedChoice,
    this.lastFailed = false,
    this.animate = true,
    this.isLatestAnswer = true,
  });

  final ChatMessage message;
  final bool choicesEnabled;
  final String? selectedChoice;
  final bool lastFailed;
  final bool animate;
  final bool isLatestAnswer;

  @override
  State<ChatMessageView> createState() => _ChatMessageViewState();
}

class _ChatMessageViewState extends State<ChatMessageView> {
  final GlobalKey<ChatPropertyCarouselState> _carouselKey =
      GlobalKey<ChatPropertyCarouselState>();
  late final bool _animate;

  @override
  void initState() {
    super.initState();
    _animate = widget.animate;
  }

  @override
  Widget build(BuildContext context) {
    final ChatMessage message = widget.message;
    if (message.role == ChatRole.user) {
      final Widget content = Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          if (message.photoCount > 0) ChatPhotoMessageView(message: message),
          if (message.text.isNotEmpty)
            Container(
              margin: EdgeInsets.only(
                top: message.photoCount > 0 ? 8 : 0,
                bottom: 12,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: AppColors.ink,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(6),
                ),
              ),
              child: Text(
                message.text,
                style: AppTextStyles.body.copyWith(color: AppColors.onDark),
              ),
            ),
          if (message.photoCount > 0 && message.text.isEmpty)
            const SizedBox(height: 12),
        ],
      );
      final Widget animated = _animate
          ? MotionMessage(trigger: message.id, child: content)
          : content;
      return Align(
        alignment: Alignment.centerRight,
        child: IntrinsicWidth(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.sizeOf(context).width *
                  (message.photoCount > 1 ? .95 : .78),
            ),
            child: animated,
          ),
        ),
      );
    }
    final Set<int> citations = message.sources
        .map((ChatSource source) => source.number)
        .whereType<int>()
        .toSet();
    final Widget? table = message.photoAnswer == null
        ? null
        : photoAnswerTable(
            message,
            context.read<ChatController>().photosFor(message),
          );
    final Widget row = Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.ink,
            child: Text(
              'T',
              style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (message.photoAnswer == null && message.text.isNotEmpty)
                  ChatListText(
                    text: message.text,
                    citationNumbers: citations,
                    onCitation: (int number) =>
                        _carouselKey.currentState?.showCitation(number),
                  ),
                if (message.status == ChatStatus.sending)
                  ChatTypingState(
                    waking: context.watch<ChatController>().waking,
                    readingPhotos: context
                        .watch<ChatController>()
                        .readingPhotos,
                  ),
                if (message.status == ChatStatus.failed)
                  ChatFailedState(
                    controller: context.read<ChatController>(),
                    visible: widget.lastFailed,
                  ),
                if (message.status == ChatStatus.stopped &&
                    message.text.isEmpty)
                  const Text('Đã dừng', style: AppTextStyles.body),
                if (message.photoAnswer != null)
                  PhotoAnswerContent(
                    message: message,
                    controller: context.read<ChatController>(),
                    latest: widget.isLatestAnswer,
                    choicesEnabled: widget.choicesEnabled,
                    selectedChoice: widget.selectedChoice,
                  ),
                if (message.photoAnswer == null && message.sources.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: ChatPropertyCarousel(
                      key: _carouselKey,
                      sources: message.sources,
                    ),
                  ),
                if (message.photoAnswer == null && message.related.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: RelatedPropertyRows(sources: message.related),
                  ),
                if (message.booking != null)
                  ChatBookingCard(property: message.booking!),
                for (final ChatAction action in message.actions)
                  ChatActionCard(
                    action: action,
                    controller: context.read<ChatController>(),
                  ),
                if (message.photoAnswer == null && message.choices != null)
                  ChatChoices(
                    key: ValueKey<String>('choices-${message.id}'),
                    choices: message.choices!,
                    omitQuestion: message.text.trim().endsWith(
                      message.choices!.question.trim(),
                    ),
                    enabled: widget.choicesEnabled,
                    selected: widget.selectedChoice,
                    onChoice: context.read<ChatController>().send,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    final Widget content = table == null
        ? row
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[table, const SizedBox(height: 12), row],
          );
    return _animate ? Entrance(child: content) : content;
  }
}
