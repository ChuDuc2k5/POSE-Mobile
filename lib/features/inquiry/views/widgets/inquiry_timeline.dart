import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../appointment/utils/appointment_time.dart';
import '../../models/inquiry.dart';

/// Only the steps the server reports. It does not say when an advisor has
/// called or closed a request, so the last step always stays ahead.
class InquiryTimeline extends StatelessWidget {
  const InquiryTimeline({super.key, required this.item});

  final Inquiry item;

  @override
  Widget build(BuildContext context) {
    final DateTime sent = vietnamTime(item.createdAt);
    final bool received = item.status == InquiryStatus.received;
    final (String title, String text) = switch (item.status) {
      InquiryStatus.received => (
        'Đã tiếp nhận',
        'TERAVA đã nhận yêu cầu của bạn.',
      ),
      InquiryStatus.pendingVerification => (
        'Chờ xác minh số điện thoại',
        'Xác minh số điện thoại để TERAVA tiếp nhận yêu cầu.',
      ),
      InquiryStatus.needsReview => (
        'Đang kiểm tra thông tin',
        'TERAVA đang kiểm tra thông tin liên hệ của bạn.',
      ),
      InquiryStatus.unknown => (
        'Đang xử lý',
        'TERAVA đang xử lý yêu cầu của bạn.',
      ),
    };
    return Column(
      children: <Widget>[
        _Step(
          title: 'Đã gửi',
          text:
              '${appointmentTime(sent)} · ${appointmentDate(sent)}\n'
              'Yêu cầu của bạn đã được gửi tới TERAVA.',
          color: AppColors.ink,
        ),
        _Step(
          title: title,
          text: text,
          color: received ? AppColors.ink : AppColors.accent,
        ),
        _Step(
          title: 'Chuyên viên liên hệ',
          text: 'Chuyên viên sẽ liên hệ theo thông tin bên dưới.',
          color: received ? AppColors.accent : null,
          last: true,
        ),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.title,
    required this.text,
    required this.color,
    this.last = false,
  });

  final String title;
  final String text;
  final Color? color;
  final bool last;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Column(
            children: <Widget>[
              const SizedBox(height: 4),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: color ?? AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: color ?? AppColors.line, width: 2),
                ),
              ),
              if (!last)
                Expanded(child: Container(width: 2, color: AppColors.line)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: AppTextStyles.label.copyWith(
                      color: color == null ? AppColors.muted : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(text, style: AppTextStyles.caption),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
