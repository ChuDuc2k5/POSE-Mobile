import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/property_navigation.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../appointment/views/booking_sheet.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_detail.dart';
import '../../../property/services/property_service.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../models/compare_rows.dart';

/// Two or three homes in columns, each figure under its own heading so the
/// columns stay wide enough on a phone.
class CompareTable extends StatelessWidget {
  const CompareTable({super.key, required this.homes, required this.onRemove});

  final List<PropertyDetail> homes;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    final List<CompareRow> rows = compareRows(homes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _columns(<Widget>[for (final home in homes) _head(context, home)]),
        const SizedBox(height: 14),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int index = 0; index < rows.length; index++) ...<Widget>[
                if (index > 0) const Divider(height: 1, color: AppColors.stone),
                _row(rows[index]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 6),
        _columns(<Widget>[for (final home in homes) _book(context, home.item)]),
      ],
    );
  }

  Widget _columns(List<Widget> children) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      for (int index = 0; index < children.length; index++) ...<Widget>[
        if (index > 0) const SizedBox(width: 10),
        Expanded(child: children[index]),
      ],
    ],
  );

  Widget _head(BuildContext context, PropertyDetail home) {
    final String title = _title(home.item);
    final String? cover =
        home.item.coverId ??
        (home.images.isEmpty ? null : home.images.first.id);
    return Stack(
      children: <Widget>[
        Semantics(
          button: true,
          label: 'Xem $title',
          child: Pressable(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => openProperty(context, home.item.id),
              child: ExcludeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    SizedBox(
                      height: 104,
                      width: double.infinity,
                      child: PropertyImage(
                        cover == null
                            ? null
                            : context.read<PropertyService>().imageUrl(cover),
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 2,
          top: 2,
          child: MotionIconButton(
            icon: LucideIcons.x,
            label: 'Bỏ $title khỏi so sánh',
            showTooltip: false,
            onPressed: () => onRemove(home.item.id),
          ),
        ),
      ],
    );
  }

  Widget _row(CompareRow row) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(row.label, style: AppTextStyles.caption),
          const SizedBox(height: 4),
          _columns(<Widget>[
            for (int index = 0; index < row.values.length; index++)
              _value(row, index),
          ]),
        ],
      ),
    ),
  );

  Widget _value(CompareRow row, int index) {
    final String value = row.values[index] ?? '';
    final bool best = row.best.contains(index);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          value.isEmpty ? '–' : value,
          semanticsLabel: value.isEmpty ? 'không ghi rõ' : null,
          style: AppTextStyles.body.copyWith(
            color: value.isEmpty ? AppColors.muted : AppColors.ink,
            fontWeight: best ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (best)
          Text(
            row.badge,
            style: AppTextStyles.caption.copyWith(color: AppColors.success),
          ),
      ],
    );
  }

  Widget _book(BuildContext context, Property item) =>
      item.availability == Availability.available
      ? LinkButton(
          onPressed: () => showBookingSheet(context, item),
          child: const FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('Đặt lịch xem'),
          ),
        )
      : const SizedBox.shrink();

  String _title(Property item) =>
      item.name.trim().replaceAll(RegExp(r'\s+'), ' ');
}
