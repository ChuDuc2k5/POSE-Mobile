import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../property/models/detail_choices.dart';
import '../../../property/models/property_filters.dart';

/// Bathrooms, direction, legal papers and furniture in the filter sheet.
class DetailFilterSections extends StatelessWidget {
  const DetailFilterSections({
    super.key,
    required this.filters,
    required this.onChanged,
  });

  final PropertyFilters filters;
  final ValueChanged<PropertyFilters> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      _title('PHÒNG TẮM'),
      Wrap(
        spacing: 8,
        children: <Widget>[
          for (int value = 1; value <= 5; value++)
            _choice(
              '$value+ PT',
              filters.bathrooms == value,
              () => onChanged(
                filters.copyWith(
                  bathrooms: filters.bathrooms == value ? null : value,
                ),
              ),
            ),
        ],
      ),
      _title('HƯỚNG'),
      _many<HomeDirection>(
        HomeDirection.values,
        filters.directions,
        (value) => value.label,
        (next) => onChanged(filters.copyWith(directions: next)),
      ),
      _title('PHÁP LÝ'),
      _many<LegalPaper>(
        LegalPaper.values,
        filters.legal,
        (value) => value.label,
        (next) => onChanged(filters.copyWith(legal: next)),
      ),
      _title('NỘI THẤT'),
      _many<FurnitureLevel>(
        FurnitureLevel.values,
        filters.furniture,
        (value) => value.label,
        (next) => onChanged(filters.copyWith(furniture: next)),
      ),
      const SizedBox(height: 10),
      const Text(
        'Bốn mục này chỉ tìm được những tin có ghi rõ thông tin.',
        style: AppTextStyles.caption,
      ),
    ],
  );

  Widget _title(String label) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 9),
    child: Text(label, style: AppTextStyles.mono(fontSize: 10)),
  );

  Widget _many<T>(
    List<T> values,
    Set<T> chosen,
    String Function(T value) label,
    ValueChanged<Set<T>> change,
  ) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: <Widget>[
      for (final T value in values)
        _choice(label(value), chosen.contains(value), () {
          final Set<T> next = <T>{...chosen};
          if (!next.remove(value)) next.add(value);
          change(next);
        }),
    ],
  );

  Widget _choice(String label, bool selected, VoidCallback onTap) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    selectedColor: AppColors.ink,
    checkmarkColor: AppColors.onDark,
    side: const BorderSide(color: AppColors.line),
    labelStyle: TextStyle(color: selected ? AppColors.onDark : AppColors.ink),
  );
}
