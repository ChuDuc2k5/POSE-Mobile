import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/outlined_motion_style.dart';
import '../../../../core/widgets/pressable.dart';

class RoundBackButton extends StatelessWidget {
  const RoundBackButton({super.key, this.onPressed, this.enabled = true});

  final VoidCallback? onPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final VoidCallback? callback = enabled ? (onPressed ?? context.pop) : null;
    return SizedBox.square(
      dimension: 48,
      child: Pressable(
        enabled: callback != null,
        child: OutlinedButton(
          onPressed: callback,
          style: outlinedMotionStyle(
            idleBorderColor: AppColors.line,
            padding: EdgeInsets.zero,
            shape: const CircleBorder(),
          ),
          child: const Icon(
            LucideIcons.arrowLeft,
            size: 19,
            semanticLabel: 'Quay lại',
          ),
        ),
      ),
    );
  }
}
