import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';
import '../../../core/router/app_routes.dart';

import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key, required this.role});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.watch<SessionController>();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'TERAVA',
                          style: AppTextStyles.label.copyWith(letterSpacing: 4),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Xin chào, ${session.name ?? ''}',
                          style: AppTextStyles.title,
                        ),
                        const SizedBox(height: 8),
                        Text(session.email ?? '', style: AppTextStyles.body),
                        const SizedBox(height: 24),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            role == UserRole.sales
                                ? 'Nhân viên Sales'
                                : 'Khách hàng',
                            style: AppTextStyles.label,
                          ),
                        ),
                        if (role == UserRole.sales) ...<Widget>[
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: OutlinedButton(
                              onPressed: () =>
                                  context.push(AppRoutePaths.accountRoot),
                              style: ButtonStyle(
                                alignment: Alignment.centerLeft,
                                foregroundColor: const WidgetStatePropertyAll(
                                  AppColors.ink,
                                ),
                                backgroundColor:
                                    WidgetStateProperty.resolveWith<Color?>(
                                      (states) =>
                                          states.contains(WidgetState.hovered)
                                          ? AppColors.stone
                                          : AppColors.surface,
                                    ),
                                side: const WidgetStatePropertyAll(
                                  BorderSide(color: AppColors.line),
                                ),
                                shape: const WidgetStatePropertyAll(
                                  RoundedRectangleBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              child: const Row(
                                children: <Widget>[
                                  Icon(LucideIcons.userRound, size: 19),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Tài khoản',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Icon(LucideIcons.chevronRight, size: 18),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: SecondaryButton(
                  onPressed: session.signOut,
                  child: const Text('Đăng xuất'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
