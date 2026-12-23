import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../appointment/views/booking_sheet.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';
import 'chat_property_card_parts.dart';

class ChatBookingCard extends StatefulWidget {
  const ChatBookingCard({super.key, required this.property});

  final Property property;

  @override
  State<ChatBookingCard> createState() => _ChatBookingCardState();
}

class _ChatBookingCardState extends State<ChatBookingCard> {
  bool _opening = false;

  @override
  Widget build(BuildContext context) {
    final Property property = widget.property;
    final bool available = property.availability == Availability.available;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: HoverLift(
        radius: 14,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                width: 72,
                height: 72,
                child: PropertyImage(
                  propertyCoverUrl(context, property),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      property.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.label,
                    ),
                    Text(
                      priceLabel(property),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PrimaryButton(
                      label: available
                          ? 'Chọn lịch xem'
                          : availabilityLabel(
                              property.availability,
                              property.transactionType,
                            ),
                      onPressed: available
                          ? () => _book(context, property)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _book(BuildContext context, Property property) async {
    if (_opening) return;
    _opening = true;
    try {
      await showBookingSheet(context, property);
    } finally {
      _opening = false;
    }
  }
}
