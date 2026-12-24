import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../appointment/utils/appointment_time.dart';
import '../../models/inquiry.dart';
import 'inquiry_status_pill.dart';

class InquiryCard extends StatelessWidget {
  const InquiryCard({super.key, required this.item, required this.onTap});

  final Inquiry item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String sent =
        'Gửi ${appointmentDate(vietnamTime(item.createdAt))} · Mã ${item.code}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label: '${item.title}, ${item.status.label}, $sent',
        onTap: onTap,
        child: ExcludeSemantics(
          child: HoverLift(
            radius: 16,
            child: Pressable(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.label,
                            ),
                          ),
                          const SizedBox(width: 8),
                          InquiryStatusPill(status: item.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(sent, style: AppTextStyles.caption),
                      if (item.message.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          item.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.body,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
