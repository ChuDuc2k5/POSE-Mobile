import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/chat_controller.dart';

Future<void> chooseAssistantPhotoSource(
  BuildContext context, {
  required bool hasCamera,
  required Future<void> Function(PhotoSourceChoice choice) onSelected,
}) async {
  final PhotoSourceChoice? choice = await showAppSheet<PhotoSourceChoice>(
    context,
    useRootNavigator: true,
    builder: (BuildContext sheetContext) => _PhotoSourceContent(
      hasCamera: hasCamera,
      onSelected: (PhotoSourceChoice value) {
        Navigator.of(sheetContext).pop(value);
      },
    ),
  );
  if (choice != null && context.mounted) await onSelected(choice);
}

class _PhotoSourceContent extends StatelessWidget {
  const _PhotoSourceContent({
    required this.hasCamera,
    required this.onSelected,
  });

  final bool hasCamera;
  final ValueChanged<PhotoSourceChoice> onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      const Text('Gửi ảnh bất động sản', style: AppTextStyles.title),
      const SizedBox(height: 12),
      if (hasCamera) ...<Widget>[
        _PhotoSourceRow(
          icon: LucideIcons.camera,
          label: 'Chụp ảnh',
          onPressed: () => onSelected(PhotoSourceChoice.camera),
        ),
        const Divider(height: 1, color: AppColors.line),
      ],
      _PhotoSourceRow(
        icon: LucideIcons.images,
        label: 'Chọn từ thư viện',
        onPressed: () => onSelected(PhotoSourceChoice.gallery),
      ),
      const SizedBox(height: 12),
      const Text(
        'Tối đa 3 ảnh, mỗi ảnh không quá 5 MB. JPG, PNG hoặc WebP.',
        style: AppTextStyles.caption,
      ),
      const SizedBox(height: 16),
    ],
  );
}

class _PhotoSourceRow extends StatelessWidget {
  const _PhotoSourceRow({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onPressed,
    child: Pressable(
      onPressedStateChanged: (_) {},
      child: TextButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          onPressed();
        },
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size.fromHeight(56)),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
          alignment: Alignment.centerLeft,
          overlayColor: WidgetStatePropertyAll(
            AppColors.stone.withValues(alpha: .5),
          ),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.stone,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: AppColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: AppColors.muted,
            ),
          ],
        ),
      ),
    ),
  );
}
