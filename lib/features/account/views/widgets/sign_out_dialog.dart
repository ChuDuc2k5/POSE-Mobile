import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../auth/controllers/session_controller.dart';

Future<void> showSignOutDialog(BuildContext context) {
  final ValueNotifier<bool> busy = ValueNotifier<bool>(false);
  final ValueNotifier<String?> error = ValueNotifier<String?>(null);
  return Navigator.of(
    context,
    rootNavigator: true,
  ).push<void>(_SignOutRoute(busy: busy, error: error)).whenComplete(() {
    busy.dispose();
    error.dispose();
  });
}

class _SignOutRoute extends PopupRoute<void> {
  _SignOutRoute({required this.busy, required this.error}) {
    busy.addListener(changedInternalState);
    error.addListener(changedInternalState);
  }

  final ValueNotifier<bool> busy;
  final ValueNotifier<String?> error;

  @override
  bool get barrierDismissible => !busy.value;

  @override
  Color get barrierColor => AppColors.ink.withValues(alpha: .45);

  @override
  String? get barrierLabel => 'Đóng';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _SignOutDialog(busy: busy, error: error);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return FadeTransition(opacity: animation, child: child);
  }

  @override
  void dispose() {
    busy.removeListener(changedInternalState);
    error.removeListener(changedInternalState);
    super.dispose();
  }
}

class _SignOutDialog extends StatelessWidget {
  const _SignOutDialog({required this.busy, required this.error});

  final ValueNotifier<bool> busy;
  final ValueNotifier<String?> error;

  Future<void> _signOut(BuildContext context) async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      await context.read<SessionController>().signOut();
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (context.mounted && ModalRoute.of(context)?.isCurrent == true) {
        busy.value = false;
        error.value = 'Chưa đăng xuất được. Vui lòng thử lại.';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: busy,
      builder: (BuildContext context, bool isBusy, Widget? child) {
        return ValueListenableBuilder<String?>(
          valueListenable: error,
          builder: (BuildContext context, String? message, Widget? child) {
            return PopScope<void>(
              canPop: !isBusy,
              child: Dialog(
                backgroundColor: AppColors.surface,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 52,
                        height: 52,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AppColors.accentSoft,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          LucideIcons.logOut,
                          color: AppColors.accent,
                          size: 24,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Đăng xuất khỏi TERAVA?',
                        style: AppTextStyles.heading,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Bạn sẽ cần đăng nhập lại để xem căn đã lưu và lịch hẹn.',
                        style: AppTextStyles.body,
                      ),
                      if (message != null) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          message,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 22),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: SecondaryButton(
                              label: 'Huỷ',
                              onPressed: isBusy
                                  ? null
                                  : () => Navigator.of(context).pop(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: PrimaryButton(
                              key: const ValueKey<String>('sign-out-confirm'),
                              label: 'Đăng xuất',
                              loading: isBusy,
                              onPressed: isBusy
                                  ? null
                                  : () => _signOut(context),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
