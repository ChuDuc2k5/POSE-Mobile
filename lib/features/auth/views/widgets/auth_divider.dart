import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_text_styles.dart';

class AuthDivider extends StatelessWidget {
  const AuthDivider({super.key, this.label = 'hoặc tiếp tục với'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return Row(
          children: <Widget>[
            const Expanded(child: Divider()),
            Container(
              constraints: BoxConstraints(maxWidth: constraints.maxWidth * .8),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                label,
                style: AppTextStyles.caption,
                textAlign: TextAlign.center,
              ),
            ),
            const Expanded(child: Divider()),
          ],
        );
      },
    );
  }
}
