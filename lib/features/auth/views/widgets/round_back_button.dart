import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

class RoundBackButton extends StatelessWidget {
  const RoundBackButton({super.key, this.onPressed, this.enabled = true});

  final VoidCallback? onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 48,
      child: OutlinedButton(
        onPressed: enabled ? (onPressed ?? context.pop) : null,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: const BorderSide(color: AppColors.line),
          shape: const CircleBorder(),
        ),
        child: const Icon(
          LucideIcons.arrowLeft,
          size: 19,
          semanticLabel: 'Quay lại',
        ),
      ),
    );
  }
}
