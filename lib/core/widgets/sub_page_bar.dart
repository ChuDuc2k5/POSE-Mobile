import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../router/app_routes.dart';
import '../theme/app_text_styles.dart';
import 'motion_icon_button.dart';

class SubPageBar extends StatelessWidget {
  const SubPageBar({
    super.key,
    required this.title,
    this.onBack,
    this.trailing,
  });

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        header: true,
        label: title,
        child: Stack(
          alignment: Alignment.center,
          children: <Widget>[
            ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 68),
                child: Text(
                  title,
                  style: AppTextStyles.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            Positioned(
              left: 12,
              top: 6,
              child: MotionIconButton(
                icon: LucideIcons.arrowLeft,
                label: 'Quay lại',
                onPressed:
                    onBack ??
                    () {
                      if (context.canPop()) {
                        context.pop();
                      } else {
                        context.go(AppRoutePaths.account);
                      }
                    },
              ),
            ),
            if (trailing != null)
              Positioned(right: 12, top: 6, child: trailing!),
          ],
        ),
      ),
    );
  }
}
