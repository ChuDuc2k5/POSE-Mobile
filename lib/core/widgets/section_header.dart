import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.label,
    required this.title,
    this.link,
    this.onLink,
  });

  final String label;
  final String title;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(label.toUpperCase(), style: AppTextStyles.mono()),
              const SizedBox(height: 4),
              Text(title, style: AppTextStyles.heading.copyWith(fontSize: 21)),
            ],
          ),
        ),
        if (link != null)
          TextButton(
            onPressed: onLink,
            child: Text(
              link!,
              style: AppTextStyles.label.copyWith(color: AppColors.accent),
            ),
          ),
      ],
    );
  }
}
