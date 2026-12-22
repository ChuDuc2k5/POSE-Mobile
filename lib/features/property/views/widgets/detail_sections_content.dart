import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../models/property.dart';
import '../../models/property_detail.dart';
import '../../models/property_format.dart';
import '../../models/project_summary.dart';

class DetailSectionTitle extends StatelessWidget {
  const DetailSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: AppTextStyles.mono(
        color: AppColors.muted,
        fontSize: 11,
      ).copyWith(letterSpacing: 1.1),
    );
  }
}

class DetailSummary extends StatelessWidget {
  const DetailSummary({
    super.key,
    required this.property,
    required this.onMapTap,
  });

  final Property property;
  final VoidCallback onMapTap;

  @override
  Widget build(BuildContext context) {
    final String title = property.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 7,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            if (property.transactionType != TransactionType.unknown)
              _DetailPill(
                label: property.transactionType.label,
                color: property.transactionType == TransactionType.rent
                    ? AppColors.accent
                    : AppColors.ink,
              ),
            if (property.availability != Availability.unknown)
              _DetailPill(
                label: property.availability.labelFor(property.transactionType),
                color: property.availability == Availability.available
                    ? AppColors.success
                    : AppColors.muted,
                light: true,
              ),
            if (property.code.trim().isNotEmpty)
              Text(
                property.code.trim(),
                style: AppTextStyles.mono(fontSize: 10),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(title, style: AppTextStyles.heading.copyWith(fontSize: 22)),
        if (property.location.trim().isNotEmpty) ...<Widget>[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(LucideIcons.mapPin, size: 15, color: AppColors.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  property.location,
                  style: AppTextStyles.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              LinkButton(
                onPressed: onMapTap,
                child: Text(
                  'Xem bản đồ',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        Text(
          'GIÁ CÔNG BỐ',
          style: AppTextStyles.mono(color: AppColors.muted, fontSize: 9),
        ),
        const SizedBox(height: 3),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Flexible(
              child: Text(
                priceLabel(property),
                style: AppTextStyles.heading.copyWith(fontSize: 25),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (unitPriceLabel(property) case final String unit) ...<Widget>[
              const SizedBox(width: 8),
              Text(unit, style: AppTextStyles.caption),
            ],
          ],
        ),
      ],
    );
  }
}

class _DetailPill extends StatelessWidget {
  const _DetailPill({
    required this.label,
    required this.color,
    this.light = false,
  });

  final String label;
  final Color color;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: light ? color.withValues(alpha: .12) : color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: light ? color : AppColors.onDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class DetailSpecStrip extends StatelessWidget {
  const DetailSpecStrip({
    super.key,
    required this.property,
    required this.details,
  });

  final Property property;
  final PropertyDetails details;

  @override
  Widget build(BuildContext context) {
    final List<_DetailSpec> specs = <_DetailSpec>[
      if (areaLabel(property.area) case final String value)
        _DetailSpec(LucideIcons.maximize2, value, 'Diện tích'),
      if (bedroomsLabel(property.bedrooms) case final String value)
        _DetailSpec(LucideIcons.bedDouble, value, 'Phòng ngủ'),
      if ((details.bathrooms ?? property.bathrooms) case final int value
          when value > 0)
        _DetailSpec(LucideIcons.bath, '$value', 'Phòng tắm'),
      if ((details.direction ?? property.direction) case final String value
          when value.isNotEmpty)
        _DetailSpec(LucideIcons.compass, value, 'Hướng'),
    ];
    if (specs.length < 2 && property.propertyType != PropertyType.unknown) {
      specs.add(
        _DetailSpec(
          LucideIcons.building2,
          property.propertyType.label,
          'Loại hình',
        ),
      );
    }
    final List<_DetailSpec> visible = specs.take(4).toList(growable: false);
    if (visible.isEmpty) {
      return const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line.withValues(alpha: .65)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          for (int index = 0; index < visible.length; index++)
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: index == 0
                      ? null
                      : Border(
                          left: BorderSide(
                            color: AppColors.line.withValues(alpha: .65),
                          ),
                        ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 3,
                  ),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        visible[index].icon,
                        size: 16,
                        color: AppColors.muted,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        visible[index].value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        visible[index].label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailSpec {
  const _DetailSpec(this.icon, this.value, this.label);

  final IconData icon;
  final String value;
  final String label;
}

class DetailInfoTable extends StatelessWidget {
  const DetailInfoTable({
    super.key,
    required this.property,
    required this.details,
    required this.project,
    required this.onProjectTap,
  });

  final Property property;
  final PropertyDetails details;
  final ProjectSummary? project;
  final VoidCallback? onProjectTap;

  @override
  Widget build(BuildContext context) {
    final List<_DetailInfo> rows = <_DetailInfo>[
      if (property.code.trim().isNotEmpty)
        _DetailInfo('Mã sản phẩm', property.code),
      if (property.propertyType != PropertyType.unknown)
        _DetailInfo('Loại bất động sản', property.propertyType.label),
      if (property.transactionType != TransactionType.unknown)
        _DetailInfo('Hình thức', property.transactionType.label),
      if (project case final ProjectSummary value when value.name.isNotEmpty)
        _DetailInfo('Dự án', value.name, onTap: onProjectTap),
      if (details.floor case final int value) _DetailInfo('Tầng', '$value'),
      if (details.floors case final int value) _DetailInfo('Số tầng', '$value'),
      if (details.legal case final String value when value.isNotEmpty)
        _DetailInfo('Pháp lý', value),
      if (details.furniture case final String value when value.isNotEmpty)
        _DetailInfo('Nội thất', value),
      if (property.availability != Availability.unknown)
        _DetailInfo(
          'Trạng thái',
          property.availability.labelFor(property.transactionType),
        ),
      if (property.updatedAt case final DateTime value)
        _DetailInfo('Cập nhật', _dateLabel(value.toLocal())),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.line.withValues(alpha: .65)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: <Widget>[
          for (int index = 0; index < rows.length; index++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: index == 0
                    ? null
                    : Border(
                        top: BorderSide(
                          color: AppColors.line.withValues(alpha: .65),
                        ),
                      ),
              ),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: rows[index].onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      SizedBox(
                        width: 118,
                        child: Text(
                          rows[index].label,
                          style: AppTextStyles.caption,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          rows[index].value,
                          textAlign: TextAlign.right,
                          style: AppTextStyles.label.copyWith(
                            color: rows[index].onTap == null
                                ? AppColors.ink
                                : AppColors.accent,
                          ),
                        ),
                      ),
                      if (rows[index].onTap != null) ...<Widget>[
                        const SizedBox(width: 4),
                        const Icon(
                          LucideIcons.chevronRight,
                          size: 15,
                          color: AppColors.accent,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _dateLabel(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)}/${date.year}';
  }
}

class _DetailInfo {
  const _DetailInfo(this.label, this.value, {this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;
}

class DetailDescription extends StatelessWidget {
  const DetailDescription({
    super.key,
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = AppTextStyles.body.copyWith(color: AppColors.ink);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextPainter painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 6,
        )..layout(maxWidth: constraints.maxWidth);
        final bool long = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const DetailSectionTitle('Mô tả'),
            const SizedBox(height: 8),
            Text(
              text,
              maxLines: long && !expanded ? 6 : null,
              overflow: long && !expanded
                  ? TextOverflow.ellipsis
                  : TextOverflow.visible,
              style: style,
            ),
            if (long) ...<Widget>[
              const SizedBox(height: 6),
              TextButton(
                onPressed: onToggle,
                style: TextButton.styleFrom(
                  minimumSize: const Size(44, 44),
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                child: Text(expanded ? 'Thu gọn' : 'Xem thêm'),
              ),
            ],
          ],
        );
      },
    );
  }
}

class DetailAmenities extends StatelessWidget {
  const DetailAmenities({super.key, required this.items});

  final List<Amenity> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 96,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (BuildContext context, int index) {
        final Amenity item = items[index];
        return Column(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: AppColors.stone,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _amenityIcon(item.key),
                size: 18,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              item.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.caption,
            ),
          ],
        );
      },
    );
  }

  static IconData _amenityIcon(String key) {
    return switch (key.toLowerCase()) {
      'pool' => LucideIcons.waves,
      'gym' => LucideIcons.dumbbell,
      'park' => LucideIcons.trees,
      'school' => LucideIcons.graduationCap,
      'market' => LucideIcons.shoppingCart,
      'security' => LucideIcons.shieldCheck,
      'parking' => LucideIcons.car,
      'bbq' => LucideIcons.flame,
      'elevator' => LucideIcons.arrowUpDown,
      'balcony' => LucideIcons.sun,
      _ => LucideIcons.sparkles,
    };
  }
}

class DetailDocumentRow extends StatelessWidget {
  const DetailDocumentRow({
    super.key,
    required this.document,
    required this.onTap,
  });

  final PropertyMedia document;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        minVerticalPadding: 8,
        leading: const CircleAvatar(
          backgroundColor: AppColors.stone,
          child: Icon(LucideIcons.fileText, size: 18, color: AppColors.muted),
        ),
        title: Text(
          document.name.isEmpty ? 'Tài liệu' : document.name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.label,
        ),
        trailing: const Icon(
          LucideIcons.externalLink,
          size: 18,
          color: AppColors.muted,
        ),
        onTap: onTap,
      ),
    );
  }
}
