import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class SegmentedTabs extends StatelessWidget {
  const SegmentedTabs({
    super.key,
    required this.signUp,
    required this.onChanged,
  });
  final bool signUp;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: <Widget>[
          _tab('Đăng nhập', !signUp, () => onChanged(false)),
          _tab('Đăng ký', signUp, () => onChanged(true)),
        ],
      ),
    );
  }

  Widget _tab(String text, bool active, VoidCallback onTap) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            margin: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: active ? AppColors.deep : null,
              borderRadius: BorderRadius.circular(22),
            ),
            alignment: Alignment.center,
            child: Text(
              text,
              maxLines: 1,
              style: TextStyle(
                color: active ? Colors.white : AppColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
