import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../models/appointment_slot.dart';

class BookingSalesPicker extends StatelessWidget {
  const BookingSalesPicker({
    super.key,
    required this.sales,
    required this.selected,
    required this.loading,
    required this.onSelected,
  });

  final List<SalesAgent> sales;
  final SalesAgent? selected;
  final bool loading;
  final ValueChanged<SalesAgent?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          button: true,
          selected: selected == null,
          label: 'Để TERAVA chọn giúp',
          child: InkWell(
            onTap: loading ? null : () => onSelected(null),
            borderRadius: BorderRadius.circular(12),
            child: _choiceRow(
              context,
              icon: LucideIcons.sparkles,
              title: 'Để TERAVA chọn giúp',
              subtitle: 'Không chỉ định chuyên viên',
              active: selected == null,
            ),
          ),
        ),
        if (loading)
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: LinearProgressIndicator(minHeight: 2),
          )
        else if (sales.isNotEmpty) ...<Widget>[
          const SizedBox(height: 10),
          const Text(
            'Chọn chuyên viên phù hợp nhất',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 6),
          for (final SalesAgent agent in sales)
            Semantics(
              button: true,
              selected: selected?.id == agent.id,
              label: agent.name,
              child: InkWell(
                onTap: () => onSelected(agent),
                borderRadius: BorderRadius.circular(12),
                child: _choiceRow(
                  context,
                  initials: agent.initials,
                  title: agent.name,
                  subtitle: agent.reason,
                  active: selected?.id == agent.id,
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _choiceRow(
    BuildContext context, {
    IconData? icon,
    String? initials,
    required String title,
    required String subtitle,
    required bool active,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.accentSoft : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppColors.accent : Colors.transparent,
        ),
      ),
      child: Row(
        children: <Widget>[
          CircleAvatar(
            radius: 18,
            backgroundColor: active ? AppColors.accent : AppColors.stone,
            foregroundColor: active ? AppColors.onDark : AppColors.ink,
            child: icon == null
                ? Text(initials ?? '?', style: AppTextStyles.label)
                : Icon(icon, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: AppTextStyles.label),
                if (subtitle.trim().isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption,
                  ),
              ],
            ),
          ),
          Icon(
            active ? LucideIcons.circleCheck : LucideIcons.circle,
            size: 20,
            color: active ? AppColors.accent : AppColors.line,
          ),
        ],
      ),
    );
  }
}
