import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../property/models/project_summary.dart';
import '../../property/models/property.dart';
import '../../property/models/property_filters.dart';
import '../../property/services/property_service.dart';
import '../controllers/filter_controller.dart';
import '../utils/filter_formatters.dart';
import 'widgets/detail_filter_sections.dart';
import 'widgets/search_widgets.dart';

Future<PropertyFilters?> showPropertyFilters(
  BuildContext context,
  PropertyFilters initial, {
  PropertyService? service,
  List<ProjectSummary>? projects,
}) {
  final PropertyService resolved = service ?? context.read<PropertyService>();
  return showModalBottomSheet<PropertyFilters>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _FilterSheet(
      service: resolved,
      initial: initial,
      initialProjects: projects,
    ),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({
    required this.service,
    required this.initial,
    this.initialProjects,
  });

  final PropertyService service;
  final PropertyFilters initial;
  final List<ProjectSummary>? initialProjects;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final FilterController _controller = FilterController(
    widget.service,
    widget.initial,
  );
  late final TextEditingController _location = TextEditingController(
    text: widget.initial.location ?? '',
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialProjects != null) {
      _controller.projects = widget.initialProjects!;
    } else {
      _controller.loadProjects();
    }
    _controller.scheduleInitialCount();
  }

  @override
  void dispose() {
    _location.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _locationChanged(String value) {
    _controller.change(
      _controller.draft.copyWith(location: value.trim().isEmpty ? null : value),
    );
  }

  Future<void> _chooseProject() async {
    bool confirmed = false;
    final ProjectSummary? selected =
        await showModalBottomSheet<ProjectSummary?>(
          context: context,
          backgroundColor: AppColors.surface,
          builder: (_) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: <Widget>[
                ListTile(
                  title: const Text('Tất cả dự án'),
                  trailing: _controller.draft.project == null
                      ? const Icon(LucideIcons.check, color: AppColors.accent)
                      : null,
                  onTap: () {
                    confirmed = true;
                    Navigator.pop(context);
                  },
                ),
                ..._controller.projects.map(
                  (ProjectSummary project) => ListTile(
                    title: Text(project.name),
                    subtitle: project.area == null ? null : Text(project.area!),
                    trailing: _controller.draft.project?.id == project.id
                        ? const Icon(LucideIcons.check, color: AppColors.accent)
                        : null,
                    onTap: () {
                      confirmed = true;
                      Navigator.pop(context, project);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
    if (!mounted || !confirmed) return;
    _controller.change(_controller.draft.copyWith(project: selected));
  }

  void _apply() => Navigator.pop(context, _controller.draft);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<FilterController>.value(
      value: _controller,
      child: Consumer<FilterController>(
        builder: (BuildContext context, FilterController controller, _) {
          return AnimatedPadding(
            duration: const Duration(milliseconds: 180),
            padding: MediaQuery.viewInsetsOf(context),
            child: FractionallySizedBox(
              heightFactor: .92,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  children: <Widget>[
                    _header(),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                        children: <Widget>[
                          _section('GIAO DỊCH'),
                          TransactionToggle(
                            value: controller.draft.transaction,
                            onChanged: controller.setTransaction,
                          ),
                          _section('LOẠI HÌNH'),
                          _typeChoices(controller),
                          _section('DỰ ÁN'),
                          _projectButton(controller),
                          _section('KHU VỰC'),
                          _locationField(controller),
                          _section('KHOẢNG GIÁ'),
                          if (controller.draft.transaction == null)
                            const Padding(
                              padding: EdgeInsets.only(bottom: 10),
                              child: Text(
                                'Chọn Mua bán hoặc Cho thuê để lọc theo giá.',
                                style: AppTextStyles.caption,
                              ),
                            )
                          else
                            _priceChoices(controller),
                          _section('DIỆN TÍCH'),
                          _areaChoices(controller),
                          _section('PHÒNG NGỦ'),
                          _bedroomChoices(controller),
                          DetailFilterSections(
                            filters: controller.draft,
                            onChanged: controller.change,
                          ),
                          _section('TÌNH TRẠNG'),
                          _availabilityChoices(controller),
                        ],
                      ),
                    ),
                    _applyBar(controller),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        children: <Widget>[
          const Expanded(child: Text('Bộ lọc', style: AppTextStyles.heading)),
          TextButton(
            onPressed: () {
              _controller.reset();
              _location.clear();
            },
            child: Text(
              'Đặt lại',
              style: AppTextStyles.link.copyWith(fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: 'Đóng bộ lọc',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(LucideIcons.x),
          ),
        ],
      ),
    );
  }

  Widget _section(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 9),
      child: Text(label, style: AppTextStyles.mono(fontSize: 10)),
    );
  }

  Widget _typeChoices(FilterController controller) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: <Widget>[
        _choice(PropertyType.apartment, controller),
        _choice(PropertyType.house, controller),
        _choice(PropertyType.villa, controller),
        _choice(PropertyType.land, controller),
        _choice(PropertyType.office, controller),
        _choice(PropertyType.shop, controller),
      ],
    );
  }

  Widget _choice(PropertyType type, FilterController controller) {
    final bool selected = controller.draft.types.contains(type);
    return FilterChip(
      label: Text(type.label),
      selected: selected,
      onSelected: (_) {
        final Set<PropertyType> next = <PropertyType>{
          ...controller.draft.types,
        };
        if (selected) {
          next.remove(type);
        } else {
          next.add(type);
        }
        controller.change(controller.draft.copyWith(types: next));
      },
      selectedColor: AppColors.ink,
      checkmarkColor: AppColors.onDark,
      side: const BorderSide(color: AppColors.line),
      labelStyle: TextStyle(color: selected ? AppColors.onDark : AppColors.ink),
    );
  }

  Widget _projectButton(FilterController controller) {
    final String label = controller.draft.project?.name ?? 'Tất cả dự án';
    return OutlinedButton(
      onPressed: _chooseProject,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        alignment: Alignment.centerLeft,
        side: const BorderSide(color: AppColors.line),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          const Icon(LucideIcons.chevronDown, size: 18),
        ],
      ),
    );
  }

  Widget _locationField(FilterController controller) {
    return TextField(
      controller: _location,
      maxLength: 120,
      onChanged: _locationChanged,
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        counterText: '',
        hintText: 'Thành phố, quận hoặc địa chỉ',
        prefixIcon: const Icon(LucideIcons.mapPin, size: 18),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
    );
  }

  Widget _priceChoices(FilterController controller) {
    final bool sale = controller.draft.transaction == TransactionType.sale;
    final List<_Range> ranges = sale
        ? const <_Range>[
            _Range(null, 1000000000),
            _Range(1000000000, 3000000000),
            _Range(3000000000, 5000000000),
            _Range(5000000000, 10000000000),
            _Range(10000000000, 20000000000),
            _Range(20000000000, null),
          ]
        : const <_Range>[
            _Range(null, 5000000),
            _Range(5000000, 10000000),
            _Range(10000000, 15000000),
            _Range(15000000, 20000000),
            _Range(20000000, 30000000),
            _Range(30000000, null),
          ];
    return _rangeWrap(ranges, controller, (FilterController c, _Range range) {
      c.change(c.draft.copyWith(minPrice: range.min, maxPrice: range.max));
    }, price: true);
  }

  Widget _areaChoices(FilterController controller) {
    const List<_Range> ranges = <_Range>[
      _Range(null, 50),
      _Range(50, 100),
      _Range(100, 200),
      _Range(200, 500),
      _Range(500, 1000),
      _Range(1000, null),
    ];
    return _rangeWrap(ranges, controller, (FilterController c, _Range range) {
      c.change(c.draft.copyWith(minArea: range.min, maxArea: range.max));
    });
  }

  Widget _rangeWrap(
    List<_Range> ranges,
    FilterController controller,
    void Function(FilterController, _Range) onSelect, {
    bool price = false,
  }) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: ranges.map((_Range range) {
        final bool selected = price
            ? controller.draft.minPrice == range.min &&
                  controller.draft.maxPrice == range.max
            : controller.draft.minArea == range.min &&
                  controller.draft.maxArea == range.max;
        return ChoiceChip(
          label: Text(
            formatFilterRange(min: range.min, max: range.max, price: price),
          ),
          selected: selected,
          onSelected: (_) =>
              onSelect(controller, selected ? const _Range(null, null) : range),
          selectedColor: AppColors.ink,
          labelStyle: TextStyle(
            color: selected ? AppColors.onDark : AppColors.ink,
          ),
          side: const BorderSide(color: AppColors.line),
        );
      }).toList(),
    );
  }

  Widget _bedroomChoices(FilterController controller) {
    return Wrap(
      spacing: 8,
      children: List<Widget>.generate(5, (int index) {
        final int value = index + 1;
        final bool selected = controller.draft.bedrooms == value;
        return ChoiceChip(
          label: Text('$value+'),
          selected: selected,
          onSelected: (_) => controller.change(
            controller.draft.copyWith(bedrooms: selected ? null : value),
          ),
          selectedColor: AppColors.ink,
          labelStyle: TextStyle(
            color: selected ? AppColors.onDark : AppColors.ink,
          ),
          side: const BorderSide(color: AppColors.line),
        );
      }),
    );
  }

  Widget _availabilityChoices(FilterController controller) {
    return Wrap(
      spacing: 8,
      children: <Widget>[
        _availability('Tất cả', null, controller),
        _availability('Đang mở', Availability.available, controller),
        _availability('Đã giữ chỗ', Availability.reserved, controller),
      ],
    );
  }

  Widget _availability(
    String label,
    Availability? value,
    FilterController controller,
  ) {
    final bool selected = controller.draft.availability == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) =>
          controller.change(controller.draft.copyWith(availability: value)),
      selectedColor: AppColors.ink,
      labelStyle: TextStyle(color: selected ? AppColors.onDark : AppColors.ink),
      side: const BorderSide(color: AppColors.line),
    );
  }

  Widget _applyBar(FilterController controller) {
    final String label = switch (controller.countState) {
      FilterCountState.loading => 'Đang đếm…',
      FilterCountState.data when controller.count == 0 =>
        'Không có kết quả phù hợp',
      FilterCountState.data => 'Xem ${controller.count} kết quả',
      _ => 'Xem kết quả',
    };
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _apply,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    if (controller.countState ==
                        FilterCountState.loading) ...<Widget>[
                      const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.onDark,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Flexible(child: Text(label, textAlign: TextAlign.center)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Range {
  const _Range(this.min, this.max);

  final double? min;
  final double? max;
}
