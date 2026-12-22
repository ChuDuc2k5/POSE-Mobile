import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class WakingNotice extends StatelessWidget {
  const WakingNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Đang kết nối máy chủ…', style: AppTextStyles.label),
          SizedBox(height: 4),
          Text(
            'Lần đầu có thể mất khoảng một phút.',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
