import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/pressable.dart';
import '../controllers/conversations_controller.dart';
import '../models/message_models.dart';
import '../services/messages_realtime.dart';
import 'start_conversation.dart';
import 'widgets/conversation_row.dart';

class MessagesView extends StatefulWidget {
  const MessagesView({super.key, this.clock});
  final DateTime Function()? clock;

  @override
  State<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<MessagesView> {
  final TextEditingController _search = TextEditingController();
  final Object _screenKey = Object();
  late final ConversationsController _controller;
  late final MessagesRealtimeOwner _owner;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ConversationsController>();
    _owner = context.read<MessagesRealtimeOwner>();
    _owner.enter(_screenKey, reload: _controller.refresh);
  }

  @override
  void dispose() {
    _owner.leave(_screenKey);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ConversationsController state = context
        .watch<ConversationsController>();
    final List<ConversationItem> rows = _searching
        ? state.search(_search.text)
        : state.items;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _header(),
            _assistant(),
            Expanded(child: _content(state, rows)),
          ],
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
    child: Row(
      children: <Widget>[
        Expanded(
          child: _searching
              ? TextField(
                  controller: _search,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  style: AppTextStyles.body.copyWith(color: AppColors.ink),
                  decoration: const InputDecoration(
                    hintText: 'Tìm tin nhắn',
                    filled: false,
                    isDense: true,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                )
              : Text(
                  'Tin nhắn',
                  style: AppTextStyles.heading.copyWith(fontSize: 23),
                ),
        ),
        MotionIconButton(
          label: _searching ? 'Đóng tìm kiếm' : 'Tìm kiếm',
          icon: _searching ? LucideIcons.x : LucideIcons.search,
          onPressed: () => setState(() {
            _searching = !_searching;
            _search.clear();
          }),
        ),
      ],
    ),
  );

  Future<void> _pullToRefresh(ConversationsController state) async {
    await state.refresh(reset: true);
    if (!mounted || state.error == null || state.items.isEmpty) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(state.error!)));
  }

  Widget _content(ConversationsController state, List<ConversationItem> rows) {
    if (state.loading && state.items.isEmpty) {
      return ListView.builder(
        padding: EdgeInsets.only(
          bottom: 96 + MediaQuery.paddingOf(context).bottom,
        ),
        itemCount: 4,
        itemBuilder: (_, _) => const Padding(
          padding: EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              CircleAvatar(radius: 24, backgroundColor: AppColors.stone),
              SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ColoredBox(color: AppColors.stone),
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (state.error != null && state.items.isEmpty) {
      return _message(state.error!, retry: state.refresh);
    }
    return RefreshIndicator(
      onRefresh: () => _pullToRefresh(state),
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification.metrics.extentAfter < 200 &&
              state.hasMore &&
              state.pageError == null &&
              !_searching) {
            state.loadMore();
          }
          return false;
        },
        child: rows.isEmpty
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 96 + MediaQuery.paddingOf(context).bottom,
                ),
                children: <Widget>[
                  SizedBox(height: MediaQuery.sizeOf(context).height * .15),
                  if (state.items.isEmpty)
                    _empty()
                  else
                    const Center(
                      child: Text(
                        'Không tìm thấy cuộc trò chuyện',
                        style: AppTextStyles.body,
                      ),
                    ),
                ],
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 96 + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount:
                    rows.length +
                    (state.paging || state.pageError != null ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == rows.length) {
                    return state.pageError == null
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          )
                        : LinkButton(
                            onPressed: state.loadMore,
                            child: Text('${state.pageError} · Thử lại'),
                          );
                  }
                  return Entrance(
                    key: ValueKey<String>(rows[index].id),
                    child: ConversationRow(
                      item: rows[index],
                      now: (widget.clock ?? DateTime.now)(),
                      onTap: () => openConversation(context, rows[index].id),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _assistant() => Pressable(
    child: Material(
      color: AppColors.stone,
      child: InkWell(
        onTap: () => goToAssistant(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: <Widget>[
              const CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.ink,
                child: Icon(LucideIcons.sparkles, color: AppColors.onDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Trợ lý TERAVA AI',
                      style: AppTextStyles.label.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Hỏi về dự án, giá, pháp lý',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const Icon(
                LucideIcons.chevronRight,
                size: 18,
                color: AppColors.muted,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _empty() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 32),
    child: Column(
      children: <Widget>[
        const CircleAvatar(
          radius: 40,
          backgroundColor: AppColors.stone,
          child: Icon(
            LucideIcons.messageCircle,
            size: 30,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Chưa có cuộc trò chuyện nào',
          textAlign: TextAlign.center,
          style: AppTextStyles.label.copyWith(fontSize: 16),
        ),
        const SizedBox(height: 8),
        const Text(
          'Đặt lịch xem nhà hoặc gửi yêu cầu tư vấn để được kết nối với chuyên viên TERAVA.',
          textAlign: TextAlign.center,
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          label: 'Bắt đầu trò chuyện với chuyên viên',
          onPressed: () => startConversation(context),
        ),
      ],
    ),
  );

  Widget _message(String message, {required VoidCallback retry}) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
        ),
        LinkButton(onPressed: retry, child: const Text('Thử lại')),
      ],
    ),
  );
}
