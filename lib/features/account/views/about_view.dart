import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/sub_page_bar.dart';
import 'widgets/about_website_row.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key, this.config = const AppConfig()});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Về TERAVA'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.page),
                children: <Widget>[
                  const Entrance(child: _BrandTile()),
                  const SizedBox(height: 20),
                  const Entrance(
                    index: 1,
                    child: Text('PHIÊN BẢN 1.0.0', style: AppTextStyles.label),
                  ),
                  const SizedBox(height: 12),
                  const Entrance(
                    index: 2,
                    child: Text(
                      'TERAVA giúp bạn quản lý thông tin bất động sản, tài khoản và trao đổi với đội ngũ tư vấn.',
                      style: AppTextStyles.body,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Entrance(
                    index: 3,
                    child: AboutWebsiteRow(onTap: () => _openWebsite(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWebsite(BuildContext context) async {
    final Uri uri = Uri.parse('${config.webBaseUrl}/');
    if (await launchUrl(uri)) return;
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Không thể mở website TERAVA.')),
    );
  }
}

class _BrandTile extends StatelessWidget {
  const _BrandTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      child: const Row(
        children: <Widget>[
          SizedBox(
            width: 64,
            height: 64,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.accent,
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
              child: Center(
                child: Text('T', style: AppTextStyles.heroWordmark),
              ),
            ),
          ),
          SizedBox(width: 16),
          Text('TERAVA', style: AppTextStyles.heroWordmark),
        ],
      ),
    );
  }
}
