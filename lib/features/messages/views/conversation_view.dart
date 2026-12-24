import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/pressable.dart';
import '../../appointment/services/appointment_service.dart';
import '../../property/services/property_service.dart';
import '../../property/models/property_format.dart';
import '../../property/views/widgets/property_image.dart';
import '../controllers/conversation_cards_controller.dart';
import '../controllers/conversation_controller.dart';
import '../controllers/conversations_controller.dart';
import '../controllers/message_attachments_controller.dart';
import '../models/message_models.dart';
import '../services/messages_realtime.dart';
import '../services/messages_service.dart';
import '../../appointment/views/widgets/advisor_avatar.dart';
import 'widgets/conversation_body.dart';

class ConversationView extends StatefulWidget {
  const ConversationView({super.key, required this.id, this.clock});
  final String id;
  final DateTime Function()? clock;
  @override
  State<ConversationView> createState() => _ConversationViewState();
}

class _ConversationViewState extends State<ConversationView>
    with WidgetsBindingObserver {
  final Object _screenKey = Object();
  late final ConversationController _controller;
  late final ConversationsController _list;
  late final ConversationCardsController _cards;
  late final MessageAttachmentsController _attachments;
  late final MessagesRealtimeOwner _owner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _list = context.read<ConversationsController>();
    _owner = context.read<MessagesRealtimeOwner>();
    final MessagesService service = context.read<MessagesService>();
    _controller = ConversationController(
      widget.id,
      service,
      clock: widget.clock,
      owner: _owner,
      onRead: () => _list.markRead(widget.id),
      onSent: (message) => _list.upsertMessage(widget.id, message, open: true),
    );
    _cards = ConversationCardsController(
      context.read<PropertyService>(),
      context.read<AppointmentService>(),
    );
    _attachments = MessageAttachmentsController(service);
    _owner.enter(
      _screenKey,
      reload: _controller.refresh,
      conversationId: widget.id,
    );
    unawaited(_list.findItem(widget.id));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool current = ModalRoute.of(context)?.isCurrent ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _owner.setVisible(_screenKey, current);
      _controller.setVisible(current);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _owner.setForeground(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed && _controller.visible) {
      unawaited(_controller.markRead());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _owner.leave(_screenKey);
    _controller.dispose();
    _cards.dispose();
    _attachments.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ConversationItem? item = context
        .watch<ConversationsController>()
        .item(widget.id);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ConversationController>.value(
          value: _controller,
        ),
        ChangeNotifierProvider<ConversationCardsController>.value(
          value: _cards,
        ),
      ],
      child: Consumer<ConversationController>(
        builder: (context, state, _) {
          return Scaffold(
            backgroundColor: AppColors.bg,
            body: SafeArea(
              bottom: false,
              child: Column(
                children: <Widget>[
                  _header(_name(item)),
                  if (state.unavailable)
                    Expanded(child: _unavailable())
                  else ...<Widget>[
                    if (item?.propertyId != null) _propertyStrip(item!),
                    Expanded(
                      child: ConversationBody(
                        controller: state,
                        attachments: _attachments,
                        list: _list,
                        sender: _name(item),
                        clock: widget.clock,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _name(ConversationItem? item) =>
      item == null || item.name.trim().isEmpty
      ? 'Chuyên viên TERAVA'
      : item.name;

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      goToMessages(context);
    }
  }

  Widget _header(String name) => Container(
    padding: const EdgeInsets.fromLTRB(12, 6, 16, 8),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: <Widget>[
        MotionIconButton(
          label: 'Quay lại',
          icon: LucideIcons.arrowLeft,
          onPressed: _back,
        ),
        const SizedBox(width: 10),
        AdvisorAvatar(name: name, radius: 18),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(fontSize: 15),
              ),
              Text(
                'Chuyên viên TERAVA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _propertyStrip(ConversationItem item) {
    final String id = item.propertyId!;
    _cards.home(id);
    return AnimatedBuilder(
      animation: _cards,
      builder: (context, _) {
        final detail = _cards.homes[id];
        final String? cover = detail?.item.coverId;
        final String title = <String>[
          detail?.item.name ?? item.propertyName ?? 'Bất động sản',
          if (detail != null) priceLabel(detail.item),
        ].join(' · ');
        return Pressable(
          child: Material(
            color: AppColors.stone,
            child: InkWell(
              onTap: () => openProperty(context, id),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: <Widget>[
                    if (cover != null)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: SizedBox.square(
                          dimension: 36,
                          child: PropertyImage(
                            _cards.imageUrl(cover),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text('ĐANG TRAO ĐỔI VỀ', style: AppTextStyles.mono()),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.label,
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
      },
    );
  }

  Widget _unavailable() => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(
            'Cuộc trò chuyện không còn khả dụng.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 16),
          SecondaryButton(label: 'Quay lại', onPressed: _back),
        ],
      ),
    ),
  );
}
