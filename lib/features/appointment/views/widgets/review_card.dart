import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../models/my_appointment.dart';
import 'appointment_info_card.dart';

/// Shown on a finished visit: asks for a review, or shows the one given.
class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review, required this.onReview});

  final AppointmentReview? review;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final AppointmentReview? given = review;
    return AppointmentInfoCard(
      children: <Widget>[
        Text('ĐÁNH GIÁ BUỔI XEM', style: AppTextStyles.mono()),
        const SizedBox(height: 10),
        if (given == null)
          const Text(
            'Buổi xem nhà thế nào? Đánh giá của bạn giúp TERAVA phục vụ tốt hơn.',
            style: AppTextStyles.body,
          )
        else ...<Widget>[
          Semantics(
            container: true,
            label: 'Bạn đã đánh giá ${given.rating} trên 5 sao',
            child: Row(
              children: <Widget>[
                for (int star = 1; star <= 5; star++)
                  ReviewStar(filled: star <= given.rating, size: 20),
              ],
            ),
          ),
          if (given.comment.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Text(given.comment, style: AppTextStyles.body),
          ],
        ],
        const SizedBox(height: 12),
        SecondaryButton(
          label: given == null ? 'Đánh giá buổi xem' : 'Sửa đánh giá',
          onPressed: onReview,
        ),
      ],
    );
  }
}

class ReviewStar extends StatelessWidget {
  const ReviewStar({super.key, required this.filled, required this.size});

  final bool filled;
  final double size;

  @override
  Widget build(BuildContext context) => Icon(
    filled ? Icons.star_rounded : LucideIcons.star,
    size: size,
    color: filled ? AppColors.accent : AppColors.line,
  );
}
