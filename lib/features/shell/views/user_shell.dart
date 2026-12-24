import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'widgets/bottom_nav.dart';
import '../../assistant/controllers/chat_controller.dart';
import '../../notifications/controllers/notifications_controller.dart';
import '../../../core/theme/app_motion.dart';
import '../../messages/services/messages_realtime.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> with WidgetsBindingObserver {
  DateTime? _lastCountLoad;
  late final MessagesRealtimeOwner _messagesOwner;
  bool _onTop = true;

  @override
  void initState() {
    super.initState();
    _messagesOwner = context.read<MessagesRealtimeOwner>();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadCounts(force: true);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while a page such as a listing covers the tabs.
    _onTop = ModalRoute.of(context)?.isCurrent ?? true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncMessages());
  }

  @override
  void didUpdateWidget(covariant UserShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMessages();
    if (oldWidget.navigationShell.currentIndex != 1 &&
        widget.navigationShell.currentIndex == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadCounts(force: true);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final bool foreground = state == AppLifecycleState.resumed;
    _messagesOwner.setForeground(foreground);
    if (foreground) _loadCounts();
  }

  void _syncMessages() {
    if (!mounted) return;
    _messagesOwner.setSelected(
      _onTop && widget.navigationShell.currentIndex == 3,
    );
  }

  void _loadCounts({bool force = false}) {
    if (!mounted) return;
    final DateTime now = context.read<NotificationsController>().now;
    if (!force &&
        _lastCountLoad != null &&
        now.difference(_lastCountLoad!) < const Duration(seconds: 30)) {
      return;
    }
    _lastCountLoad = now;
    unawaited(context.read<NotificationsController>().refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messagesOwner.setSelected(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final int index = widget.navigationShell.currentIndex;
    final bool hideNav =
        MediaQuery.viewInsetsOf(context).bottom > 0 ||
        (index == 2 && context.watch<ChatController>().messages.isNotEmpty);
    return PopScope<Object?>(
      canPop: index == 0,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (!didPop && index != 0) {
          widget.navigationShell.goBranch(0);
        }
      },
      child: Scaffold(
        extendBody: true,
        body: widget.navigationShell,
        bottomNavigationBar: IgnorePointer(
          ignoring: hideNav,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.medium),
            transitionBuilder: (child, animation) {
              final Animation<Offset> slide = Tween<Offset>(
                begin: const Offset(0, .18),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: hideNav
                // Keeps the page clear of the phone's own navigation strip.
                ? SizedBox(
                    key: const ValueKey<String>('hidden-nav'),
                    height: MediaQuery.paddingOf(context).bottom,
                  )
                : BottomNav(
                    key: const ValueKey<String>('visible-nav'),
                    index: index,
                    badges: <int, int?>{
                      1: context.watch<NotificationsController>().unreadCount,
                      3: context
                          .watch<NotificationsController>()
                          .unreadMessages,
                    },
                    onSelected: (int value) => widget.navigationShell.goBranch(
                      value,
                      initialLocation: value == index,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
