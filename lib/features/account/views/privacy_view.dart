import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';
import '../controllers/privacy_controller.dart';
import '../services/account_service.dart';
import 'widgets/privacy_widgets.dart';
import 'widgets/toggle_switch_row.dart';

class PrivacyView extends StatelessWidget {
  const PrivacyView({super.key});

  @override
  Widget build(BuildContext context) {
    final bool user = context.read<SessionController>().role != UserRole.sales;
    return ChangeNotifierProvider(
      create: (_) =>
          PrivacyController(context.read<AccountService>(), user: user),
      child: const _PrivacyBody(),
    );
  }
}

class _PrivacyBody extends StatefulWidget {
  const _PrivacyBody();

  @override
  State<_PrivacyBody> createState() => _PrivacyBodyState();
}

class _PrivacyBodyState extends State<_PrivacyBody> {
  PrivacyController? _controller;
  bool _loadScheduled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final PrivacyController next = context.read<PrivacyController>();
    if (!identical(_controller, next)) {
      _controller?.removeListener(_showMessage);
      _controller = next..addListener(_showMessage);
    }
    if (!_loadScheduled) {
      _loadScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _controller?.load();
      });
    }
  }

  void _showMessage() {
    final String? message = _controller?.takeMessage();
    if (message == null || !mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    });
  }

  @override
  void dispose() {
    _controller?.removeListener(_showMessage);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PrivacyController c = context.watch<PrivacyController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Quyền liên hệ'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: <Widget>[
                  const Entrance(
                    child: Text(
                      'Bạn quyết định cách TERAVA liên hệ và cá nhân hoá trải nghiệm.',
                      style: AppTextStyles.body,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Entrance(index: 1, child: _contactSection(context, c)),
                  if (c.user) ...<Widget>[
                    const SizedBox(height: 12),
                    Entrance(index: 2, child: _marketingSection(context, c)),
                    const SizedBox(height: 12),
                    Entrance(index: 3, child: _behaviorSection(context, c)),
                  ],
                  const SizedBox(height: 18),
                  LinkButton(
                    onPressed: () =>
                        context.push('${AppRoutePaths.terms}?tab=privacy'),
                    child: const Text('Xem chính sách quyền riêng tư'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contactSection(BuildContext context, PrivacyController c) {
    if (c.contactLoading) return const PrivacySkeleton();
    if (c.contactError != null) {
      return PrivacyError(message: c.contactError!, onRetry: c.retryContact);
    }
    final bool verified = c.consents?.phoneVerified == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        ToggleSwitchRow(
          title: 'Cho phép chuyên viên gọi điện',
          subtitle: verified
              ? 'Cho phép TERAVA liên hệ qua số điện thoại đã xác minh.'
              : 'Cần xác minh số điện thoại trước',
          value: verified && c.callGranted,
          enabled: verified,
          saving: c.isSaving('call'),
          onChanged: c.setCall,
        ),
        if (!verified)
          Padding(
            padding: const EdgeInsets.only(left: 8, top: 4),
            child: LinkButton(
              onPressed: () async {
                await context.push(AppRoutePaths.phone);
                if (context.mounted) {
                  await c.load(force: true);
                }
              },
              child: const Text('Xác minh ngay'),
            ),
          ),
      ],
    );
  }

  Widget _marketingSection(BuildContext context, PrivacyController c) {
    if (c.marketingLoading) return const PrivacySkeleton();
    if (c.marketingError != null) {
      return PrivacyError(
        message: c.marketingError!,
        onRetry: c.retryMarketing,
      );
    }
    final String email = c.marketing?.email ?? '';
    return ToggleSwitchRow(
      title: 'Nhận email gợi ý bất động sản',
      subtitle: email.isEmpty ? 'Nhận gợi ý phù hợp qua email.' : email,
      value: c.marketing?.enabled ?? false,
      enabled: c.behavior != null,
      saving: c.isSaving('marketing'),
      onChanged: (bool value) async {
        if (value && c.behavior == false) {
          final bool confirmed = await confirmPrivacyChange(
            context,
            title: 'Bật cả cá nhân hoá gợi ý?',
            text: 'Email gợi ý cần cá nhân hoá gợi ý được bật trước.',
          );
          if (!confirmed || !context.mounted) return;
        }
        await c.setMarketing(value);
      },
    );
  }

  Widget _behaviorSection(BuildContext context, PrivacyController c) {
    if (c.behaviorLoading) return const PrivacySkeleton();
    if (c.behaviorError != null) {
      return PrivacyError(message: c.behaviorError!, onRetry: c.retryBehavior);
    }
    return ToggleSwitchRow(
      title: 'Cá nhân hoá gợi ý',
      subtitle: 'Dùng dữ liệu hành vi để cải thiện gợi ý.',
      value: c.behavior ?? false,
      enabled: c.behavior != null,
      saving: c.isSaving('behavior'),
      onChanged: (bool value) async {
        if (!value) {
          final bool confirmed = await confirmPrivacyChange(
            context,
            title: 'Tắt cá nhân hoá gợi ý?',
            text:
                'Dữ liệu hành vi đã lưu sẽ bị xoá và email gợi ý cũng sẽ tắt.',
          );
          if (!confirmed || !context.mounted) return;
        }
        await c.setBehavior(value);
      },
    );
  }
}
