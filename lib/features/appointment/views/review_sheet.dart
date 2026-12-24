import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/primary_button.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
import 'widgets/review_card.dart';

/// Returns the visit with its new review, or null when the sheet was closed.
Future<MyAppointment?> showReviewSheet(
  BuildContext context,
  MyAppointment item,
  AppointmentService service,
) => showAppSheet<MyAppointment>(
  context,
  useRootNavigator: true,
  builder: (_) => ReviewSheet(item: item, service: service),
);

class ReviewSheet extends StatefulWidget {
  const ReviewSheet({super.key, required this.item, required this.service});

  final MyAppointment item;
  final AppointmentService service;

  @override
  State<ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<ReviewSheet> {
  static const List<String> _words = <String>[
    'Rất tệ',
    'Chưa hài lòng',
    'Bình thường',
    'Hài lòng',
    'Rất hài lòng',
  ];
  late final TextEditingController _comment = TextEditingController(
    text: widget.item.review?.comment,
  );
  late int _rating = widget.item.review?.rating ?? 0;
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_sending,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Đánh giá buổi xem nhà', style: AppTextStyles.heading),
        const SizedBox(height: 6),
        const Text(
          'Chỉ quản lý TERAVA xem được đánh giá này.',
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            for (int star = 1; star <= 5; star++)
              Semantics(
                selected: _rating == star,
                child: IconButton(
                  tooltip: '$star sao',
                  onPressed: _sending
                      ? null
                      : () => setState(() => _rating = star),
                  icon: ReviewStar(filled: star <= _rating, size: 36),
                ),
              ),
          ],
        ),
        Text(
          _rating == 0 ? 'Chạm để chọn số sao' : _words[_rating - 1],
          textAlign: TextAlign.center,
          style: AppTextStyles.label,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _comment,
          enabled: !_sending,
          maxLength: 1000,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Nhận xét (tuỳ chọn)',
            alignLabelWithHint: true,
            filled: true,
            fillColor: AppColors.bg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            _error!,
            style: AppTextStyles.body.copyWith(color: AppColors.accent),
          ),
        ],
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Gửi đánh giá',
          loading: _sending,
          onPressed: _rating == 0 || _sending ? null : _send,
        ),
        const SizedBox(height: 16),
      ],
    ),
  );

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    String message = 'Chưa gửi được đánh giá. Vui lòng thử lại.';
    try {
      final MyAppointment saved = await widget.service.review(
        widget.item.id,
        rating: _rating,
        comment: _comment.text.trim(),
      );
      if (mounted) Navigator.pop(context, saved);
      return;
    } on ApiException catch (failure) {
      message = failure.message;
    } catch (_) {
      // Keep the general message.
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = message;
    });
  }
}
