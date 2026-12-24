import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../controllers/chat_controller.dart';
import '../../models/photo_chat_models.dart';

class ChatPhotoNotice extends StatelessWidget {
  const ChatPhotoNotice({
    super.key,
    required this.text,
    required this.onDismiss,
  });

  final String text;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: text,
    button: true,
    onTap: onDismiss,
    child: ExcludeSemantics(
      child: Pressable(
        onPressedStateChanged: (_) {},
        child: TextButton(
          onPressed: onDismiss,
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(Size.fromHeight(44)),
            alignment: Alignment.centerLeft,
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 12),
            ),
            backgroundColor: const WidgetStatePropertyAll(AppColors.accentSoft),
            foregroundColor: const WidgetStatePropertyAll(AppColors.accent),
            shape: WidgetStatePropertyAll(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          child: Row(
            children: <Widget>[
              const Icon(LucideIcons.circleAlert, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(text, style: AppTextStyles.caption)),
            ],
          ),
        ),
      ),
    ),
  );
}

class ChatPhotoTray extends StatelessWidget {
  const ChatPhotoTray({super.key, required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                for (int index = 0; index < controller.photos.length; index++)
                  _ChatPhotoTrayTile(
                    photo: controller.photos[index],
                    number: index + 1,
                    bad: controller.badPhoto == index + 1,
                    onRemove: () => controller.removePhoto(index),
                  ),
                if (controller.preparingPhotos)
                  Container(
                    width: 72,
                    height: 72,
                    margin: const EdgeInsets.only(left: 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.stone,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('${controller.photos.length}/3 ảnh', style: AppTextStyles.caption),
      ],
    ),
  );
}

class _ChatPhotoTrayTile extends StatelessWidget {
  const _ChatPhotoTrayTile({
    required this.photo,
    required this.number,
    required this.bad,
    required this.onRemove,
  });

  final ChatPhoto photo;
  final int number;
  final bool bad;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Container(
    width: 72,
    height: 72,
    margin: const EdgeInsets.only(right: 8),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      border: Border.all(
        color: bad ? AppColors.accent : AppColors.line,
        width: bad ? 2 : 1,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: <Widget>[
        Positioned.fill(
          child: Image.memory(
            photo.bytes,
            fit: BoxFit.cover,
            cacheWidth: (72 * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.stone),
          ),
        ),
        Positioned(
          left: 5,
          top: 5,
          child: Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.ink,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
            ),
          ),
        ),
        if (bad)
          const Positioned.fill(
            child: Center(
              child: Icon(
                LucideIcons.circleAlert,
                color: AppColors.accent,
                size: 22,
              ),
            ),
          ),
        Positioned(
          right: 0,
          top: 0,
          child: Semantics(
            button: true,
            label: 'Bỏ ảnh $number',
            onTap: onRemove,
            child: ExcludeSemantics(
              // The mark is small like the number, the finger area is not.
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onRemove,
                child: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(5),
                  child: const CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.surface,
                    child: Icon(LucideIcons.x, size: 14, color: AppColors.ink),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
