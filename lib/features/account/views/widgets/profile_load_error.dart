import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/secondary_button.dart';

class ProfileLoadError extends StatelessWidget {
  const ProfileLoadError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(message, style: AppTextStyles.body),
            const SizedBox(height: 12),
            SecondaryButton(label: 'Thử lại', onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
