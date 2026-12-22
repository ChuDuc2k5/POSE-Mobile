import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/segmented_tabs.dart';
import 'round_back_button.dart';

class AuthTopBar extends StatelessWidget {
  const AuthTopBar({
    super.key,
    required this.signUp,
    required this.onChanged,
    this.initialSignUp,
    this.onBack,
    this.enabled = true,
  });

  final bool signUp;
  final ValueChanged<bool> onChanged;
  final bool? initialSignUp;
  final VoidCallback? onBack;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        RoundBackButton(onPressed: onBack, enabled: enabled),
        const SizedBox(width: 12),
        Expanded(
          child: SegmentedTabs(
            signUp: signUp,
            initialSignUp: initialSignUp,
            onChanged: enabled ? onChanged : (_) {},
          ),
        ),
      ],
    );
  }
}
