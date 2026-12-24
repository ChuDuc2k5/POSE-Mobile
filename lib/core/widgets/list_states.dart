import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import 'link_button.dart';

/// A failure inside a list, with a way to try again.
class ListRetryMessage extends StatelessWidget {
  const ListRetryMessage({super.key, required this.text, required this.retry});

  final String text;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: <Widget>[
        Text(text, textAlign: TextAlign.center, style: AppTextStyles.body),
        LinkButton(onPressed: retry, child: const Text('Thử lại')),
      ],
    ),
  );
}

class ListCardSkeleton extends StatelessWidget {
  const ListCardSkeleton({super.key, this.height = 120});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    margin: const EdgeInsets.only(bottom: 12),
    decoration: BoxDecoration(
      color: AppColors.stone,
      borderRadius: BorderRadius.circular(16),
    ),
  );
}

class ListEmptyState extends StatelessWidget {
  const ListEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    this.action,
  });

  final IconData icon;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 72, 8, 0),
    child: Column(
      children: <Widget>[
        Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(
            color: AppColors.stone,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 28, color: AppColors.ink),
        ),
        const SizedBox(height: 18),
        Text(title, textAlign: TextAlign.center, style: AppTextStyles.label),
        const SizedBox(height: 6),
        Text(text, textAlign: TextAlign.center, style: AppTextStyles.body),
        if (action != null) ...<Widget>[const SizedBox(height: 20), action!],
      ],
    ),
  );
}
