import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/appointment_slot.dart';

class BookingSlotGrid extends StatelessWidget {
  const BookingSlotGrid({
    super.key,
    required this.slots,
    required this.selected,
    required this.onSelected,
  });

  final List<AppointmentSlot> slots;
  final AppointmentSlot? selected;
  final ValueChanged<AppointmentSlot> onSelected;

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 340 ? 3 : 2;
        final double width =
            (constraints.maxWidth - (columns - 1) * 8) / columns;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: slots
              .map((AppointmentSlot slot) {
                final bool active = identical(slot, selected);
                final bool enabled = slot.available;
                return Semantics(
                  button: true,
                  enabled: enabled,
                  label:
                      '${_time(slot.vietnamStart)} - ${_time(slot.vietnamEnd)}',
                  child: SizedBox(
                    width: width,
                    height: 46,
                    child: OutlinedButton(
                      onPressed: enabled ? () => onSelected(slot) : null,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        foregroundColor: active
                            ? AppColors.onDark
                            : AppColors.ink,
                        backgroundColor: active
                            ? AppColors.ink
                            : AppColors.surface,
                        side: BorderSide(
                          color: active ? AppColors.ink : AppColors.line,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        '${_time(slot.vietnamStart)} - ${_time(slot.vietnamEnd)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: active
                              ? AppColors.onDark
                              : enabled
                              ? AppColors.ink
                              : AppColors.muted,
                          decoration: enabled
                              ? null
                              : TextDecoration.lineThrough,
                          decorationColor: AppColors.muted,
                        ),
                      ),
                    ),
                  ),
                );
              })
              .toList(growable: false),
        );
      },
    );
  }

  static String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}
