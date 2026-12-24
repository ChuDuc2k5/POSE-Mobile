import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../controllers/chat_controller.dart';
import '../../controllers/history_controller.dart';
import '../../models/chat_models.dart';
import 'history_drawer_states.dart';

class HistoryDrawerBody extends StatelessWidget {
  const HistoryDrawerBody({
    super.key,
    required this.history,
    required this.onNotice,
  });
  final HistoryController history;
  final ValueChanged<String> onNotice;

  @override
  Widget build(BuildContext context) {
    if (history.loading && history.items.isEmpty) {
      return const HistorySkeleton();
    }
    if (history.error != null && history.items.isEmpty) {
      return HistoryErrorState(history.error!);
    }
    if (history.items.isEmpty) {
      return const Center(child: Text('Chưa có cuộc trò chuyện nào.'));
    }
    return Column(
      children: <Widget>[
        if (history.error != null)
          Material(
            color: AppColors.stone,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(history.error!, maxLines: 2)),
                  SizedBox(
                    width: 90,
                    child: SecondaryButton(
                      label: 'Thử lại',
                      onPressed: history.load,
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: HistoryDrawerRows(history: history, onNotice: onNotice),
        ),
      ],
    );
  }
}

class HistoryDrawerRows extends StatefulWidget {
  const HistoryDrawerRows({
    super.key,
    required this.history,
    required this.onNotice,
  });
  final HistoryController history;
  final ValueChanged<String> onNotice;

  @override
  State<HistoryDrawerRows> createState() => _HistoryDrawerRowsState();
}

class _HistoryDrawerRowsState extends State<HistoryDrawerRows> {
  HistoryRowState? _openRow;

  void _opened(HistoryRowState row) {
    if (!identical(_openRow, row)) _openRow?.close();
    _openRow = row;
  }

  void _forgot(HistoryRowState row) {
    if (identical(_openRow, row)) _openRow = null;
  }

  void _close() => _openRow?.close();

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
        onNotification: (ScrollNotification notification) {
          if (notification is ScrollStartNotification) _close();
          return false;
        },
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: _close,
          child: ListView(
            children: widget.history
                .groups()
                .expand(
                  (HistoryGroup group) => <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                      child: Text(
                        group.label,
                        style: AppTextStyles.mono(
                          color: AppColors.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    ...group.items.map(
                      (ChatSessionSummary item) => HistoryRow(
                        key: ValueKey<String>(item.id),
                        item: item,
                        onOpened: _opened,
                        onDisposed: _forgot,
                        onNotice: widget.onNotice,
                      ),
                    ),
                  ],
                )
                .toList(growable: false),
          ),
        ),
      );
}

class HistoryRow extends StatefulWidget {
  const HistoryRow({
    super.key,
    required this.item,
    required this.onOpened,
    required this.onDisposed,
    required this.onNotice,
  });
  final ChatSessionSummary item;
  final void Function(HistoryRowState row) onOpened;
  final void Function(HistoryRowState row) onDisposed;
  final ValueChanged<String> onNotice;

  @override
  State<HistoryRow> createState() => HistoryRowState();
}

class HistoryRowState extends State<HistoryRow>
    with SingleTickerProviderStateMixin {
  static const double _openWidth = 208;
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.duration(context, AppMotion.fast),
    lowerBound: 0,
    upperBound: _openWidth,
  );
  bool _actionsVisible = false;

  bool get isOpen => _controller.value > _openWidth / 3;

  void close() {
    if (!mounted) return;
    if (_actionsVisible) setState(() => _actionsVisible = false);
    _controller.animateTo(0, curve: Curves.easeOutCubic);
  }

  void _open() {
    if (!mounted) return;
    widget.onOpened(this);
    if (!_actionsVisible) setState(() => _actionsVisible = true);
    _controller.animateTo(_openWidth, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    widget.onDisposed(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HistoryController history = context.read<HistoryController>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: SizedBox(
        height: 70,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.stone,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            alignment: Alignment.centerRight,
            children: <Widget>[
              AnimatedBuilder(
                animation: _controller,
                builder: (BuildContext context, Widget? child) => Visibility(
                  visible:
                      _actionsVisible && _controller.value >= _openWidth / 3,
                  child: IgnorePointer(
                    ignoring: _controller.value < _openWidth / 3,
                    child: child,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      DrawerAction(
                        icon: widget.item.pinned
                            ? LucideIcons.bookmarkX
                            : LucideIcons.bookmarkPlus,
                        label: widget.item.pinned ? 'Bỏ ghim' : 'Ghim',
                        onPressed: () async {
                          await history.togglePin(widget.item.id);
                          close();
                        },
                      ),
                      DrawerAction(
                        icon: LucideIcons.trash2,
                        label: 'Xoá',
                        accent: true,
                        onPressed: () async {
                          close();
                          await confirmHistoryDelete(
                            context,
                            widget.item,
                            history,
                            onNotice: widget.onNotice,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _controller,
                builder: (BuildContext context, Widget? child) =>
                    Transform.translate(
                      offset: Offset(-_controller.value, 0),
                      child: child,
                    ),
                child: _rowContent(context, history),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rowContent(BuildContext context, HistoryController history) {
    final ChatController chat = context.read<ChatController>();
    final bool current = chat.sessionId == widget.item.id;
    return Semantics(
      container: true,
      button: true,
      selected: current,
      child: HoverLift(
        child: Pressable(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (DragUpdateDetails details) {
              if (!mounted) return;
              _controller.value = (_controller.value - details.delta.dx).clamp(
                0,
                _openWidth,
              );
            },
            onHorizontalDragEnd: (DragEndDetails details) {
              if (_controller.value > _openWidth / 3 ||
                  (details.primaryVelocity ?? 0) < -250) {
                _open();
              } else {
                close();
              }
            },
            onTap: () {
              if (isOpen) {
                close();
                return;
              }
              close();
              chat.open(widget.item.id);
              Navigator.of(context).pop();
            },
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: current
                      ? AppColors.accent.withValues(alpha: .35)
                      : AppColors.line,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          widget.item.title.isEmpty
                              ? 'Cuộc trò chuyện'
                              : widget.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(fontSize: 14),
                        ),
                        Text(
                          displayHistoryTime(
                            widget.item.updatedAt,
                            history.now,
                          ),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  MotionIconButton(
                    icon: LucideIcons.ellipsis,
                    label: 'Tuỳ chọn',
                    onPressed: () => showHistoryOptions(
                      context,
                      widget.item,
                      history,
                      onNotice: widget.onNotice,
                    ),
                    size: 44,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DrawerAction extends StatelessWidget {
  const DrawerAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accent = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool accent;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: HoverLift(
      child: Pressable(
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 92,
            height: 62,
            margin: const EdgeInsets.only(left: 4),
            decoration: BoxDecoration(
              color: accent ? AppColors.accent : AppColors.surface,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  icon,
                  size: 18,
                  color: accent ? AppColors.onDark : AppColors.ink,
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: accent ? AppColors.onDark : AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> showHistoryOptions(
  BuildContext context,
  ChatSessionSummary item,
  HistoryController history, {
  required ValueChanged<String> onNotice,
}) => showAppSheet<void>(
  context,
  builder: (BuildContext sheet) => Column(
    children: <Widget>[
      SecondaryButton(
        label: item.pinned ? 'Bỏ ghim' : 'Ghim',
        onPressed: () {
          history.togglePin(item.id);
          Navigator.pop(sheet);
        },
      ),
      const SizedBox(height: 8),
      PrimaryButton(
        label: 'Xoá',
        onPressed: () {
          Navigator.pop(sheet);
          confirmHistoryDelete(context, item, history, onNotice: onNotice);
        },
      ),
      const SizedBox(height: 16),
    ],
  ),
);

Future<void> confirmHistoryDelete(
  BuildContext drawerContext,
  ChatSessionSummary item,
  HistoryController history, {
  required ValueChanged<String> onNotice,
}) async {
  // The row leaves the list at once, so its context is gone after the delete.
  final ChatController chat = drawerContext.read<ChatController>();
  final bool? confirmed = await showAppSheet<bool>(
    drawerContext,
    builder: (BuildContext sheet) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Text('Xoá cuộc trò chuyện này?', style: AppTextStyles.heading),
        const SizedBox(height: 16),
        SecondaryButton(
          label: 'Huỷ',
          onPressed: () => Navigator.pop(sheet, false),
        ),
        const SizedBox(height: 8),
        PrimaryButton(
          label: 'Xoá',
          onPressed: () => Navigator.pop(sheet, true),
        ),
        const SizedBox(height: 16),
      ],
    ),
  );
  if (confirmed != true) return;
  if (chat.sessionId == item.id) await chat.stop();
  final String? error = await history.delete(item.id);
  if (error == null) {
    if (chat.sessionId == item.id) chat.startNew();
    return;
  }
  onNotice(error);
}
