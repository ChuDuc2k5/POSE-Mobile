import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../models/property.dart';
import '../../models/property_detail.dart';
import 'detail_sections_content.dart';
import 'property_card.dart';

class DetailSheet extends StatelessWidget {
  const DetailSheet({
    super.key,
    required this.detail,
    required this.similar,
    required this.descriptionExpanded,
    required this.onDescriptionToggle,
    required this.onProjectTap,
    required this.onMapTap,
    required this.onDocumentTap,
    required this.onSimilarTap,
    required this.onReport,
  });

  final PropertyDetail detail;
  final List<Property> similar;
  final bool descriptionExpanded;
  final VoidCallback onDescriptionToggle;
  final VoidCallback? onProjectTap;
  final VoidCallback onMapTap;
  final Future<void> Function(PropertyMedia document) onDocumentTap;
  final ValueChanged<Property> onSimilarTap;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final Property property = detail.item;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      decoration: const BoxDecoration(
        color: AppColors.bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DetailSummary(property: property, onMapTap: onMapTap),
          const SizedBox(height: 22),
          DetailSpecStrip(property: property, details: detail.details),
          const SizedBox(height: 28),
          const DetailSectionTitle('Thông tin sản phẩm'),
          const SizedBox(height: 10),
          DetailInfoTable(
            property: property,
            details: detail.details,
            project: detail.project,
            onProjectTap: onProjectTap,
          ),
          const SizedBox(height: 10),
          Text(
            'Thông tin tổng hợp từ nội dung tin đăng, vui lòng xác nhận lại với chuyên viên.',
            style: AppTextStyles.caption.copyWith(color: AppColors.muted),
          ),
          LinkButton(
            onPressed: onReport,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: const Text('Báo tin sai hoặc đã bán'),
          ),
          if (property.description.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 28),
            DetailDescription(
              text: property.description.trim(),
              expanded: descriptionExpanded,
              onToggle: onDescriptionToggle,
            ),
          ],
          if (detail.amenities.isNotEmpty) ...<Widget>[
            const SizedBox(height: 22),
            const DetailSectionTitle('Tiện ích'),
            const SizedBox(height: 12),
            DetailAmenities(items: detail.amenities),
          ],
          if (property.location.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 28),
            const DetailSectionTitle('Vị trí'),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  LucideIcons.mapPin,
                  size: 17,
                  color: AppColors.muted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(property.location, style: AppTextStyles.body),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SecondaryButton(label: 'Mở bản đồ', onPressed: onMapTap),
          ],
          if (detail.documents.isNotEmpty) ...<Widget>[
            const SizedBox(height: 28),
            const DetailSectionTitle('Tài liệu'),
            const SizedBox(height: 8),
            ...detail.documents.map(
              (PropertyMedia document) => DetailDocumentRow(
                document: document,
                onTap: () => onDocumentTap(document),
              ),
            ),
          ],
          if (similar.isNotEmpty) ...<Widget>[
            const SizedBox(height: 28),
            const DetailSectionTitle('Bất động sản tương tự'),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  for (
                    int index = 0;
                    index < similar.length;
                    index++
                  ) ...<Widget>[
                    if (index > 0) const SizedBox(width: 12),
                    PropertyCard.carousel(
                      property: similar[index],
                      width: 248,
                      onTap: () => onSimilarTap(similar[index]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
