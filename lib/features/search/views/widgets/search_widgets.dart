import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../property/models/property.dart';
import '../../../property/models/search_suggestions.dart';
import '../../../property/models/property_format.dart';
import '../../../property/models/project_summary.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../utils/search_text.dart';

class SearchTopBar extends StatelessWidget {
  const SearchTopBar({
    super.key,
    required this.controller,
    required this.onBack,
    required this.onFilter,
    this.onFieldTap,
    this.filterCount = 0,
    this.onSubmitted,
    this.onClear,
    this.readOnly = false,
    this.hint = 'Từ khoá / khu vực',
  });

  final TextEditingController controller;
  final VoidCallback onBack;
  final VoidCallback onFilter;
  final VoidCallback? onFieldTap;
  final int filterCount;
  final VoidCallback? onSubmitted;
  final VoidCallback? onClear;
  final bool readOnly;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        _IconButton(
          icon: LucideIcons.arrowLeft,
          label: 'Quay lại',
          onTap: onBack,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: readOnly ? onFieldTap : null,
            child: Focus(
              child: Builder(
                builder: (BuildContext context) => Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(
                      color: Focus.of(context).hasFocus
                          ? AppColors.ink
                          : AppColors.line,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: IgnorePointer(
                    ignoring: readOnly,
                    child: TextField(
                      controller: controller,
                      readOnly: readOnly,
                      maxLength: 120,
                      autofocus: !readOnly,
                      textInputAction: TextInputAction.search,
                      onSubmitted: onSubmitted == null
                          ? null
                          : (_) => onSubmitted!(),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: hint,
                        prefixIcon: const Icon(LucideIcons.search, size: 18),
                        suffixIcon: readOnly || controller.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Xoá từ khoá',
                                onPressed: onClear,
                                icon: const Icon(LucideIcons.x, size: 18),
                              ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 13,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            _IconButton(
              icon: LucideIcons.slidersHorizontal,
              label: 'Bộ lọc',
              onTap: onFilter,
              dark: true,
            ),
            if (filterCount > 0)
              Positioned(
                right: -2,
                top: -5,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      '$filterCount',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class TransactionToggle extends StatelessWidget {
  const TransactionToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final TransactionType? value;
  final ValueChanged<TransactionType?> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: <Widget>[
          _transaction('Tất cả', null),
          _transaction('Mua bán', TransactionType.sale),
          _transaction('Cho thuê', TransactionType.rent),
        ],
      ),
    );
  }

  Widget _transaction(String label, TransactionType? item) {
    final bool selected = value == item;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(item),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? AppColors.deep : Colors.transparent,
              borderRadius: BorderRadius.circular(21),
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: selected ? AppColors.onDark : AppColors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SuggestionList extends StatelessWidget {
  const SuggestionList({
    super.key,
    required this.query,
    required this.suggestions,
    required this.onSubmit,
    required this.onProject,
    required this.onArea,
    required this.onProperty,
    required this.imageUrl,
  });

  final String query;
  final SearchSuggestions suggestions;
  final VoidCallback onSubmit;
  final ValueChanged<ProjectSummary> onProject;
  final ValueChanged<String> onArea;
  final ValueChanged<String> onProperty;
  final String Function(String id) imageUrl;

  @override
  Widget build(BuildContext context) {
    final bool empty =
        suggestions.projects.isEmpty &&
        suggestions.areas.isEmpty &&
        suggestions.properties.isEmpty;
    return ListView(
      padding: EdgeInsets.only(
        top: 8,
        bottom: MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: <Widget>[
        _row(icon: LucideIcons.search, title: 'Tìm "$query"', onTap: onSubmit),
        if (suggestions.projects.isNotEmpty) ...<Widget>[
          _SuggestionHeader('DỰ ÁN'),
          ...suggestions.projects.map(
            (project) => _row(
              icon: LucideIcons.building2,
              title: project.name,
              subtitle: _summary(project.area, project.total),
              onTap: () => onProject(project),
            ),
          ),
        ],
        if (suggestions.areas.isNotEmpty) ...<Widget>[
          _SuggestionHeader('KHU VỰC'),
          ...suggestions.areas.map(
            (area) => _row(
              icon: LucideIcons.mapPin,
              title: area.name,
              subtitle: '${area.total} tin',
              onTap: () => onArea(area.name),
            ),
          ),
        ],
        if (suggestions.properties.isNotEmpty) ...<Widget>[
          _SuggestionHeader('BẤT ĐỘNG SẢN'),
          ...suggestions.properties.map(
            (property) => _propertyRow(context, property),
          ),
        ],
        if (empty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 30, horizontal: 20),
            child: Text(
              'Chưa có kết quả. Hãy thử từ khoá ngắn hơn.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body,
            ),
          ),
      ],
    );
  }

  Widget _propertyRow(BuildContext context, Property property) {
    final String? url = property.coverId == null
        ? null
        : imageUrl(property.coverId!);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Pressable(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          minVerticalPadding: 6,
          leading: SizedBox(
            width: 56,
            height: 56,
            child: PropertyImage(url, borderRadius: BorderRadius.circular(10)),
          ),
          title: _highlight(property.name, query),
          subtitle: Text(
            '${priceLabel(property)}${property.location.isEmpty ? '' : ' · '}${property.location}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.caption,
          ),
          trailing: const Icon(LucideIcons.chevronRight, size: 18),
          onTap: () => onProperty(property.id),
        ),
      ),
    );
  }

  Widget _row({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minVerticalPadding: 7,
      leading: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.stone,
          borderRadius: BorderRadius.circular(12),
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Icon(icon, size: 18, color: AppColors.muted),
        ),
      ),
      title: _highlight(title, query),
      subtitle: subtitle == null
          ? null
          : Text(subtitle, style: AppTextStyles.caption),
      trailing: const Icon(LucideIcons.arrowUpRight, size: 18),
      onTap: onTap,
    );
  }

  String _summary(String? area, int? total) {
    final List<String> values = <String>[
      if (area != null && area.isNotEmpty) area,
      if (total != null) '$total tin',
    ];
    return values.join(' · ');
  }
}

class _SuggestionHeader extends StatelessWidget {
  const _SuggestionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 0, 8),
      child: Text(text, style: AppTextStyles.mono(fontSize: 10)),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.dark = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox.square(
        dimension: 46,
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          style: IconButton.styleFrom(
            backgroundColor: dark ? AppColors.deep : AppColors.surface,
            foregroundColor: dark ? AppColors.onDark : AppColors.ink,
            side: dark ? null : const BorderSide(color: AppColors.line),
          ),
          icon: Icon(icon, size: 19),
        ),
      ),
    );
  }
}

Text _highlight(String value, String query) {
  return Text.rich(
    TextSpan(
      children: highlightSearchText(value, query)
          .map(
            (SearchTextSegment segment) => TextSpan(
              text: segment.text,
              style: segment.highlighted
                  ? const TextStyle(fontWeight: FontWeight.w700)
                  : null,
            ),
          )
          .toList(),
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: AppTextStyles.label.copyWith(fontWeight: FontWeight.w500),
  );
}
