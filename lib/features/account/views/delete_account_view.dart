import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/storage/secure_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_field.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../auth/controllers/session_controller.dart';
import '../../recent/controllers/recently_viewed_controller.dart';
import '../controllers/delete_account_controller.dart';
import '../services/account_service.dart';
import 'widgets/privacy_widgets.dart';

class DeleteAccountView extends StatelessWidget {
  const DeleteAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    final SecureStore store = context.read<SecureStore>();
    final RecentlyViewedController recent = context
        .read<RecentlyViewedController>();
    return ChangeNotifierProvider<DeleteAccountController>(
      create: (_) => DeleteAccountController(
        context.read<AccountService>(),
        context.read<SessionController>(),
        forget: (String userId) async {
          await recent.forget(userId);
          await store.delete('assistant_history_pins:$userId');
        },
      )..load(),
      child: const _DeleteAccountBody(),
    );
  }
}

class _DeleteAccountBody extends StatefulWidget {
  const _DeleteAccountBody();

  @override
  State<_DeleteAccountBody> createState() => _DeleteAccountBodyState();
}

class _DeleteAccountBodyState extends State<_DeleteAccountBody> {
  static const List<(IconData, String)> _effects = <(IconData, String)>[
    (
      LucideIcons.userRound,
      'Thông tin cá nhân, ảnh đại diện và số điện thoại bị xoá.',
    ),
    (
      LucideIcons.messageCircle,
      'Tin nhắn với chuyên viên, trò chuyện với AI, bất động sản đã lưu và '
          'thông báo bị xoá.',
    ),
    (LucideIcons.calendarX, 'Lịch hẹn sắp tới bị huỷ và chuyên viên được báo.'),
    (
      LucideIcons.chartNoAxesColumn,
      'Một số bản ghi giao dịch được giữ để thống kê, không còn thông tin nhận '
          'ra bạn.',
    ),
  ];

  final TextEditingController _password = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _password.addListener(_passwordChanged);
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  void _passwordChanged() =>
      context.read<DeleteAccountController>().passwordChanged();

  Future<void> _delete(DeleteAccountController controller) async {
    FocusScope.of(context).unfocus();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await controller.confirm(
      _password.text,
      onDeleted: () => messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Tài khoản của bạn đã được xoá.')),
        ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final DeleteAccountController controller = context
        .watch<DeleteAccountController>();
    return PopScope(
      canPop: !controller.deleting,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: <Widget>[
              SubPageBar(
                title: 'Xoá tài khoản',
                onBack: controller.deleting ? () {} : null,
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(AppSpacing.page),
                  children: <Widget>[
                    const Text(
                      'Xoá tài khoản vĩnh viễn',
                      style: AppTextStyles.heading,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Việc này không thể hoàn tác. Sau khi xoá:',
                      style: AppTextStyles.body,
                    ),
                    const SizedBox(height: 16),
                    for (final (IconData icon, String text) in _effects)
                      _effect(icon, text),
                    const SizedBox(height: 12),
                    if (controller.loadError case final String message)
                      PrivacyError(message: message, onRetry: controller.load)
                    else if (controller.requiresPassword == null)
                      const PrivacySkeleton()
                    else
                      ..._form(context, controller),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _effect(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 20, color: AppColors.accent),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    ),
  );

  List<Widget> _form(
    BuildContext context,
    DeleteAccountController controller,
  ) => <Widget>[
    if (controller.requiresPassword == true)
      AppField(
        label: 'Mật khẩu hiện tại',
        controller: _password,
        icon: LucideIcons.lockKeyhole,
        hint: 'Nhập mật khẩu của bạn',
        obscure: _obscure,
        toggle: () => setState(() => _obscure = !_obscure),
        error: controller.passwordError,
        autofillHints: const <String>[AutofillHints.password],
        enabled: !controller.deleting,
        trailingLabel: 'Quên mật khẩu?',
        onTrailing: () => context.push(AppRoutePaths.password),
      ),
    CheckboxListTile(
      value: controller.understood,
      onChanged: controller.deleting
          ? null
          : (bool? value) => controller.setUnderstood(value ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      activeColor: AppColors.accent,
      title: const Text(
        'Tôi hiểu tài khoản và dữ liệu sẽ không thể khôi phục.',
        style: AppTextStyles.body,
      ),
    ),
    if (controller.error case final String message)
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          liveRegion: true,
          child: Text(
            message,
            style: AppTextStyles.body.copyWith(color: AppColors.accent),
          ),
        ),
      ),
    const SizedBox(height: 16),
    PrimaryButton(
      label: 'Xoá tài khoản',
      loading: controller.deleting,
      onPressed: controller.understood ? () => _delete(controller) : null,
    ),
  ];
}
