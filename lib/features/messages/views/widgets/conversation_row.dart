import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../models/message_models.dart';
import '../../models/message_time.dart';
import '../../../appointment/views/widgets/advisor_avatar.dart';

class ConversationRow extends StatelessWidget {
  const ConversationRow({
    super.key,
    required this.item,
    required this.now,
    required this.onTap,
  });
  final ConversationItem item;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bool unread = item.unreadCount > 0;
    return Pressable(
      child: Material(
        color: unread ? AppColors.surface : AppColors.bg,
        shape: const Border(bottom: BorderSide(color: AppColors.line)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: <Widget>[
                AdvisorAvatar(name: item.name),
                const SizedBox(width: 12),
                Expanded(child: _texts(unread)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _texts(bool unread) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Row(
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  flex: 3,
                  child: Text(
                    item.name.isEmpty ? 'Chuyên viên TERAVA' : item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 15,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  flex: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.stone,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Chuyên viên',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption.copyWith(
                        fontSize: 11,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            conversationTime(item.createdAt, now),
            style: AppTextStyles.caption.copyWith(
              color: unread ? AppColors.accent : AppColors.muted,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Row(
        children: <Widget>[
          Expanded(
            child: Text(
              '${item.mine ? 'Bạn: ' : ''}${item.preview}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.body.copyWith(
                fontSize: 13,
                color: unread ? AppColors.ink : AppColors.muted,
                fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (unread) ...<Widget>[
            const SizedBox(width: 8),
            Container(
              constraints: const BoxConstraints(minWidth: 20),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.unreadCount > 99 ? '99+' : '${item.unreadCount}',
                semanticsLabel: '${item.unreadCount} tin chưa đọc',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  fontSize: 11,
                  color: AppColors.onDark,
                ),
              ),
            ),
          ],
        ],
      ),
    ],
  );
}
