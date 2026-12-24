import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../auth/models/role.dart';
import '../controllers/push_controller.dart';

class PushPermissionPrompt extends StatefulWidget {
  const PushPermissionPrompt({
    super.key,
    required this.controller,
    required this.router,
    required this.child,
  });

  final PushController controller;
  final GoRouter router;
  final Widget child;

  @override
  State<PushPermissionPrompt> createState() => _PushPermissionPromptState();
}

class _PushPermissionPromptState extends State<PushPermissionPrompt> {
  bool _showing = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_tryShow);
    widget.router.routerDelegate.addListener(_tryShow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryShow());
  }

  void _tryShow() {
    if (!mounted || _showing || !widget.controller.permissionSheetEligible) {
      return;
    }
    final String path =
        widget.router.routerDelegate.currentConfiguration.uri.path;
    final bool home = path == AppRoutePaths.userHome;
    final NavigatorState? navigator =
        widget.router.configuration.navigatorKey.currentState;
    final BuildContext? rootContext = navigator?.context;
    if (!widget.controller.session.isSignedIn ||
        widget.controller.session.role != UserRole.user ||
        !home ||
        navigator == null ||
        rootContext == null ||
        navigator.canPop()) {
      return;
    }
    final NavigatorState rootNavigator = navigator;
    final BuildContext sheetContext = rootContext;
    _showing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted ||
          !sheetContext.mounted ||
          widget.router.routerDelegate.currentConfiguration.uri.path !=
              AppRoutePaths.userHome ||
          rootNavigator.canPop() ||
          !await widget.controller.claimPermissionSheet()) {
        if (mounted) setState(() => _showing = false);
        return;
      }
      if (!sheetContext.mounted) return;
      await showAppSheet<void>(
        sheetContext,
        useRootNavigator: true,
        builder: (BuildContext context) => _PermissionSheet(
          onLater: () => Navigator.of(context).pop(),
          onEnable: () async {
            Navigator.of(context).pop();
            await widget.controller.requestPermission();
          },
        ),
      );
      if (mounted) setState(() => _showing = false);
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_tryShow);
    widget.router.routerDelegate.removeListener(_tryShow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _PermissionSheet extends StatelessWidget {
  const _PermissionSheet({required this.onLater, required this.onEnable});

  final VoidCallback onLater;
  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: CircleAvatar(
              radius: 30,
              backgroundColor: AppColors.accentSoft,
              foregroundColor: AppColors.accent,
              child: const Icon(LucideIcons.bell, size: 28),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Bật thông báo để không lỡ lịch hẹn',
            style: AppTextStyles.heading,
          ),
          const SizedBox(height: 8),
          const Text(
            'TERAVA báo cho bạn khi lịch xem nhà thay đổi, chuyên viên nhắn tin hoặc có căn phù hợp với bạn.',
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 18),
          const _PermissionRow(
            icon: LucideIcons.calendarCheck,
            text: 'Lịch hẹn và nhắc lịch',
            accent: true,
          ),
          const _PermissionRow(
            icon: LucideIcons.messageCircle,
            text: 'Tin nhắn từ chuyên viên',
          ),
          const _PermissionRow(
            icon: LucideIcons.building2,
            text: 'Bất động sản phù hợp',
          ),
          const SizedBox(height: 18),
          PrimaryButton(label: 'Bật thông báo', onPressed: onEnable),
          const SizedBox(height: 4),
          Center(
            child: LinkButton(onPressed: onLater, child: const Text('Để sau')),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.text,
    this.accent = false,
  });

  final IconData icon;
  final String text;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 14,
            backgroundColor: accent ? AppColors.accentSoft : AppColors.stone,
            foregroundColor: accent ? AppColors.accent : AppColors.ink,
            child: Icon(icon, size: 16),
          ),
          const SizedBox(width: AppSpacing.gap),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}
