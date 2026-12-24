import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../models/notification.dart';
import '../notification_format.dart';
import 'notification_kind_icon.dart';
import 'swipe_actions.dart';

class NotificationRow extends StatefulWidget {
  const NotificationRow({
    super.key,
    required this.item,
    required this.now,
    required this.open,
    required this.onTap,
    required this.onOpenChanged,
    required this.onRead,
    required this.onDelete,
  });

  final NotificationItem item;
  final DateTime now;
  final bool open;
  final VoidCallback onTap;
  final ValueChanged<bool> onOpenChanged;
  final VoidCallback onRead;
  final VoidCallback onDelete;

  @override
  State<NotificationRow> createState() => _NotificationRowState();
}

class _NotificationRowState extends State<NotificationRow> {
  bool _pressed = false;
  bool _hovered = false;
  bool _focused = false;

  void _activate() {
    HapticFeedback.lightImpact();
    widget.onTap();
  }

  Map<Type, Action<Intent>> get _actions => <Type, Action<Intent>>{
    ActivateIntent: CallbackAction<ActivateIntent>(
      onInvoke: (_) {
        _activate();
        return null;
      },
    ),
  };

  @override
  Widget build(BuildContext context) {
    final NotificationItem item = widget.item;
    final bool unread = item.unread;
    final String relativeTime = notificationRelativeTime(
      item.createdAt,
      widget.now,
    );
    final CustomSemanticsAction deleteAction = CustomSemanticsAction(
      label: 'Xoá',
    );
    final Map<CustomSemanticsAction, VoidCallback> actions =
        <CustomSemanticsAction, VoidCallback>{deleteAction: widget.onDelete};
    if (unread) {
      actions[CustomSemanticsAction(label: 'Đã đọc')] = widget.onRead;
    }
    return Semantics(
      container: true,
      button: true,
      label:
          '${item.title}, ${item.body}, $relativeTime${unread ? ', chưa đọc' : ''}',
      onTap: _activate,
      customSemanticsActions: actions,
      child: ExcludeSemantics(
        child: SwipeActions(
          open: widget.open,
          onOpenChanged: widget.onOpenChanged,
          actions: <SwipeAction>[
            if (unread)
              SwipeAction(
                label: 'Đã đọc',
                color: AppColors.ink,
                onPressed: widget.onRead,
              ),
            SwipeAction(
              label: 'Xoá',
              color: AppColors.accent,
              onPressed: widget.onDelete,
            ),
          ],
          child: _visualRow(context, item, unread),
        ),
      ),
    );
  }

  Widget _visualRow(BuildContext context, NotificationItem item, bool unread) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: FocusableActionDetector(
        actions: _actions,
        onShowFocusHighlight: (bool value) => setState(() => _focused = value),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (widget.open) {
              widget.onOpenChanged(false);
            } else {
              _activate();
            }
          },
          onLongPress: () => widget.onOpenChanged(true),
          child: Pressable(
            onPressedStateChanged: (bool value) =>
                setState(() => _pressed = value),
            child: AnimatedContainer(
              duration: AppMotion.duration(context, AppMotion.fast),
              decoration: BoxDecoration(
                color: unread
                    ? AppColors.surface
                    : (_pressed || _hovered ? AppColors.stone : AppColors.bg),
                border: _focused
                    ? const Border(
                        top: BorderSide(color: AppColors.accent, width: 2),
                      )
                    : null,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  NotificationKindIcon(kind: item.kind),
                  const SizedBox(width: 12),
                  Expanded(child: _copy(item, unread)),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Text(
                        notificationRelativeTime(item.createdAt, widget.now),
                        style: AppTextStyles.caption,
                      ),
                      const SizedBox(height: 8),
                      if (unread)
                        const DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(dimension: 7),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _copy(NotificationItem item, bool unread) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(
            fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          item.body,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
