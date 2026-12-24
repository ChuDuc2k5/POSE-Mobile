import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/entrance.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';
import '../controllers/profile_controller.dart';
import '../models/profile.dart';
import '../models/phone_format.dart';
import 'widgets/account_menu_row.dart';
import 'widgets/profile_card.dart';
import 'widgets/sign_out_dialog.dart';

class AccountView extends StatefulWidget {
  const AccountView({super.key});

  @override
  State<AccountView> createState() => _AccountViewState();
}

class _AccountViewState extends State<AccountView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProfileController>().load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.watch<SessionController>();
    final ProfileController controller = context.watch<ProfileController>();
    final Profile? profile = controller.profile;
    final String name = profile?.name.isNotEmpty == true
        ? profile!.name
        : (session.name ?? '');
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                const Text('Tài khoản', style: AppTextStyles.title),
                const SizedBox(height: 20),
                Entrance(
                  child: profile == null && controller.error == null
                      ? const ProfileSkeleton()
                      : ProfileCard(
                          profile: profile,
                          session: session,
                          name: name,
                          error: controller.error,
                          onRetry: () => controller.load(force: true),
                        ),
                ),
                const SizedBox(height: 28),
                Entrance(
                  index: 1,
                  child: _section('TÀI KHOẢN', <Widget>[
                    AccountMenuRow(
                      icon: LucideIcons.userRound,
                      title: 'Thông tin cá nhân',
                      onPressed: () => context.push(AppRoutePaths.profile),
                    ),
                    AccountMenuRow(
                      icon: LucideIcons.lockKeyhole,
                      title: 'Đổi mật khẩu',
                      onPressed: () => context.push(AppRoutePaths.password),
                    ),
                    AccountMenuRow(
                      icon: LucideIcons.phone,
                      title: 'Số điện thoại',
                      subtitle: profile?.phone.isNotEmpty == true
                          ? formatPhone(profile!.phone)
                          : 'Chưa có số',
                      onPressed: () => context.push(AppRoutePaths.phone),
                    ),
                  ]),
                ),
                if (session.role == UserRole.user) ...<Widget>[
                  const SizedBox(height: 20),
                  Entrance(
                    index: 2,
                    child: _section('HOẠT ĐỘNG', <Widget>[
                      AccountMenuRow(
                        icon: LucideIcons.bookmark,
                        title: 'Bất động sản đã lưu',
                        onPressed: () => context.push(AppRoutePaths.saved),
                      ),
                      AccountMenuRow(
                        icon: LucideIcons.eye,
                        title: 'Đã xem gần đây',
                        onPressed: () => context.push(AppRoutePaths.recent),
                      ),
                      AccountMenuRow(
                        icon: LucideIcons.calendarDays,
                        title: 'Lịch hẹn của tôi',
                        onPressed: () => context.push('/appointments'),
                      ),
                      AccountMenuRow(
                        icon: LucideIcons.headset,
                        title: 'Yêu cầu tư vấn',
                        onPressed: () => context.push(AppRoutePaths.inquiries),
                      ),
                      AccountMenuRow(
                        icon: LucideIcons.history,
                        title: 'Lịch sử trò chuyện AI',
                        onPressed: () => goToAssistant(context),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 20),
                Entrance(
                  index: 3,
                  child: _section('QUYỀN RIÊNG TƯ', <Widget>[
                    AccountMenuRow(
                      icon: LucideIcons.contactRound,
                      title: 'Quyền liên hệ',
                      onPressed: () => context.push(AppRoutePaths.privacy),
                    ),
                    AccountMenuRow(
                      icon: LucideIcons.bell,
                      title: 'Cài đặt thông báo',
                      onPressed: () =>
                          context.push(AppRoutePaths.accountNotifications),
                    ),
                    if (session.role == UserRole.user)
                      AccountMenuRow(
                        icon: LucideIcons.trash2,
                        title: 'Xoá tài khoản',
                        onPressed: () =>
                            context.push(AppRoutePaths.deleteAccount),
                      ),
                  ]),
                ),
                const SizedBox(height: 20),
                Entrance(
                  index: 4,
                  child: _section('HỖ TRỢ', <Widget>[
                    AccountMenuRow(
                      icon: LucideIcons.circleHelp,
                      title: 'Hỗ trợ',
                      onPressed: () => context.push(AppRoutePaths.support),
                    ),
                    AccountMenuRow(
                      icon: LucideIcons.fileText,
                      title: 'Điều khoản & chính sách',
                      onPressed: () => context.push(AppRoutePaths.terms),
                    ),
                    AccountMenuRow(
                      icon: LucideIcons.info,
                      title: 'Về TERAVA',
                      subtitle: 'Phiên bản 1.0.0',
                      onPressed: () => context.push(AppRoutePaths.about),
                    ),
                  ]),
                ),
                const SizedBox(height: 24),
                Entrance(
                  index: 5,
                  child: SecondaryButton(
                    label: 'Đăng xuất',
                    accent: true,
                    onPressed: () => showSignOutDialog(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> rows) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(title, style: AppTextStyles.mono()),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: List<Widget>.generate(rows.length, (int index) {
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: index == rows.length - 1
                      ? null
                      : const Border(
                          bottom: BorderSide(color: AppColors.line, width: .7),
                        ),
                ),
                child: rows[index],
              );
            }),
          ),
        ),
      ],
    );
  }

  Future<void> _refresh() async {
    final ProfileController controller = context.read<ProfileController>();
    await controller.load(force: true);
    if (!mounted || controller.error == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(controller.error!)));
  }
}
