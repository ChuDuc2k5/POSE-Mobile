import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../models/property.dart';
import '../../models/property_format.dart';
import '../../services/property_service.dart';
import 'favorite_button.dart';
import 'property_image.dart';

enum _CardVariant { list, grid, carousel }

class PropertyCard extends StatelessWidget {
  const PropertyCard.list({
    super.key,
    required this.property,
    required this.onTap,
  }) : _variant = _CardVariant.list,
       width = null;

  const PropertyCard.grid({
    super.key,
    required this.property,
    required this.onTap,
  }) : _variant = _CardVariant.grid,
       width = null;

  const PropertyCard.carousel({
    super.key,
    required this.property,
    required this.onTap,
    required this.width,
  }) : _variant = _CardVariant.carousel;

  final Property property;
  final VoidCallback onTap;
  final _CardVariant _variant;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final String title = property.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    return Semantics(
      container: true,
      button: true,
      label: '$title, ${priceLabel(property)}',
      child: Pressable(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: _variant == _CardVariant.list ? double.infinity : width,
            child: DecoratedBox(
              decoration: _decoration(),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AspectRatio(aspectRatio: 1.6, child: _image(context)),
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        _variant == _CardVariant.grid ? 10 : 14,
                        10,
                        _variant == _CardVariant.grid ? 10 : 14,
                        13,
                      ),
                      child: _details(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _image(BuildContext context) {
    final String? url = property.coverId == null
        ? null
        : context.read<PropertyService>().imageUrl(property.coverId!);
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        PropertyImage(url),
        if (property.transactionType != TransactionType.unknown)
          Positioned(left: 10, top: 10, child: _pill()),
        Positioned(
          right: 6,
          top: 6,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
            child: FavoriteButton(propertyId: property.id),
          ),
        ),
      ],
    );
  }

  Widget _details(BuildContext context) {
    final String title = property.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final List<_Spec> specs = <_Spec>[
      if (areaLabel(property.area) case final String area)
        _Spec(LucideIcons.maximize2, area),
      if (bedroomsLabel(property.bedrooms) case final String bedrooms)
        _Spec(LucideIcons.bedDouble, bedrooms),
      if (property.bathrooms case final int bathrooms when bathrooms > 0)
        _Spec(LucideIcons.bath, '$bathrooms PT'),
      if (property.direction case final String direction
          when direction.isNotEmpty)
        _Spec(LucideIcons.compass, direction),
    ];
    final bool grid = _variant == _CardVariant.grid;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(fontSize: grid ? 13 : 14),
        ),
        if (property.location.isNotEmpty) ...<Widget>[
          const SizedBox(height: 4),
          Row(
            children: <Widget>[
              const Icon(LucideIcons.mapPin, size: 13, color: AppColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  property.location,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption,
                ),
              ),
            ],
          ),
        ],
        if (specs.isNotEmpty) ...<Widget>[
          const SizedBox(height: 7),
          grid ? _textSpecs(specs) : _iconSpecs(specs),
        ],
        const SizedBox(height: 8),
        Text(
          priceLabel(property),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label.copyWith(
            color: AppColors.ink,
            fontSize: grid ? 16 : 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (unitPriceLabel(property) case final String unit) ...<Widget>[
          const SizedBox(height: 2),
          Text(unit, style: AppTextStyles.caption),
        ],
      ],
    );
  }

  Widget _iconSpecs(List<_Spec> specs) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: specs
          .map(
            (_Spec spec) => Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(spec.icon, size: 13, color: AppColors.muted),
                const SizedBox(width: 3),
                Text(spec.label, style: AppTextStyles.caption),
              ],
            ),
          )
          .toList(),
    );
  }

  Widget _textSpecs(List<_Spec> specs) {
    return Text(
      specs.map((_Spec spec) => spec.label).join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.caption,
    );
  }

  Widget _pill() {
    final bool sale = property.transactionType == TransactionType.sale;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: sale ? AppColors.ink : AppColors.accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          transactionTypeLabel(property.transactionType),
          style: AppTextStyles.caption.copyWith(color: AppColors.onDark),
        ),
      ),
    );
  }

  BoxDecoration _decoration() {
    return BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line.withValues(alpha: .55)),
    );
  }
}

class _Spec {
  const _Spec(this.icon, this.label);

  final IconData icon;
  final String label;
}
