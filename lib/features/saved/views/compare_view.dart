import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/list_states.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../property/services/property_service.dart';
import '../controllers/compare_controller.dart';
import 'widgets/compare_table.dart';

class CompareView extends StatelessWidget {
  const CompareView({super.key, required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<CompareController>(
        create: (context) =>
            CompareController(context.read<PropertyService>(), ids)..load(),
        child: const _CompareBody(),
      );
}

class _CompareBody extends StatelessWidget {
  const _CompareBody();

  @override
  Widget build(BuildContext context) {
    final CompareController controller = context.watch<CompareController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'So sánh nhà'),
            Expanded(child: _content(context, controller)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, CompareController controller) {
    if (controller.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.error != null) {
      return Center(
        child: ListRetryMessage(
          text: controller.error!,
          retry: controller.load,
        ),
      );
    }
    if (controller.homes.length < 2) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          ListEmptyState(
            icon: LucideIcons.scale,
            title: 'Cần ít nhất 2 căn để so sánh',
            text: controller.missing > 0
                ? 'Có tin bạn chọn không còn hiển thị.'
                : 'Chọn thêm căn trong danh sách đã lưu.',
            action: PrimaryButton(
              label: 'Chọn căn khác',
              onPressed: () => context.pop(),
            ),
          ),
        ],
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: <Widget>[
        if (controller.missing > 0)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Một tin bạn chọn không còn hiển thị nên không được so sánh.',
              style: AppTextStyles.caption,
            ),
          ),
        CompareTable(homes: controller.homes, onRemove: controller.remove),
        const SizedBox(height: 14),
        const Text(
          'Dấu “–” nghĩa là tin đăng không ghi rõ. Hãy xác nhận lại với '
          'chuyên viên trước khi quyết định.',
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
