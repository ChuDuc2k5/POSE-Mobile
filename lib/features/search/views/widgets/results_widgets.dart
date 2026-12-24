import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_filters.dart';
import '../../utils/filter_formatters.dart';

class ResultsChips extends StatelessWidget {
  const ResultsChips({
    super.key,
    required this.filters,
    required this.onRemove,
    required this.onClear,
  });

  final PropertyFilters filters;
  final ValueChanged<String> onRemove;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final List<_ChipData> chips = <_ChipData>[
      if (filters.q case final String value when value.trim().isNotEmpty)
        _ChipData('q', value),
      if (filters.transaction case final TransactionType value)
        _ChipData('transaction', transactionTypeLabel(value)),
      if (filters.project != null) _ChipData('project', filters.project!.name),
      if (filters.location case final String value when value.isNotEmpty)
        _ChipData('location', value),
      ...filters.types.map(
        (PropertyType value) => _ChipData('type:${value.name}', value.label),
      ),
      if (filters.minPrice != null || filters.maxPrice != null)
        _ChipData(
          'price',
          formatFilterRange(
            min: filters.minPrice,
            max: filters.maxPrice,
            price: true,
          ),
        ),
      if (filters.minArea != null || filters.maxArea != null)
        _ChipData(
          'area',
          formatFilterRange(
            min: filters.minArea,
            max: filters.maxArea,
            price: false,
          ),
        ),
      if (filters.bedrooms case final int value)
        _ChipData('bedrooms', '$value+ phòng ngủ'),
      if (filters.bathrooms case final int value)
        _ChipData('bathrooms', '$value+ phòng tắm'),
      if (filters.directions.isNotEmpty)
        _ChipData(
          'directions',
          'Hướng ${filters.directions.map((value) => value.label).join(', ')}',
        ),
      if (filters.legal.isNotEmpty)
        _ChipData(
          'legal',
          filters.legal.map((value) => value.label).join(', '),
        ),
      if (filters.furniture.isNotEmpty)
        _ChipData(
          'furniture',
          filters.furniture.map((value) => value.label).join(', '),
        ),
      if (filters.availability case final Availability value)
        _ChipData(
          'availability',
          availabilityLabel(value, filters.transaction ?? TransactionType.sale),
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: <Widget>[
          ...chips.map(
            (_ChipData chip) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InputChip(
                label: Text(
                  chip.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onDeleted: () => onRemove(chip.key),
                deleteIcon: const Icon(LucideIcons.x, size: 15),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.line),
              ),
            ),
          ),
          if (chips.length > 1)
            TextButton(
              onPressed: onClear,
              style: TextButton.styleFrom(minimumSize: const Size(90, 42)),
              child: Text(
                'Xoá tất cả',
                style: AppTextStyles.link.copyWith(fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}

class ResultsToolbar extends StatelessWidget {
  const ResultsToolbar({
    super.key,
    required this.total,
    required this.sort,
    required this.hasQuery,
    required this.grid,
    required this.onSort,
    required this.onGridChanged,
  });

  final int total;
  final PropertySort? sort;
  final bool hasQuery;
  final bool grid;
  final VoidCallback onSort;
  final ValueChanged<bool> onGridChanged;

  @override
  Widget build(BuildContext context) {
    final PropertySort current =
        sort ?? (hasQuery ? PropertySort.relevance : PropertySort.newest);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text('$total bất động sản', style: AppTextStyles.label),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Flexible(
              child: TextButton.icon(
                onPressed: onSort,
                icon: const Icon(LucideIcons.arrowDownUp, size: 16),
                label: Text(
                  current.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 2),
            ToggleButtons(
              isSelected: <bool>[!grid, grid],
              onPressed: (int index) => onGridChanged(index == 1),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              borderRadius: BorderRadius.circular(10),
              color: AppColors.muted,
              selectedColor: AppColors.onDark,
              fillColor: AppColors.ink,
              children: const <Widget>[
                Icon(
                  LucideIcons.list,
                  size: 18,
                  semanticLabel: 'Dạng danh sách',
                ),
                Icon(LucideIcons.grid2x2, size: 18, semanticLabel: 'Dạng lưới'),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class ResultsEmptyState extends StatelessWidget {
  const ResultsEmptyState({
    super.key,
    required this.onReset,
    required this.onAssistant,
  });

  final VoidCallback onReset;
  final VoidCallback onAssistant;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.stone,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.searchX,
                size: 34,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Không có sản phẩm phù hợp',
              style: AppTextStyles.heading,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 7),
            const Text(
              'Thử nới khoảng giá hoặc bỏ bớt bộ lọc.',
              style: AppTextStyles.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onReset,
                child: const Text('Đặt lại bộ lọc'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: onAssistant,
                child: const Text('Hỏi Trợ lý AI'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipData {
  const _ChipData(this.key, this.label);

  final String key;
  final String label;
}
