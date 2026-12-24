import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/hover_lift.dart';
import '../../../../core/widgets/motion_icon_button.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/secondary_button.dart';
import '../../../appointment/views/booking_sheet.dart';
import '../../../property/controllers/favorites_controller.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../models/chat_models.dart';
import 'chat_property_card_parts.dart';

class ChatPropertyCard extends StatefulWidget {
  const ChatPropertyCard({
    super.key,
    required this.source,
    required this.highlighted,
    this.label,
    this.clock,
  });

  final ChatSource source;
  final bool highlighted;
  final String? label;
  final DateTime Function()? clock;

  @override
  State<ChatPropertyCard> createState() => _ChatPropertyCardState();
}

class _ChatPropertyCardState extends State<ChatPropertyCard> {
  bool _bookingOpening = false;
  DateTime? _lastDetailOpen;
  bool _pendingHeartPop = false;
  bool? _lastSaved;
  int _heartVersion = 0;

  @override
  Widget build(BuildContext context) {
    final Property property = widget.source.property;
    final FavoritesController favorites = context.watch<FavoritesController>();
    final bool available = property.availability == Availability.available;
    final bool saved = favorites.isSaved(property.id);
    if (_lastSaved == null) {
      _lastSaved = saved;
    } else if (_lastSaved != saved) {
      if (_pendingHeartPop) _heartVersion++;
      _pendingHeartPop = false;
      _lastSaved = saved;
    }
    final String? cover = propertyCoverUrl(context, property);
    // Two buttons side by side would break their words on a narrow phone.
    final bool stacked =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.15;
    final Widget saveButton = SecondaryButton(
      label: favorites.isBusy(property.id)
          ? 'Đang lưu…'
          : saved
          ? 'Đã lưu'
          : 'Lưu',
      onPressed: favorites.isBusy(property.id)
          ? null
          : () => _toggleFavorite(context, property.id),
      child: ChatFavoriteLabel(
        saved: saved,
        busy: favorites.isBusy(property.id),
        version: _heartVersion,
      ),
    );
    final Widget bookButton = PrimaryButton(
      label: available
          ? 'Đặt lịch xem'
          : availabilityLabel(property.availability, property.transactionType),
      onPressed: available ? () => _book(context, property) : null,
    );
    return HoverLift(
      radius: 18,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: widget.highlighted ? AppColors.accent : AppColors.line,
            width: widget.highlighted ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            SizedBox(
              height: 150,
              width: double.infinity,
              child: Stack(
                children: <Widget>[
                  Positioned.fill(
                    child: ChatPropertyLink(
                      label: 'Mở chi tiết ${property.name}',
                      onPressed: () => _open(context, property),
                      child: SizedBox.expand(child: PropertyImage(cover)),
                    ),
                  ),
                  if (widget.source.number != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: ChatPropertyNumberBadge(widget.source.number!),
                    ),
                  if (widget.label != null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: ChatPropertyStatusPill(
                        label: widget.label!,
                        available: widget.label == 'Có trên TERAVA',
                      ),
                    ),
                  if (widget.label == null)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: ChatPropertyStatusPill(
                        label: availabilityLabel(
                          property.availability,
                          property.transactionType,
                        ),
                        available: available,
                      ),
                    ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: MotionIconButton(
                      icon: LucideIcons.arrowUpRight,
                      label: 'Mở chi tiết căn này',
                      background: AppColors.surface,
                      onPressed: () => _open(context, property),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(property.code, style: AppTextStyles.mono()),
                    ChatPropertyLink(
                      label: 'Mở chi tiết ${property.name}',
                      onPressed: () => _open(context, property),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          property.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label,
                        ),
                      ),
                    ),
                    if (property.location.trim().isNotEmpty)
                      ChatPropertyInfoLine(
                        icon: LucideIcons.mapPin,
                        value: property.location,
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: <Widget>[
                          if (areaLabel(property.area) != null)
                            ChatPropertyFact(
                              icon: LucideIcons.maximize2,
                              value: areaLabel(property.area)!,
                            ),
                          if (bedroomsLabel(property.bedrooms) != null)
                            ChatPropertyFact(
                              icon: LucideIcons.bedDouble,
                              value: bedroomsLabel(property.bedrooms)!,
                            ),
                          if (property.direction?.trim().isNotEmpty == true)
                            ChatPropertyFact(
                              icon: LucideIcons.compass,
                              value: property.direction!,
                            ),
                        ],
                      ),
                    ),
                    Text(
                      priceLabel(property),
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.accent,
                        fontSize: 16,
                      ),
                    ),
                    if (widget.source.reason?.trim().isNotEmpty == true)
                      Text(
                        widget.source.reason!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1, color: AppColors.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: stacked
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        bookButton,
                        const SizedBox(height: 8),
                        saveButton,
                      ],
                    )
                  : Row(
                      children: <Widget>[
                        Expanded(flex: 2, child: saveButton),
                        const SizedBox(width: 8),
                        Expanded(flex: 3, child: bookButton),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, Property property) async {
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final DateTime now = (widget.clock ?? DateTime.now)();
    if (_lastDetailOpen != null &&
        now.difference(_lastDetailOpen!).inMilliseconds < 500) {
      return;
    }
    _lastDetailOpen = now;
    try {
      await context.push('/properties/${property.id}');
    } catch (_) {}
  }

  Future<void> _book(BuildContext context, Property property) async {
    if (_bookingOpening) return;
    _bookingOpening = true;
    try {
      await showBookingSheet(context, property);
    } finally {
      _bookingOpening = false;
    }
  }

  Future<void> _toggleFavorite(BuildContext context, String id) async {
    _pendingHeartPop = true;
    final String? error;
    try {
      error = await context.read<FavoritesController>().toggle(id);
    } finally {
      _pendingHeartPop = false;
    }
    if (!context.mounted || error == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
  }
}
