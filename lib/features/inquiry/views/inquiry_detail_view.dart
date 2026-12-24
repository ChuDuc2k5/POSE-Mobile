import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/list_states.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/secondary_button.dart';
import '../../../core/widgets/sub_page_bar.dart';
import '../../account/models/phone_format.dart';
import '../../messages/views/start_conversation.dart';
import '../controllers/inquiry_detail_controller.dart';
import '../models/inquiry.dart';
import '../services/inquiry_service.dart';
import 'widgets/inquiry_status_pill.dart';
import 'widgets/inquiry_timeline.dart';

class InquiryDetailView extends StatelessWidget {
  const InquiryDetailView({super.key, required this.id, this.initial});

  final String id;
  final Inquiry? initial;

  @override
  Widget build(BuildContext context) =>
      ChangeNotifierProvider<InquiryDetailController>(
        create: (context) => InquiryDetailController(
          context.read<InquiryService>(),
          id,
          initial: initial,
        )..load(),
        child: const _DetailBody(),
      );
}

class _DetailBody extends StatelessWidget {
  const _DetailBody();

  @override
  Widget build(BuildContext context) {
    final InquiryDetailController controller = context
        .watch<InquiryDetailController>();
    final Inquiry? item = controller.item;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: <Widget>[
            const SubPageBar(title: 'Chi tiết yêu cầu'),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: <Widget>[
                    if (controller.error != null)
                      ListRetryMessage(
                        text: controller.error!,
                        retry: controller.load,
                      ),
                    if (item != null)
                      ..._content(context, item)
                    else if (controller.missing)
                      ListEmptyState(
                        icon: LucideIcons.headset,
                        title: 'Không tìm thấy yêu cầu này',
                        text:
                            'Bạn có thể xem lại các yêu cầu đã gửi trong '
                            'danh sách.',
                        action: SecondaryButton(
                          label: 'Xem tất cả yêu cầu',
                          onPressed: () =>
                              context.pushReplacement(AppRoutePaths.inquiries),
                        ),
                      )
                    else if (controller.loading) ...const <Widget>[
                      ListCardSkeleton(height: 104),
                      ListCardSkeleton(height: 220),
                    ],
                  ],
                ),
              ),
            ),
            if (item != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: item.status == InquiryStatus.pendingVerification
                    ? PrimaryButton(
                        label: 'Xác minh số điện thoại',
                        onPressed: () => context.push(AppRoutePaths.phone),
                      )
                    : SecondaryButton(
                        label: 'Nhắn chuyên viên',
                        onPressed: () => startConversation(
                          context,
                          propertyId: item.propertyId,
                        ),
                      ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, Inquiry item) => <Widget>[
    _Card(
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                'YÊU CẦU #${item.code.toUpperCase()}',
                style: AppTextStyles.mono(),
              ),
            ),
            const SizedBox(width: 8),
            InquiryStatusPill(status: item.status),
          ],
        ),
        const SizedBox(height: 8),
        Text(item.title, style: AppTextStyles.heading),
        if (item.propertyId != null) ...<Widget>[
          const SizedBox(height: 12),
          SecondaryButton(
            label: 'Xem bất động sản',
            onPressed: () => openProperty(context, item.propertyId!),
          ),
        ],
      ],
    ),
    const SizedBox(height: 20),
    Text('TIẾN TRÌNH', style: AppTextStyles.mono()),
    const SizedBox(height: 12),
    InquiryTimeline(item: item),
    const SizedBox(height: 20),
    _Card(
      children: <Widget>[
        Text('THÔNG TIN ĐÃ GỬI', style: AppTextStyles.mono()),
        if (item.phone.isNotEmpty)
          _Fact('Số điện thoại', formatPhone(item.phone)),
        if (item.email.isNotEmpty) _Fact('Email', item.email),
        if (item.preferredTime.isNotEmpty)
          _Fact('Thời gian phù hợp', item.preferredTime),
        if (item.message.isNotEmpty) _Fact('Nội dung', item.message),
      ],
    ),
  ];
}

class _Card extends StatelessWidget {
  const _Card({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: 2),
        Text(value, style: AppTextStyles.body.copyWith(color: AppColors.ink)),
      ],
    ),
  );
}
