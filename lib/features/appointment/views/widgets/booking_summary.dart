import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';

class BookingSummary extends StatelessWidget {
  const BookingSummary({super.key, required this.property, this.coverUrl});

  final Property property;
  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.stone.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 76,
            height: 64,
            child: PropertyImage(
              coverUrl,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  property.name.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label,
                ),
                const SizedBox(height: 6),
                Text(priceLabel(property), style: AppTextStyles.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
