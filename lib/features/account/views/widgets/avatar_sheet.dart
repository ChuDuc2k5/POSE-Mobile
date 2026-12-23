import 'dart:io';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/avatar_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../services/account_service.dart';
import '../avatar_preview_view.dart';

enum _AvatarSource { camera, gallery }

Future<void> showAvatarSheet(BuildContext context) async {
  final AccountService service = context.read<AccountService>();
  final ProfileController profile = context.read<ProfileController>();
  final AvatarPicker picker =
      Provider.of<AvatarPicker?>(context, listen: false) ??
      ImagePickerAvatarPicker();
  final AvatarController controller = AvatarController(
    service,
    profile,
    picker: picker,
  );
  try {
    while (context.mounted) {
      final _AvatarSource? source = await showAppSheet<_AvatarSource>(
        context,
        builder: (sheetContext) => _AvatarSheet(
          hasCamera: picker.hasCamera,
          onSelected: (value) => Navigator.pop(sheetContext, value),
          onCancel: () => Navigator.pop(sheetContext),
        ),
      );
      if (!context.mounted || source == null) return;
      if (source == _AvatarSource.camera) {
        await controller.chooseCamera();
      } else {
        await controller.chooseGallery();
      }
      if (!context.mounted) return;
      if (controller.error != null) {
        _showSnack(context, controller.error!);
        return;
      }
      if (controller.pick == null) return;
      final String? message = await _pushPreview(context, controller);
      if (!context.mounted) return;
      if (message == chooseOtherAvatarResult) continue;
      if (message != null && message.isNotEmpty) _showSnack(context, message);
      return;
    }
  } finally {
    controller.dispose();
  }
}

Future<void> resumeLostAvatar(BuildContext context) async {
  if (!Platform.isAndroid) return;
  final AccountService service = context.read<AccountService>();
  final ProfileController profile = context.read<ProfileController>();
  final AvatarPicker picker =
      Provider.of<AvatarPicker?>(context, listen: false) ??
      ImagePickerAvatarPicker();
  final AvatarController controller = AvatarController(
    service,
    profile,
    picker: picker,
  );
  try {
    await controller.restoreLostData();
    if (!context.mounted) return;
    if (controller.error != null) {
      _showSnack(context, controller.error!);
      return;
    }
    if (controller.pick == null) return;
    final String? message = await _pushPreview(context, controller);
    if (!context.mounted || message == null || message.isEmpty) return;
    _showSnack(context, message);
  } finally {
    controller.dispose();
  }
}

Future<String?> _pushPreview(
  BuildContext context,
  AvatarController controller,
) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute<String>(
      fullscreenDialog: true,
      builder: (_) => AvatarPreviewView(controller: controller),
    ),
  );
}

void _showSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class _AvatarSheet extends StatelessWidget {
  const _AvatarSheet({
    required this.hasCamera,
    required this.onSelected,
    required this.onCancel,
  });

  final bool hasCamera;
  final ValueChanged<_AvatarSource> onSelected;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text('Đổi ảnh đại diện', style: AppTextStyles.heading),
        const SizedBox(height: 16),
        if (hasCamera)
          _AvatarSheetRow(
            icon: LucideIcons.camera,
            label: 'Chụp ảnh',
            onPressed: () => onSelected(_AvatarSource.camera),
          ),
        if (hasCamera) const SizedBox(height: 8),
        _AvatarSheetRow(
          icon: LucideIcons.image,
          label: 'Chọn từ thư viện',
          onPressed: () => onSelected(_AvatarSource.gallery),
        ),
        const SizedBox(height: 8),
        _AvatarSheetRow(
          icon: LucideIcons.x,
          label: 'Huỷ',
          onPressed: onCancel,
          accent: true,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _AvatarSheetRow extends StatefulWidget {
  const _AvatarSheetRow({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool accent;

  @override
  State<_AvatarSheetRow> createState() => _AvatarSheetRowState();
}

class _AvatarSheetRowState extends State<_AvatarSheetRow> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color color = widget.accent ? AppColors.accent : AppColors.ink;
    return Semantics(
      button: true,
      label: widget.label,
      onTap: widget.onPressed,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: Pressable(
          onPressedStateChanged: (value) => setState(() => _pressed = value),
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            decoration: BoxDecoration(
              color: _pressed || _hovered ? AppColors.stone : AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _pressed || _hovered ? color : AppColors.line,
                width: _hovered ? 1.5 : 1,
              ),
            ),
            child: ExcludeSemantics(
              child: OutlinedButton(
                onPressed: widget.onPressed,
                style: ButtonStyle(
                  padding: WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  ),
                  side: const WidgetStatePropertyAll(BorderSide.none),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                child: Row(
                  children: <Widget>[
                    Container(
                      width: 36,
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        widget.icon,
                        color: AppColors.onDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(widget.label, style: AppTextStyles.label),
                    ),
                    Icon(LucideIcons.chevronRight, color: color, size: 18),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
