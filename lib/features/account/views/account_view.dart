import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';

class AccountView extends StatelessWidget {
  const AccountView({super.key});

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.watch<SessionController>();
    final String name = session.name ?? '';
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: <Widget>[
            Text('TÀI KHOẢN', style: AppTextStyles.mono()),
            const SizedBox(height: 24),
            _Avatar(initials: _initials(name, session.email)),
            const SizedBox(height: 16),
            Text(name, style: AppTextStyles.title),
            const SizedBox(height: 6),
            Text(session.email ?? '', style: AppTextStyles.body),
            const SizedBox(height: 12),
            Text(
              session.role == UserRole.sales ? 'Nhân viên Sales' : 'Khách hàng',
              style: AppTextStyles.label,
            ),
            const SizedBox(height: 32),
            SecondaryButton(onPressed: session.signOut, label: 'Đăng xuất'),
          ],
        ),
      ),
    );
  }

  static String _initials(String name, String? email) {
    final List<String> parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((String value) => value.isEmpty);
    if (parts.isNotEmpty) {
      return parts.length == 1
          ? parts.first.characters.take(2).toString().toUpperCase()
          : '${parts.first.characters.first}${parts.last.characters.first}'
                .toUpperCase();
    }
    return (email ?? '?').characters.first.toUpperCase();
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.ink,
        shape: BoxShape.circle,
      ),
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.onDark,
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
      ),
    );
  }
}
