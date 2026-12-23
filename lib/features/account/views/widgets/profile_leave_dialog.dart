import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';

Future<bool> confirmDiscardProfileChanges(BuildContext context) async {
  final bool? discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => Dialog(
      backgroundColor: AppColors.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('Bỏ thay đổi?', style: AppTextStyles.heading),
            const SizedBox(height: 20),
            Column(
              children: <Widget>[
                SecondaryButton(
                  label: 'Tiếp tục sửa',
                  onPressed: () => Navigator.pop(dialogContext, false),
                ),
                const SizedBox(height: 10),
                PrimaryButton(
                  label: 'Bỏ thay đổi',
                  onPressed: () => Navigator.pop(dialogContext, true),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return discard == true;
}
