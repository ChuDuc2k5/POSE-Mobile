import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../features/auth/controllers/session_controller.dart';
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

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionController>.value(
      value: widget.dependencies.sessions,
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
