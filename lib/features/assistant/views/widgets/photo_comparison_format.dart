import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/photo_chat_models.dart';

Widget photoComparisonSourceLabel(PhotoColumn column) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
  decoration: BoxDecoration(
    color: column.isTerava ? AppColors.successSoft : AppColors.stone,
    borderRadius: BorderRadius.circular(10),
  ),
  child: Text(
    column.isTerava ? 'Có trên TERAVA' : 'Từ ảnh',
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyles.caption.copyWith(
      color: column.isTerava ? AppColors.success : AppColors.muted,
    ),
  ),
);
