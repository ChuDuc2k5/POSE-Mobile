import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../core/theme/app_theme.dart';
import '../core/storage/secure_store.dart';
import '../features/appointment/services/appointment_service.dart';
import '../features/auth/controllers/session_controller.dart';
import '../features/property/controllers/favorites_controller.dart';
import '../features/property/services/property_service.dart';
import '../features/assistant/controllers/chat_controller.dart';
import '../features/assistant/controllers/history_controller.dart';
import '../features/assistant/services/assistant_service.dart';
import '../features/account/controllers/profile_controller.dart';
import '../features/account/services/account_service.dart';
import '../features/notifications/controllers/notifications_controller.dart';
import '../features/push/controllers/push_controller.dart';
import '../features/push/services/push_messaging.dart';
import '../features/push/services/push_settings_launcher.dart';
import '../features/push/views/in_app_banner.dart';
import '../features/push/views/push_permission_prompt.dart';
import '../features/notifications/views/notification_navigation.dart';
import '../features/notifications/models/notification_target.dart';
import 'dependencies.dart';
import 'router.dart';
import '../features/inquiry/services/inquiry_service.dart';
import '../features/recent/controllers/recently_viewed_controller.dart';
import '../features/messages/controllers/conversations_controller.dart';
import '../features/messages/services/messages_service.dart';
import '../features/messages/services/messages_realtime.dart';

class TeravaApp extends StatefulWidget {
  const TeravaApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<TeravaApp> createState() => _TeravaAppState();
}

class _TeravaAppState extends State<TeravaApp> {
  late final router = createRouter(widget.dependencies);
  String? _userId;
  late final VoidCallback _messageBadgeListener;

  @override
  void initState() {
    super.initState();
    _userId = widget.dependencies.sessions.session?.user.id;
    widget.dependencies.sessions.addListener(_sessionChanged);
    _messageBadgeListener = () {
      if (widget.dependencies.conversations.badgeLoaded) {
        widget.dependencies.notifications.setUnreadMessages(
          widget.dependencies.conversations.unreadCount,
        );
      }
    };
    widget.dependencies.conversations.addListener(_messageBadgeListener);
    widget.dependencies.conversations.bindRealtime(
      widget.dependencies.messagesOwner,
    );
    if (widget.dependencies.sessions.isSignedIn) {
      widget.dependencies.messagesOwner.signIn();
    }
    widget.dependencies.sessions.beforeSignOut = () async {
      widget.dependencies.messagesOwner.signOut();
      await widget.dependencies.push.beforeSignOut();
    };
    widget.dependencies.push.setTargetOpener((target) async {
      openNotificationTarget(router, target);
    });
    widget.dependencies.push.addListener(_suppressMessageBanner);
    widget.dependencies.push.start();
  }

  void _suppressMessageBanner() {
    final banner = widget.dependencies.push.banner;
    if (banner == null) return;
    final target = NotificationTarget.fromData(banner.data);
    if (target != null &&
        (target.screen == 'conversation' || target.screen == 'message') &&
        widget.dependencies.messagesOwner.isConversationVisible(target.id)) {
      widget.dependencies.push.dismissBanner();
    }
  }

  void _sessionChanged() {
    final String? nextId = widget.dependencies.sessions.session?.user.id;
    if (!widget.dependencies.sessions.isSignedIn || nextId != _userId) {
      widget.dependencies.favorites.clear();
      widget.dependencies.chat.clear();
      widget.dependencies.history.clear();
      widget.dependencies.profile.clear();
      widget.dependencies.recent.signedOut();
      widget.dependencies.conversations.clear();
      widget.dependencies.messages.clearImageBudget();
      widget.dependencies.notifications.clear();
      widget.dependencies.messagesOwner.signOut();
    }
    if (widget.dependencies.sessions.isSignedIn) {
      widget.dependencies.messagesOwner.signIn();
    }
    _userId = nextId;
  }

  @override
  void dispose() {
    widget.dependencies.sessions.removeListener(_sessionChanged);
    widget.dependencies.messagesOwner.signOut();
    widget.dependencies.conversations.removeListener(_messageBadgeListener);
    widget.dependencies.push.removeListener(_suppressMessageBanner);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<SessionController>.value(
          value: widget.dependencies.sessions,
        ),
        ChangeNotifierProvider<FavoritesController>.value(
          value: widget.dependencies.favorites,
        ),
        Provider<AppointmentService>.value(
          value: widget.dependencies.appointments,
        ),
        Provider<InquiryService>.value(value: widget.dependencies.inquiries),
        ChangeNotifierProvider<RecentlyViewedController>.value(
          value: widget.dependencies.recent,
        ),
        ChangeNotifierProvider<ConversationsController>.value(
          value: widget.dependencies.conversations,
        ),
        Provider<MessagesService>.value(value: widget.dependencies.messages),
        Provider<MessagesRealtimeOwner>.value(
          value: widget.dependencies.messagesOwner,
        ),
        Provider<PropertyService>.value(value: widget.dependencies.properties),
        Provider<SecureStore>.value(value: widget.dependencies.store),
        Provider<AssistantService>.value(value: widget.dependencies.assistant),
        ChangeNotifierProvider<ChatController>.value(
          value: widget.dependencies.chat,
        ),
        ChangeNotifierProvider<HistoryController>.value(
          value: widget.dependencies.history,
        ),
        Provider<AccountService>.value(value: widget.dependencies.account),
        ChangeNotifierProvider<ProfileController>.value(
          value: widget.dependencies.profile,
        ),
        ChangeNotifierProvider<NotificationsController>.value(
          value: widget.dependencies.notifications,
        ),
        ChangeNotifierProvider<PushController>.value(
          value: widget.dependencies.push,
        ),
        Provider<PushMessaging>.value(value: widget.dependencies.pushMessaging),
        Provider<PushSettingsLauncher>.value(
          value: widget.dependencies.pushSettingsLauncher,
        ),
      ],
      child: MaterialApp.router(
        title: 'TERAVA',
        theme: AppTheme.light,
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        builder: (BuildContext context, Widget? child) {
          final Widget surface = InAppBanner(
            controller: widget.dependencies.push,
            child: child ?? const SizedBox.shrink(),
          );
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarBrightness: Brightness.light,
              statusBarIconBrightness: Brightness.dark,
            ),
            child: PushPermissionPrompt(
              controller: widget.dependencies.push,
              router: router,
              child: surface,
            ),
          );
        },
      ),
    );
  }
}
