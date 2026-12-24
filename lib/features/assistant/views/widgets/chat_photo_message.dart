import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../models/chat_models.dart';
import '../../models/photo_chat_models.dart';

class ChatPhotoMessageView extends StatelessWidget {
  const ChatPhotoMessageView({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final int count = message.photoCount;
    final List<Widget> tiles = <Widget>[];
    for (int index = 0; index < count; index++) {
      final ChatPhoto? photo = index < message.photos.length
          ? message.photos[index]
          : null;
      tiles.add(
        _PhotoMessageTile(
          number: index + 1,
          photo: photo,
          photos: message.photos,
          multi: count > 1,
        ),
      );
    }
    final Widget content = count == 1
        ? tiles.single
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final Widget tile in tiles)
                Padding(padding: const EdgeInsets.only(left: 6), child: tile),
            ],
          );
    return Align(alignment: Alignment.centerRight, child: content);
  }
}

class _PhotoMessageTile extends StatelessWidget {
  const _PhotoMessageTile({
    required this.number,
    required this.photo,
    required this.photos,
    required this.multi,
  });

  final int number;
  final ChatPhoto? photo;
  final List<ChatPhoto> photos;
  final bool multi;

  @override
  Widget build(BuildContext context) {
    final double size = !multi && number == 1 && photo != null ? 160 : 84;
    final Widget tile = SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          _PhotoImage(photo: photo, radius: 14, size: size),
          if (multi || photo == null)
            Positioned(left: 6, top: 6, child: _badge(number)),
        ],
      ),
    );
    if (photo == null) {
      return Semantics(
        label: 'Ảnh $number',
        excludeSemantics: true,
        child: tile,
      );
    }
    return Semantics(
      button: true,
      label: 'Mở ảnh $number',
      excludeSemantics: true,
      onTap: () => _showViewer(context),
      child: LinkButton(
        onPressed: () => _showViewer(context),
        style: const ButtonStyle(
          padding: WidgetStatePropertyAll(EdgeInsets.zero),
          minimumSize: WidgetStatePropertyAll(Size.zero),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: tile,
      ),
    );
  }

  Widget _badge(int value) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: AppColors.ink,
      shape: BoxShape.circle,
    ),
    child: Text(
      '$value',
      style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
    ),
  );

  Future<void> _showViewer(BuildContext context) => showDialog<void>(
    context: context,
    barrierColor: AppColors.deep,
    builder: (_) => _PhotoViewer(photos: photos, initial: number - 1),
  );
}

class _PhotoImage extends StatelessWidget {
  const _PhotoImage({
    required this.photo,
    required this.radius,
    required this.size,
  });

  final ChatPhoto? photo;
  final double radius;
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: photo == null
        ? const ColoredBox(
            color: AppColors.stone,
            child: Icon(LucideIcons.image, color: AppColors.muted),
          )
        : Image.memory(
            photo!.bytes,
            fit: BoxFit.cover,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.stone),
          ),
  );
}

class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.photos, required this.initial});

  final List<ChatPhoto> photos;
  final int initial;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final PageController _page;

  @override
  void initState() {
    super.initState();
    _page = PageController(initialPage: widget.initial);
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.deep,
    body: SafeArea(
      child: Stack(
        children: <Widget>[
          PageView.builder(
            controller: _page,
            itemCount: widget.photos.length,
            itemBuilder: (_, int index) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: Image.memory(
                  widget.photos[index].bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) =>
                      const Icon(LucideIcons.imageOff, color: AppColors.onDark),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: MotionIconButton(
              icon: LucideIcons.x,
              label: 'Đóng ảnh',
              color: AppColors.onDark,
              background: AppColors.ink,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}
