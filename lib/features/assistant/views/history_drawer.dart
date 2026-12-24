import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/motion_icon_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../controllers/chat_controller.dart';
import '../controllers/history_controller.dart';
import 'widgets/history_drawer_states.dart';
import 'widgets/history_drawer_widgets.dart';

Future<void> showHistoryDrawer(BuildContext context) => showGeneralDialog<void>(
  context: context,
  useRootNavigator: true,
  barrierDismissible: true,
  barrierLabel: 'Đóng lịch sử',
  barrierColor: Colors.black38,
  transitionDuration: AppMotion.duration(context, AppMotion.medium),
  pageBuilder: (
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
  ) => const _HistoryDrawer(),
  transitionBuilder:
      (
        BuildContext context,
        Animation<double> animation,
        Animation<double> secondary,
        Widget child,
      ) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(-1, 0), end: Offset.zero)
              .animate(
                CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
              ),
          child: child,
        ),
      ),
);

class _HistoryDrawer extends StatefulWidget {
  const _HistoryDrawer();
  @override
  State<_HistoryDrawer> createState() => _HistoryDrawerState();
}

class _HistoryDrawerState extends State<_HistoryDrawer> {
  String? _notice;
  Timer? _noticeTimer;
  double _dragged = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final HistoryController history = context.read<HistoryController>();
      if (!history.loading && history.items.isEmpty && history.error == null) {
        history.load();
      }
    });
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  void _showNotice(String message) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    setState(() => _notice = message);
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _notice = null);
    });
  }

  void _dismissNotice() {
    _noticeTimer?.cancel();
    if (mounted) setState(() => _notice = null);
  }

  void _closeDrawer() {
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dragged = 0,
      onHorizontalDragUpdate: (DragUpdateDetails details) =>
          _dragged += details.delta.dx,
      onHorizontalDragEnd: (DragEndDetails details) {
        if (_dragged < -80 || (details.primaryVelocity ?? 0) < -250) {
          _closeDrawer();
        }
      },
      child: Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: AppColors.surface,
          borderRadius: const BorderRadius.horizontal(
            right: Radius.circular(22),
          ),
          child: SizedBox(
            width: width > 320 ? 320 : width * .86,
            height: double.infinity,
            child: SafeArea(
              child: Consumer<HistoryController>(
                builder:
                    (
                      BuildContext context,
                      HistoryController history,
                      Widget? child,
                    ) => Column(
                      children: <Widget>[
                        HistoryDrawerHeader(onClose: _closeDrawer),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: PrimaryButton(
                            label: '+ Cuộc trò chuyện mới',
                            dark: true,
                            onPressed: () {
                              context.read<ChatController>().startNew();
                              _closeDrawer();
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (history.loading && history.items.isNotEmpty)
                          const LinearProgressIndicator(minHeight: 2),
                        if (_notice != null)
                          HistoryDrawerNotice(
                            message: _notice!,
                            onDismiss: _dismissNotice,
                          ),
                        Expanded(
                          child: HistoryDrawerBody(
                            history: history,
                            onNotice: _showNotice,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'Đã lưu vào tài khoản',
                            style: AppTextStyles.caption,
                          ),
                        ),
                      ],
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HistoryDrawerHeader extends StatelessWidget {
  const HistoryDrawerHeader({super.key, required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
    child: Row(
      children: <Widget>[
        Expanded(
          child: Text(
            'Lịch sử trò chuyện',
            style: AppTextStyles.title.copyWith(fontSize: 20),
          ),
        ),
        MotionIconButton(
          icon: LucideIcons.x,
          label: 'Đóng',
          onPressed: onClose,
          background: AppColors.stone,
        ),
      ],
    ),
  );
}
