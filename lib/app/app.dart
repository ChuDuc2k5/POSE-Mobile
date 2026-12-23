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
import 'dependencies.dart';
import 'router.dart';

class TeravaApp extends StatefulWidget {
  const TeravaApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<TeravaApp> createState() => _TeravaAppState();
}

class _TeravaAppState extends State<TeravaApp> {
  late final router = createRouter(widget.dependencies);
  String? _userId;

  @override
  void initState() {
    super.initState();
    _userId = widget.dependencies.sessions.session?.user.id;
    widget.dependencies.sessions.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    final String? nextId = widget.dependencies.sessions.session?.user.id;
    if (!widget.dependencies.sessions.isSignedIn || nextId != _userId) {
      widget.dependencies.favorites.clear();
      widget.dependencies.chat.clear();
      widget.dependencies.history.clear();
      widget.dependencies.profile.clear();
    }
    _userId = nextId;
  }

  @override
  void dispose() {
    widget.dependencies.sessions.removeListener(_sessionChanged);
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
      ],
      child: MaterialApp.router(
        title: 'TERAVA',
        theme: AppTheme.light,
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        builder: (BuildContext context, Widget? child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: const SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarBrightness: Brightness.light,
              statusBarIconBrightness: Brightness.dark,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
