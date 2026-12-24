import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_sheet.dart';
import '../controllers/chat_controller.dart';
import '../controllers/voice_controller.dart';
import '../services/voice_service.dart';
import 'widgets/voice_actions.dart';
import 'widgets/voice_content.dart';
import 'widgets/voice_header.dart';

class VoiceView extends StatefulWidget {
  const VoiceView({
    super.key,
    this.chatController,
    this.engine,
    this.timerFactory,
  });

  final ChatController? chatController;
  final VoiceEngine? engine;
  final TimerFactory? timerFactory;

  @override
  State<VoiceView> createState() => _VoiceViewState();
}

class _VoiceViewState extends State<VoiceView> with WidgetsBindingObserver {
  bool _sheetShown = false;
  NavigatorState? _sheetNavigator;
  VoiceController? _voiceController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _startVoice();
    });
  }

  Future<void> _startVoice() async {
    final VoiceController? controller = _voiceController;
    if (controller == null || !mounted) return;
    if (await controller.hasPermission()) {
      await controller.prepare();
    } else {
      await _showPermissionSheet();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final VoiceController? controller = _voiceController;
    if (controller == null) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      controller.pauseForLifecycle();
    } else if (state == AppLifecycleState.resumed) {
      controller.resumeAfterLifecycle();
    }
  }

  @override
  void dispose() {
    if (_sheetShown && _sheetNavigator?.mounted == true) {
      _sheetNavigator!.pop();
    }
    _sheetNavigator = null;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _showPermissionSheet() async {
    if (_sheetShown || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _sheetShown = true;
    _sheetNavigator = Navigator.of(context);
    final bool? accepted = await showAppSheet<bool>(
      context,
      builder: (BuildContext sheetContext) => VoicePermissionSheet(
        onContinue: () => Navigator.of(sheetContext).pop(true),
      ),
    );
    _sheetShown = false;
    if (!mounted) return;
    if (accepted == true) {
      await _voiceController?.prepare();
    } else {
      _voiceController?.pauseBeforePermission();
    }
  }

  Future<void> _continueVoice() async {
    final VoiceController? controller = _voiceController;
    if (controller == null) return;
    if (await controller.hasPermission()) {
      await controller.continueListening();
    } else {
      await _showPermissionSheet();
    }
  }

  Future<void> _retryPermission() async {
    await _voiceController?.retryPermission();
  }

  void _backToChat() {
    final GoRouter router = GoRouter.of(context);
    if (router.canPop()) {
      router.pop();
    } else {
      router.go(AppRoutePaths.assistant);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ChatController chat =
        widget.chatController ?? context.read<ChatController>();
    return ChangeNotifierProvider<VoiceController>(
      create: (_) => VoiceController(
        chat,
        engine: widget.engine,
        timerFactory: widget.timerFactory,
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarBrightness: Brightness.dark,
          statusBarIconBrightness: Brightness.light,
        ),
        child: Scaffold(
          backgroundColor: AppColors.deep,
          body: SafeArea(
            child: Consumer<VoiceController>(
              builder: (BuildContext context, VoiceController controller, _) {
                _voiceController = controller;
                return Column(
                  children: <Widget>[
                    VoiceHeader(
                      onBack: _backToChat,
                      listening: controller.isListening,
                    ),
                    Expanded(
                      child: VoiceContent(
                        controller: controller,
                        onBack: _backToChat,
                        onRetryPermission: _retryPermission,
                        onContinue: _continueVoice,
                      ),
                    ),
                    VoiceBottomActions(
                      controller: controller,
                      onBack: _backToChat,
                      onContinue: _continueVoice,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
