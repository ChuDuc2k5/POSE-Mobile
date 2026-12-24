import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/chat_models.dart';
import '../../models/photo_chat_models.dart';
import 'chat_property_card_parts.dart';
import 'photo_comparison_format.dart';

class PhotoComparisonHeader extends StatelessWidget {
  const PhotoComparisonHeader({
    super.key,
    required this.comparison,
    required this.photos,
    required this.sources,
    required this.columnWidth,
  });

  final PhotoComparison comparison;
  final List<ChatPhoto> photos;
  final List<ChatSource> sources;
  final double columnWidth;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (final PhotoColumn column in comparison.columns)
        SizedBox(width: columnWidth, child: _column(context, column)),
    ],
  );

  Widget _column(BuildContext context, PhotoColumn column) {
    final int? number = column.images.isEmpty
        ? column.number
        : column.images.first;
    final ChatSource? source = _sourceFor(column);
    final String title = column.title?.trim().isNotEmpty == true
        ? column.title!
        : 'Căn ${column.number ?? ''}'.trim();
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: columnWidth - 12,
            height: 58,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _photo(number),
                ),
                if (number != null)
                  Positioned(left: 4, top: 4, child: _number(number)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          source == null
              ? Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                )
              : ChatPropertyLink(
                  label: 'Mở chi tiết ${source.property.name}',
                  onPressed: () =>
                      context.push('/properties/${source.property.id}'),
                  child: Text(
                    source.property.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
          const SizedBox(height: 2),
          photoComparisonSourceLabel(column),
        ],
      ),
    );
  }

  Widget _photo(int? number) {
    final ChatPhoto? photo =
        number == null || number < 1 || number > photos.length
        ? null
        : photos[number - 1];
    return photo == null
        ? const ColoredBox(
            color: AppColors.stone,
            child: Icon(LucideIcons.image, color: AppColors.muted),
          )
        : Image.memory(
            photo.bytes,
            fit: BoxFit.cover,
            cacheWidth: (columnWidth * 2).round(),
            errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.stone),
          );
  }

  Widget _number(int number) => Container(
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
  );

  ChatSource? _sourceFor(PhotoColumn column) {
    if (column.propertyId == null) return null;
    for (final ChatSource source in sources) {
      if (source.property.id == column.propertyId) return source;
    }
    return null;
  }
}
