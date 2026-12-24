import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../../property/services/property_service.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../models/saved_property.dart';

class SavedPropertyCard extends StatelessWidget {
  const SavedPropertyCard({
    super.key,
    required this.item,
    required this.onTap,
    required this.onRemove,
    required this.onBook,
    this.removeIcon = LucideIcons.bookmarkMinus,
    this.removeLabel = 'Bỏ lưu',
    this.chosen,
  });

  final SavedProperty item;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  final VoidCallback onBook;
  final IconData removeIcon;
  final String removeLabel;

  /// Set while homes are being picked: tapping then selects instead of opening.
  final bool? chosen;

  @override
  Widget build(BuildContext context) {
    final Property? property = item.property;
    final Widget card = Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: chosen == true
            ? Border.all(color: AppColors.ink, width: 1.5)
            : Border.all(color: AppColors.line.withValues(alpha: .55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 104,
            height: 112,
            child: PropertyImage(
              property?.coverId == null
                  ? null
                  : context.read<PropertyService>().imageUrl(
                      property!.coverId!,
                    ),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: property == null
                ? _unavailable()
                : _details(property, _title(property)),
          ),
        ],
      ),
    );
    if (property == null) {
      return Semantics(container: true, explicitChildNodes: true, child: card);
    }
    return Semantics(
      container: true,
      explicitChildNodes: true,
      button: true,
      selected: chosen,
      label: '${_title(property)}, ${priceLabel(property)}',
      onTap: onTap,
      child: HoverLift(
        radius: 16,
        child: Pressable(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: onTap,
            child: card,
          ),
        ),
      ),
    );
  }

  Widget _details(Property property, String title) {
    final bool available = property.availability == Availability.available;
    final String specs = <String>[
      ?areaLabel(property.area),
      ?bedroomsLabel(property.bedrooms),
      if (property.direction?.isNotEmpty == true) property.direction!,
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label,
                    ),
                    if (property.location.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        property.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                    if (specs.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        specs,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            chosen == null ? _bookmark(title) : _checkmark(),
          ],
        ),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              ExcludeSemantics(
                child: Text(
                  priceLabel(property),
                  style: AppTextStyles.label.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (available && chosen != null)
                const SizedBox(height: 44)
              else if (available)
                LinkButton(onPressed: onBook, child: const Text('Đặt lịch xem'))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  child: Text(
                    property.availability.labelFor(property.transactionType),
                    style: AppTextStyles.caption,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _unavailable() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(height: 4),
            Text('Tin không còn hiển thị', style: AppTextStyles.label),
            SizedBox(height: 4),
            Text(
              'Bất động sản này đã được gỡ hoặc ngừng đăng.',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
      _bookmark('tin không còn hiển thị'),
    ],
  );

  Widget _checkmark() => Padding(
    padding: const EdgeInsets.all(10),
    child: Icon(
      chosen! ? LucideIcons.circleCheck : LucideIcons.circle,
      size: 24,
      color: chosen! ? AppColors.ink : AppColors.line,
    ),
  );

  Widget _bookmark(String title) => MotionIconButton(
    icon: removeIcon,
    label: '$removeLabel $title',
    color: AppColors.accent,
    showTooltip: false,
    onPressed: onRemove,
  );

  String _title(Property property) =>
      property.name.trim().replaceAll(RegExp(r'\s+'), ' ');
}
