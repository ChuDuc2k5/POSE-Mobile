import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/link_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../auth/controllers/session_controller.dart';
import '../../auth/models/role.dart';
import 'widgets/support_card.dart';
import 'widgets/support_faq_item.dart';

class SupportView extends StatefulWidget {
  const SupportView({super.key, this.config = const AppConfig()});

  final AppConfig config;

  @override
  State<SupportView> createState() => _SupportState();
}

class _SupportState extends State<SupportView> {
  int? _open;

  @override
  Widget build(BuildContext context) {
    final bool sales =
        context.watch<SessionController>().role == UserRole.sales;
    final List<_FaqData> faq = <_FaqData>[
      _FaqData(
        question: 'Đặt lịch xem nhà',
        answer: const Text(
          'Bạn có thể đặt lịch từ trang thông tin bất động sản hoặc trong Trợ lý AI.',
          style: AppTextStyles.body,
        ),
      ),
      _FaqData(
        question: 'Huỷ hoặc đổi lịch',
        answer: const Text(
          'Vào Tài khoản, mở Lịch hẹn của tôi rồi chọn lịch cần thay đổi. '
          'Bạn có thể đổi giờ hoặc huỷ lịch ngay tại đó.',
          style: AppTextStyles.body,
        ),
      ),
      _FaqData(
        question: 'Bảo mật thông tin',
        answer: LinkButtonAnswer(
          label: 'Xem lựa chọn liên hệ trong Quyền riêng tư.',
          onTap: () => context.push(AppRoutePaths.privacy),
        ),
      ),
      _FaqData(
        question: 'Đổi mật khẩu',
        answer: LinkButtonAnswer(
          label: 'Mở trang đổi mật khẩu để nhận liên kết qua email.',
          onTap: () => context.push(AppRoutePaths.password),
        ),
      ),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Hỗ trợ'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: <Widget>[
                  if (sales)
                    Entrance(
                      child: SupportCard(
                        title: 'Mở trang TERAVA',
                        subtitle: 'Tiếp tục trên website TERAVA',
                        icon: LucideIcons.externalLink,
                        onTap: _openWebsite,
                      ),
                    )
                  else ...<Widget>[
                    Entrance(
                      child: SupportCard(
                        title: 'Hỏi Trợ lý AI',
                        subtitle: 'Tìm câu trả lời trong cuộc trò chuyện',
                        icon: LucideIcons.bot,
                        onTap: () => goToAssistant(context),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Entrance(
                      index: 1,
                      child: SupportCard(
                        title: 'Gặp chuyên viên',
                        subtitle: 'Yêu cầu tư vấn trong cuộc trò chuyện',
                        icon: LucideIcons.userRound,
                        onTap: () => goToAssistant(context),
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  const Text('Câu hỏi thường gặp', style: AppTextStyles.label),
                  const SizedBox(height: 10),
                  ...faq.asMap().entries.map(
                    (MapEntry<int, _FaqData> entry) => Entrance(
                      index: entry.key,
                      child: SupportFaqItem(
                        question: entry.value.question,
                        answer: entry.value.answer,
                        expanded: _open == entry.key,
                        onToggle: () => setState(
                          () => _open = _open == entry.key ? null : entry.key,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWebsite() async {
    final Uri uri = Uri.parse('${widget.config.webBaseUrl}/');
    if (await launchUrl(uri)) return;
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không thể mở website TERAVA.')),
    );
  }
}

class _FaqData {
  const _FaqData({required this.question, required this.answer});

  final String question;
  final Widget answer;
}

class LinkButtonAnswer extends StatelessWidget {
  const LinkButtonAnswer({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return LinkButton(
      onPressed: onTap,
      child: Text(label, style: AppTextStyles.link),
    );
  }
}
