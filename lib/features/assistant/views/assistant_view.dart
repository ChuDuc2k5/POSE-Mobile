import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../controllers/chat_controller.dart';
import '../controllers/history_controller.dart';
import '../models/chat_models.dart';
import 'handoff_sheet.dart';
import 'history_drawer.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_header.dart';
import 'widgets/chat_message.dart';
import 'widgets/photo_read_card.dart';
import 'widgets/chat_welcome.dart';

class AssistantView extends StatefulWidget {
  const AssistantView({super.key});

  @override
  State<AssistantView> createState() => _AssistantViewState();
}

class _AssistantViewState extends State<AssistantView> {
  final ScrollController _scroll = ScrollController();
  bool _showEnd = false;
  bool _stickToEnd = true;
  bool _userDragging = false;
  bool _endScrollScheduled = false;
  bool _followQuestion = false;
  final GlobalKey _questionKey = GlobalKey();
  int _endScrollFrames = 0;
  double? _lastEndExtent;
  String? _lastUserMessageId;
  bool _wasOpening = false;
  final Set<String> _seenMessageIds = <String>{};
  late final ChatController _chat;
  late final HistoryController _history;

  @override
  void initState() {
    super.initState();
    _chat = context.read<ChatController>();
    _history = context.read<HistoryController>();
    _lastUserMessageId = _newestUserMessageId;
    _wasOpening = _chat.opening;
    _seenMessageIds.addAll(
      _chat.messages.map((ChatMessage message) => message.id),
    );
    _scroll.addListener(_scrollChanged);
    _chat.addListener(_chatChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _history.load().catchError((_) {});
        _chat.recoverLostPhotos().catchError((_) {});
        _requestScrollToEnd();
      }
    });
  }

  @override
  void dispose() {
    _chat.removeListener(_chatChanged);
    _scroll.removeListener(_scrollChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _scrollChanged() {
    if (!_scroll.hasClients) return;
    final double distance =
        _scroll.position.maxScrollExtent - _scroll.position.pixels;
    _stickToEnd = distance <= 120;
    final bool show = distance > 72;
    if (show != _showEnd && mounted) {
      setState(() => _showEnd = show);
    }
  }

  /// The controller adds the user's message and the empty answer together, so
  /// the newest message of all is never the user's own.
  String? get _newestUserMessageId {
    for (final ChatMessage message in _chat.messages.reversed) {
      if (message.role == ChatRole.user) return message.id;
    }
    return null;
  }

  bool get _isNewUserMessage {
    final String? newest = _newestUserMessageId;
    return newest != null && newest != _lastUserMessageId;
  }

  void _chatChanged() {
    final bool openingStarted = _chat.opening && !_wasOpening;
    final bool openingFinished = !_chat.opening && _wasOpening;
    final bool newUserMessage = _isNewUserMessage;
    if (_chat.opening || openingFinished) {
      _seenMessageIds.addAll(
        _chat.messages.map((ChatMessage message) => message.id),
      );
    }
    _wasOpening = _chat.opening;
    _lastUserMessageId = _newestUserMessageId;
    if (_chat.opening || openingFinished) _followQuestion = false;
    if (newUserMessage) {
      _followQuestion = !_chat.opening;
      _userDragging = false;
    }
    if (openingStarted || openingFinished || newUserMessage) {
      _stickToEnd = true;
      if (_showEnd && mounted) setState(() => _showEnd = false);
    }
    if (!_userDragging &&
        (openingStarted ||
            openingFinished ||
            newUserMessage ||
            _stickToEnd ||
            _chat.opening)) {
      _requestScrollToEnd();
    }
  }

  void _startNew() {
    _stickToEnd = true;
    if (_showEnd) setState(() => _showEnd = false);
    _lastUserMessageId = null;
    _seenMessageIds.clear();
    _chat.startNew();
  }

  /// A field inside an answer keeps its place when the keyboard opens.
  bool get _editingAnswer =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<PhotoReadCard>() !=
      null;

  void _requestScrollToEnd() {
    if (_editingAnswer) return;
    if (_userDragging || _endScrollFrames > 0 || _endScrollScheduled) return;
    _endScrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _endScrollScheduled = false;
      if (mounted && !_userDragging) _scrollToEnd();
    });
  }

  void _scrollToEnd() {
    if (!mounted || !_scroll.hasClients || _userDragging) return;
    _endScrollFrames = 10;
    _lastEndExtent = null;
    _chaseScrollToEnd();
  }

  /// While an answer grows, the list follows it only until the question reaches
  /// the top: a long answer is then read from its beginning.
  double get _endTarget {
    final double end = _scroll.position.maxScrollExtent;
    final RenderObject? question = _followQuestion
        ? _questionKey.currentContext?.findRenderObject()
        : null;
    if (question == null || !question.attached) return end;
    final double top =
        RenderAbstractViewport.of(question)
            .getOffsetToReveal(question, 0)
            .offset -
        20;
    return top.clamp(0, end).toDouble();
  }

  void _updateEndButton() {
    final bool show =
        _scroll.position.maxScrollExtent - _scroll.position.pixels > 72;
    if (show != _showEnd) setState(() => _showEnd = show);
  }

  void _chaseScrollToEnd() {
    if (_editingAnswer || !mounted || !_scroll.hasClients || _userDragging) {
      _endScrollFrames = 0;
      return;
    }
    final double extent = _endTarget;
    _scroll.jumpTo(extent);
    _updateEndButton();
    _endScrollFrames--;
    if (_endScrollFrames <= 0) return;
    _lastEndExtent = extent;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients || _userDragging) {
        _endScrollFrames = 0;
        return;
      }
      final double nextExtent = _endTarget;
      final bool stable =
          _lastEndExtent != null &&
          (nextExtent - _lastEndExtent!).abs() < .5 &&
          (nextExtent - _scroll.position.pixels).abs() < .5;
      if (stable) {
        _endScrollFrames = 0;
        _updateEndButton();
        return;
      }
      _chaseScrollToEnd();
    });
  }

  void _pointerDown(PointerDownEvent event) {
    if (event.kind == PointerDeviceKind.touch ||
        event.kind == PointerDeviceKind.stylus) {
      _endScrollFrames = 0;
      _endScrollScheduled = false;
    }
  }

  bool _scrollNotification(Notification notification) {
    if (notification is ScrollStartNotification) {
      if (notification.dragDetails != null) {
        _userDragging = true;
        _endScrollFrames = 0;
      }
    } else if (notification is ScrollEndNotification) {
      _userDragging = false;
      _scrollChanged();
    } else if (notification is ScrollMetricsNotification &&
        _stickToEnd &&
        !_userDragging) {
      _requestScrollToEnd();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[_chat, _history]),
      builder: (BuildContext context, Widget? child) {
        final bool hasMessages = _chat.messages.isNotEmpty;
        return Scaffold(
          backgroundColor: AppColors.bg,
          resizeToAvoidBottomInset: false,
          body: Padding(
            padding: EdgeInsets.only(bottom: bottomInset),
            child: SafeArea(
              child: Column(
                children: <Widget>[
                  ChatHeader(
                    hasMessages: hasMessages,
                    onHistory: () => showHistoryDrawer(context),
                    onNew: _startNew,
                    onHandoff: () => showHandoffSheet(context),
                  ),
                  AnimatedSize(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    alignment: Alignment.topCenter,
                    child: _chat.offline
                        ? const ChatOfflineBanner(
                            key: ValueKey<String>('offline'),
                          )
                        : const SizedBox.shrink(
                            key: ValueKey<String>('online'),
                          ),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: AppMotion.duration(context, AppMotion.medium),
                      child: _chat.opening
                          ? const ChatOpeningSkeleton(
                              key: ValueKey<String>('opening'),
                            )
                          : hasMessages
                          ? _messages()
                          : ChatWelcome(
                              key: const ValueKey<String>('welcome'),
                              chat: _chat,
                              history: _history,
                            ),
                    ),
                  ),
                  // The shell reports the tab bar as bottom padding, so SafeArea
                  // already keeps the composer above it.
                  ChatComposer(controller: _chat),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _messages() {
    final int lastAssistant = _chat.messages.lastIndexWhere(
      (ChatMessage message) => message.role == ChatRole.assistant,
    );
    final int lastUser = _chat.messages.lastIndexWhere(
      (ChatMessage message) => message.role == ChatRole.user,
    );
    final int lastFailed = _chat.messages.lastIndexWhere(
      (ChatMessage message) =>
          message.role == ChatRole.assistant &&
          message.status == ChatStatus.failed,
    );
    return Stack(
      children: <Widget>[
        Listener(
          onPointerDown: _pointerDown,
          child: NotificationListener<Notification>(
            onNotification: _scrollNotification,
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              itemCount: _chat.messages.length,
              itemBuilder: (BuildContext context, int index) {
                final ChatMessage message = _chat.messages[index];
                final bool animate = _seenMessageIds.add(message.id);
                String? selected;
                if (index + 1 < _chat.messages.length &&
                    _chat.messages[index + 1].role == ChatRole.user &&
                    message.choices != null &&
                    message.choices!.options.contains(
                      _chat.messages[index + 1].text,
                    )) {
                  selected = _chat.messages[index + 1].text;
                }
                final Widget view = ChatMessageView(
                  key: ValueKey<String>(message.id),
                  message: message,
                  choicesEnabled:
                      index == lastAssistant && !_chat.busy && selected == null,
                  selectedChoice: selected,
                  lastFailed: index == lastFailed,
                  animate: animate,
                  isLatestAnswer: index == lastAssistant,
                );
                return index == lastUser
                    ? KeyedSubtree(key: _questionKey, child: view)
                    : view;
              },
            ),
          ),
        ),
        Positioned(
          right: 18,
          bottom: 18,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.fast),
            child: _showEnd
                ? MotionIconButton(
                    key: const ValueKey<String>('show-end'),
                    icon: LucideIcons.arrowDown,
                    label: 'Xuống cuối',
                    background: AppColors.surface,
                    onPressed: () {
                      _followQuestion = false;
                      _scrollToEnd();
                    },
                  )
                : const SizedBox.shrink(key: ValueKey<String>('hide-end')),
          ),
        ),
      ],
    );
  }
}
