import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/choice_pill.dart';
import '../../../../core/widgets/entrance.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/link_button.dart';
import '../../controllers/chat_controller.dart';
import '../../controllers/history_controller.dart';
import '../../models/chat_models.dart';
import 'chat_related.dart';
import 'chat_suggestions.dart';

class ChatWelcome extends StatelessWidget {
  const ChatWelcome({
    super.key,
    required this.chat,
    required this.history,
    this.clock,
  });

  final ChatController chat;
  final HistoryController history;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
      child: Column(
        children: <Widget>[
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.accent, width: 2),
            ),
            child: const Icon(LucideIcons.sparkles, color: AppColors.onDark),
          ),
          const SizedBox(height: 14),
          Text(
            'Xin chào! Tôi có thể giúp gì cho bạn?',
            textAlign: TextAlign.center,
            style: AppTextStyles.heading,
          ),
          const SizedBox(height: 8),
          const Text(
            'Tìm bất động sản theo nhu cầu, so sánh giá, đặt lịch xem nhà.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 18),
          chat.property == null
              ? ChatSuggestions(chat: chat)
              : _aboutProperty(),
          if (chat.property == null && history.items.isNotEmpty) ...<Widget>[
            const SizedBox(height: 20),
            Entrance(
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('GẦN ĐÂY', style: AppTextStyles.mono()),
              ),
            ),
            for (int index = 0; index < history.items.take(2).length; index++)
              _historyRow(context, history.items[index], index + 1),
          ],
        ],
      ),
    );
  }

  Widget _aboutProperty() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ChatBookingCard(property: chat.property!),
        for (final String question in <String>[
          'Căn này còn không?',
          'Pháp lý và phí của căn này thế nào?',
          'Có căn nào tương tự rẻ hơn không?',
        ])
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ChoicePill(
              label: question,
              onPressed: () => chat.send(question),
            ),
          ),
      ],
    );
  }

  Widget _historyRow(
    BuildContext context,
    ChatSessionSummary item,
    int entranceIndex,
  ) {
    final String title = item.title.trim().isEmpty
        ? 'Cuộc trò chuyện'
        : item.title;
    return Semantics(
      container: true,
      button: true,
      label: 'Mở $title',
      onTap: () => chat.open(item.id),
      child: Entrance(
        index: entranceIndex,
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: HoverLift(
            child: ExcludeSemantics(
              child: LinkButton(
                onPressed: () => chat.open(item.id),
                style: ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(
                    Size.fromHeight(56),
                  ),
                  padding: const WidgetStatePropertyAll(EdgeInsets.all(12)),
                  alignment: Alignment.centerLeft,
                  backgroundColor: const WidgetStatePropertyAll(
                    AppColors.surface,
                  ),
                  side: const WidgetStatePropertyAll(
                    BorderSide(color: AppColors.line),
                  ),
                  shape: const WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    const Icon(LucideIcons.messageCircle, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeLabel(item.updatedAt),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _timeLabel(DateTime value) {
    final DateTime today = _vietnam(clock?.call() ?? DateTime.now());
    final DateTime date = _vietnam(value);
    final int days = DateTime(
      today.year,
      today.month,
      today.day,
    ).difference(DateTime(date.year, date.month, date.day)).inDays;
    return days <= 0
        ? 'Hôm nay'
        : days == 1
        ? 'Hôm qua'
        : '$days ngày trước';
  }

  DateTime _vietnam(DateTime value) =>
      value.toUtc().add(const Duration(hours: 7));
}
