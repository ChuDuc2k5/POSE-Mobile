import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/widgets/entrance.dart';
import '../../../core/widgets/list_states.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../controllers/inquiries_controller.dart';
import '../models/inquiry.dart';
import '../services/inquiry_service.dart';
import 'widgets/inquiry_card.dart';
import 'widgets/new_inquiry_sheet.dart';

class InquiriesView extends StatelessWidget {
  const InquiriesView({super.key});

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<InquiriesController>(
        create: (context) =>
            InquiriesController(context.read<InquiryService>())..load(),
        child: const _InquiriesBody(),
      );
}

class _InquiriesBody extends StatelessWidget {
  const _InquiriesBody();

  @override
  Widget build(BuildContext context) {
    final InquiriesController controller = context.watch<InquiriesController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Yêu cầu tư vấn'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.extentAfter < 300 &&
                        controller.loadMoreError == null) {
                      controller.loadMore();
                    }
                    return false;
                  },
                  child: _list(context, controller),
                ),
              ),
            ),
            if (controller.items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: PrimaryButton(
                  label: 'Yêu cầu mới',
                  onPressed: () => showNewInquirySheet(context),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _list(BuildContext context, InquiriesController controller) {
    final List<Inquiry> items = controller.items;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      children: <Widget>[
        if (controller.error != null)
          ListRetryMessage(text: controller.error!, retry: controller.load),
        if (controller.loading && items.isEmpty)
          ...List<Widget>.generate(3, (_) => const ListCardSkeleton(height: 96))
        else if (items.isEmpty && controller.error == null)
          ListEmptyState(
            icon: LucideIcons.headset,
            title: 'Chưa có yêu cầu tư vấn',
            text: 'Chia sẻ nhu cầu của bạn để chuyên viên TERAVA hỗ trợ.',
            action: PrimaryButton(
              label: 'Gửi yêu cầu đầu tiên',
              onPressed: () => showNewInquirySheet(context),
            ),
          ),
        for (final (int index, Inquiry item) in items.indexed)
          Entrance(
            key: ValueKey<String>(item.id),
            index: index.clamp(0, 5),
            child: InquiryCard(
              item: item,
              onTap: () => context.push(
                '${AppRoutePaths.inquiries}/${item.id}',
                extra: item,
              ),
            ),
          ),
        if (controller.loadingMore)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (controller.loadMoreError != null)
          ListRetryMessage(
            text: controller.loadMoreError!,
            retry: controller.loadMore,
          ),
      ],
    );
  }
}
