import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import 'choice_pill.dart';

class ChoiceTabs extends StatelessWidget {
  const ChoiceTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: AppMotion.duration(context, AppMotion.fast),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.stone,
      borderRadius: BorderRadius.circular(26),
    ),
    child: Row(
      children: List<Widget>.generate(
        labels.length,
        (index) => Expanded(
          child: ChoicePill(
            label: labels[index],
            selected: index == selected,
            plain: true,
            onPressed: () => onSelected(index),
          ),
        ),
      ),
    ),
  );
}
