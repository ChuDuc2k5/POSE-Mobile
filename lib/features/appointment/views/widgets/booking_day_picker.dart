import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';

class BookingDayPicker extends StatelessWidget {
  const BookingDayPicker({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelected,
    this.controller,
  });

  /// Width of one day including the gap after it.
  static const double extent = 64;

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final DateTime day = days[index];
          final bool active = _sameDay(day, selected);
          return Semantics(
            button: true,
            excludeSemantics: true,
            onTap: () => onSelected(day),
            selected: active,
            label: _accessibleDate(day),
            child: InkWell(
              onTap: () => onSelected(day),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 56,
                height: 82,
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  color: active ? AppColors.ink : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: active ? AppColors.ink : AppColors.line,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        _weekday(day),
                        style: AppTextStyles.mono(
                          color: active ? AppColors.onDark : AppColors.muted,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day.day}/${day.month}',
                        style: AppTextStyles.label.copyWith(
                          color: active ? AppColors.onDark : AppColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  static String _weekday(DateTime value) {
    const List<String> names = <String>[
      'T2',
      'T3',
      'T4',
      'T5',
      'T6',
      'T7',
      'CN',
    ];
    return names[value.weekday - 1];
  }

  static String _accessibleDate(DateTime value) =>
      '${_weekday(value)} ${value.day}/${value.month}';

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
