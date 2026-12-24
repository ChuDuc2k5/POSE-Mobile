import 'dart:async';
import 'dart:typed_data';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/conversation_controller.dart';
import '../../controllers/conversations_controller.dart';
import '../../controllers/message_attachments_controller.dart';
import '../../models/message_models.dart';
import '../../models/message_time.dart';
import 'conversation_composer.dart';
import 'conversation_message_tile.dart';
import 'message_image_viewer.dart';
import 'messages_attach_sheet.dart';
import 'typing_bubble.dart';

part 'conversation_body_attach.dart';

class ConversationBody extends StatefulWidget {
  const ConversationBody({
    super.key,
    required this.controller,
    required this.attachments,
    required this.list,
    required this.sender,
    this.clock,
  });
  final ConversationController controller;
  final MessageAttachmentsController attachments;
  final ConversationsController list;
  final String sender;
  final DateTime Function()? clock;
  @override
  State<ConversationBody> createState() => _ConversationBodyState();
}

/// The history is a reversed list: offset 0 is the newest message. It opens at
/// the bottom, stays there above the keyboard, and older pages are added at the
/// far end without moving what is being read.
class _ConversationBodyState extends State<ConversationBody> {
  final ScrollController _scroll = ScrollController();
  String? _newestId;
  bool _newChip = false;

  @override
  void initState() {
    super.initState();
    _newestId = widget.controller.messages.lastOrNull?.id;
    _scroll.addListener(_scrollChanged);
    widget.controller.addListener(_messagesChanged);
  }

  void _messagesChanged() {
    final ConversationMessage? newest = widget.controller.messages.lastOrNull;
    if (newest == null || newest.id == _newestId) return;
    final bool first = _newestId == null;
    _newestId = newest.id;
    if (first || !_scroll.hasClients) return;
    if (newest.mine) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toBottom());
    } else if (_scroll.offset > 140 && !_newChip) {
      setState(() => _newChip = true);
    }
  }

  void _scrollChanged() {
    if (_scroll.offset < 80 && _newChip) setState(() => _newChip = false);
    if (_scroll.position.extentAfter < 200 &&
        widget.controller.olderError == null) {
      unawaited(widget.controller.older());
    }
  }

  void _toBottom() {
    if (!mounted) return;
    if (_newChip) setState(() => _newChip = false);
    if (!_scroll.hasClients || _scroll.offset == 0) return;
    unawaited(
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: AppMotion.standard,
      ),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_messagesChanged);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: <Widget>[
      Expanded(
        child: Stack(
          children: <Widget>[
            Positioned.fill(child: _history()),
            if (_newChip)
              Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: Center(
                  child: Pressable(
                    child: ActionChip(
                      avatar: const Icon(
                        LucideIcons.arrowDown,
                        size: 16,
                        color: AppColors.onDark,
                      ),
                      label: const Text('Tin nhắn mới'),
                      labelStyle: AppTextStyles.label.copyWith(
                        color: AppColors.onDark,
                      ),
                      backgroundColor: AppColors.ink,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      onPressed: _toBottom,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      ConversationComposer(
        initialText: widget.list.drafts[widget.controller.id] ?? '',
        onChanged: (value) {
          widget.list.drafts[widget.controller.id] = value;
          if (value.trim().isNotEmpty) widget.controller.customerTyping();
        },
        onSend: (value) => unawaited(widget.controller.send(value)),
        onAttach: _attach,
      ),
    ],
  );

  Widget _history() {
    final ConversationController state = widget.controller;
    if (state.messages.isEmpty) {
      if (state.loading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                state.error ?? 'Hãy gửi lời chào tới chuyên viên của bạn.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              if (state.error != null)
                LinkButton(
                  onPressed: state.refresh,
                  child: const Text('Thử lại'),
                ),
            ],
          ),
        ),
      );
    }
    final int typing = state.typing ? 1 : 0;
    final bool top = state.paging || state.olderError != null;
    final int count = state.messages.length;
    return Align(
      alignment: Alignment.topCenter,
      child: ListView.builder(
        controller: _scroll,
        reverse: true,
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: count + typing + (top ? 1 : 0),
        itemBuilder: (context, position) {
          if (position < typing) return const TypingBubble();
          final int index = count - 1 - (position - typing);
          return index < 0 ? _olderRow(state) : _message(state, index);
        },
      ),
    );
  }

  Widget _olderRow(ConversationController state) => Center(
    child: state.olderError == null
        ? const Padding(
            padding: EdgeInsets.all(12),
            child: SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          )
        : LinkButton(
            onPressed: state.older,
            child: Text(
              '${state.olderError} · Thử lại',
              textAlign: TextAlign.center,
            ),
          ),
  );

  Widget _message(ConversationController state, int index) {
    final ConversationMessage message = state.messages[index];
    final DateTime now = (widget.clock ?? DateTime.now)();
    final bool separator =
        index == 0 ||
        !sameVietnamDay(state.messages[index - 1].createdAt, message.createdAt);
    return Column(
      key: ValueKey<String>(message.id),
      children: <Widget>[
        if (separator)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: <Widget>[
                const Expanded(child: Divider(color: AppColors.line)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    daySeparator(message.createdAt, now),
                    style: AppTextStyles.mono(),
                  ),
                ),
                const Expanded(child: Divider(color: AppColors.line)),
              ],
            ),
          ),
        ConversationMessageTile(
          message: message,
          controller: state,
          now: now,
          onImage: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MessageImageViewer(
                message: message,
                sender: message.mine ? 'Bạn' : widget.sender,
                controller: state,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
