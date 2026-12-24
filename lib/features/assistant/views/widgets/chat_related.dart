import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/entrance.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/link_button.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../models/chat_models.dart';
import 'chat_property_card_parts.dart';

export 'chat_booking_card.dart';

class RelatedPropertyRows extends StatelessWidget {
  const RelatedPropertyRows({super.key, required this.sources, this.clock});

  final List<ChatSource> sources;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    if (sources.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Entrance(
          child: Text('Có thể bạn quan tâm', style: AppTextStyles.label),
        ),
        const SizedBox(height: 8),
        for (int index = 0; index < sources.length; index++)
          Entrance(
            index: index,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: HoverLift(
                radius: 14,
                child: _RelatedRow(source: sources[index], clock: clock),
              ),
            ),
          ),
      ],
    );
  }
}

class _RelatedRow extends StatefulWidget {
  const _RelatedRow({required this.source, this.clock});

  final ChatSource source;
  final DateTime Function()? clock;

  @override
  State<_RelatedRow> createState() => _RelatedRowState();
}

class _RelatedRowState extends State<_RelatedRow> {
  DateTime? _lastOpen;

  @override
  Widget build(BuildContext context) {
    final Property property = widget.source.property;
    return Semantics(
      container: true,
      button: true,
      label: 'Mở chi tiết ${property.name}',
      onTap: () => _open(context),
      child: ExcludeSemantics(
        child: LinkButton(
          onPressed: () => _open(context),
          style: const ButtonStyle(
            padding: WidgetStatePropertyAll(EdgeInsets.zero),
            minimumSize: WidgetStatePropertyAll(Size.zero),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: <Widget>[
                SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      PropertyImage(
                        propertyCoverUrl(context, property),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ],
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
                      if (property.location.trim().isNotEmpty)
                        Text(
                          property.location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption,
                        ),
                      Text(
                        priceLabel(property),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (property.availability != Availability.available)
                        Text(
                          availabilityLabel(
                            property.availability,
                            property.transactionType,
                          ),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.accent,
                          ),
                        ),
                    ],
                  ),
                ),
                const Icon(
                  LucideIcons.chevronRight,
                  size: 18,
                  color: AppColors.muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final DateTime now = (widget.clock ?? DateTime.now)();
    if (_lastOpen != null && now.difference(_lastOpen!).inMilliseconds < 500) {
      return;
    }
    _lastOpen = now;
    try {
      await context.push('/properties/${widget.source.property.id}');
    } catch (_) {}
  }
}
