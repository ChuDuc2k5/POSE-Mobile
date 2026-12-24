import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../features/appointment/views/booking_sheet.dart';
import '../controllers/favorites_controller.dart';
import '../../recent/controllers/recently_viewed_controller.dart';
import '../controllers/property_detail_controller.dart';
import '../models/property.dart';
import '../models/property_detail.dart';
import '../models/property_filters.dart';
import '../models/property_format.dart';
import '../services/property_service.dart';
import 'gallery_view.dart';
import 'report_sheet.dart';
import 'widgets/detail_bottom_bar.dart';
import 'widgets/detail_sections.dart';
import 'widgets/detail_skeleton.dart';
import 'widgets/favorite_button.dart';
import 'widgets/property_image.dart';
import 'widgets/state_message.dart';
import 'widgets/waking_notice.dart';

typedef ShareProperty = Future<void> Function(String text, Rect origin);
typedef ExternalUrlLauncher = Future<bool> Function(Uri uri);

class PropertyDetailView extends StatelessWidget {
  const PropertyDetailView({
    super.key,
    required this.id,
    this.shareProperty,
    this.launchExternal,
    this.controller,
  });

  final String id;
  final ShareProperty? shareProperty;
  final ExternalUrlLauncher? launchExternal;
  final PropertyDetailController? controller;

  @override
  Widget build(BuildContext context) {
    final Widget child = _PropertyDetailBody(
      id: id,
      shareProperty: shareProperty,
      launchExternal: launchExternal,
    );
    if (controller != null) {
      return ChangeNotifierProvider<PropertyDetailController>.value(
        value: controller!,
        child: child,
      );
    }
    return ChangeNotifierProvider<PropertyDetailController>(
      create: (BuildContext context) => PropertyDetailController(
        context.read<PropertyService>(),
        context.read<FavoritesController>(),
        context.read<RecentlyViewedController?>()?.record,
      )..load(id),
      child: child,
    );
  }
}

class _PropertyDetailBody extends StatefulWidget {
  const _PropertyDetailBody({
    required this.id,
    required this.shareProperty,
    required this.launchExternal,
  });

  final String id;
  final ShareProperty? shareProperty;
  final ExternalUrlLauncher? launchExternal;

  @override
  State<_PropertyDetailBody> createState() => _PropertyDetailBodyState();
}

class _PropertyDetailBodyState extends State<_PropertyDetailBody> {
  final ScrollController _scrollController = ScrollController();
  late final PageController _imageController;
  int _imageIndex = 0;
  bool _imageGone = false;
  bool _descriptionExpanded = false;

  @override
  void initState() {
    super.initState();
    _imageController = PageController();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _imageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PropertyDetailController controller = context
        .watch<PropertyDetailController>();
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _overlayStyle(controller.status),
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: Stack(
          children: <Widget>[
            _body(context, controller),
            _topBar(context, controller.detail),
            if (controller.waking)
              const Positioned(
                top: 76,
                left: 20,
                right: 20,
                child: WakingNotice(),
              ),
          ],
        ),
        bottomNavigationBar:
            controller.detail == null ||
                controller.status != PropertyDetailStatus.loaded
            ? null
            : DetailBottomBar(
                onAssistant: () => goToAssistant(context),
                onMessages: () => goToMessages(context),
                onBooking: () =>
                    showBookingSheet(context, controller.detail!.item),
                bookingEnabled:
                    controller.detail!.item.availability ==
                    Availability.available,
                bookingLabel:
                    controller.detail!.item.availability ==
                        Availability.available
                    ? 'Đặt lịch xem'
                    : controller.detail!.item.availability.labelFor(
                        controller.detail!.item.transactionType,
                      ),
              ),
      ),
    );
  }

  SystemUiOverlayStyle _overlayStyle(PropertyDetailStatus status) {
    final bool photoVisible =
        status == PropertyDetailStatus.loaded && !_imageGone;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarBrightness: photoVisible ? Brightness.dark : Brightness.light,
      statusBarIconBrightness: photoVisible
          ? Brightness.light
          : Brightness.dark,
    );
  }

  Widget _body(BuildContext context, PropertyDetailController controller) {
    switch (controller.status) {
      case PropertyDetailStatus.idle:
      case PropertyDetailStatus.loading:
        return const DetailSkeleton();
      case PropertyDetailStatus.error:
        return _state(
          context,
          icon: LucideIcons.cloudAlert,
          title: 'Không thể tải bất động sản',
          message: controller.errorMessage ?? 'Vui lòng thử lại.',
          primaryLabel: 'Thử lại',
          onPrimary: controller.retry,
        );
      case PropertyDetailStatus.notFound:
        return _state(
          context,
          icon: LucideIcons.house,
          title: 'Bất động sản không còn hiển thị',
          message: 'Tin đăng này có thể đã được gỡ hoặc không còn xuất bản.',
          primaryLabel: 'Tìm bất động sản khác',
          onPrimary: () => openSearch(context),
        );
      case PropertyDetailStatus.loaded:
        return _loaded(context, controller);
    }
  }

  Widget _state(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String message,
    required String primaryLabel,
    required VoidCallback onPrimary,
  }) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(top: 64),
        child: StateMessage(
          icon: icon,
          title: title,
          message: message,
          primaryLabel: primaryLabel,
          onPrimary: onPrimary,
        ),
      ),
    );
  }

  Widget _loaded(BuildContext context, PropertyDetailController controller) {
    final PropertyDetail detail = controller.detail!;
    return NotificationListener<ScrollNotification>(
      onNotification: (ScrollNotification notification) {
        if (notification.depth != 0 ||
            notification.metrics.axis != Axis.vertical) {
          return false;
        }
        final bool gone = notification.metrics.pixels > 270;
        if (gone != _imageGone && mounted) {
          setState(() => _imageGone = gone);
        }
        return false;
      },
      child: CustomScrollView(
        controller: _scrollController,
        slivers: <Widget>[
          SliverToBoxAdapter(
            child: Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                SizedBox(
                  width: double.infinity,
                  height: 320,
                  child: _hero(context, detail.images),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 294),
                  child: SizedBox(
                    width: double.infinity,
                    child: DetailSheet(
                      detail: detail,
                      similar: controller.similar,
                      descriptionExpanded: _descriptionExpanded,
                      onDescriptionToggle: () => setState(
                        () => _descriptionExpanded = !_descriptionExpanded,
                      ),
                      onProjectTap: detail.project == null
                          ? null
                          : () => openResults(
                              context,
                              PropertyFilters(project: detail.project),
                            ),
                      onMapTap: () => _openMap(context, detail.item.location),
                      onDocumentTap: (PropertyMedia document) =>
                          _openDocument(context, document),
                      onSimilarTap: (Property property) =>
                          openProperty(context, property.id),
                      onReport: () => _report(context, detail.item.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 36)),
        ],
      ),
    );
  }

  Widget _hero(BuildContext context, List<PropertyMedia> images) {
    final PropertyService service = context.read<PropertyService>();
    return SizedBox(
      height: 320,
      child: GestureDetector(
        onTap: images.isEmpty ? null : () => _openGallery(context, images),
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (images.isEmpty)
              const PropertyImage(null)
            else
              PageView.builder(
                controller: _imageController,
                itemCount: images.length,
                onPageChanged: (int index) =>
                    setState(() => _imageIndex = index),
                itemBuilder: (BuildContext context, int index) =>
                    PropertyImage(service.imageUrl(images[index].id)),
              ),
            if (images.isNotEmpty)
              Positioned(
                right: 14,
                bottom: 42,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.deep.withValues(alpha: .76),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    child: Text(
                      '${_imageIndex + 1}/${images.length}',
                      style: AppTextStyles.mono(
                        color: AppColors.onDark,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context, PropertyDetail? detail) {
    final String title =
        detail?.item.name.trim().replaceAll(RegExp(r'\s+'), ' ') ?? '';
    final bool compact = MediaQuery.sizeOf(context).width < 220;
    final Widget actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _circleAction(
          context,
          icon: LucideIcons.share2,
          label: 'Chia sẻ bất động sản',
          onPressed: detail == null
              ? () {}
              : () => _share(context, detail.item),
          onPressedWithContext: detail == null
              ? null
              : (BuildContext buttonContext) =>
                    _share(buttonContext, detail.item),
        ),
        const SizedBox(width: 7),
        if (detail != null) FavoriteButton(propertyId: detail.item.id),
      ],
    );
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: AnimatedContainer(
        key: const ValueKey<String>('property-detail-top-bar'),
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: _imageGone ? AppColors.surface : Colors.transparent,
        ),
        padding: EdgeInsets.only(
          top: MediaQuery.paddingOf(context).top,
          left: 10,
          right: 10,
        ),
        child: SizedBox(
          height: 58,
          child: compact
              ? Row(
                  children: <Widget>[
                    _circleAction(
                      context,
                      icon: LucideIcons.arrowLeft,
                      label: 'Quay lại',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    if (detail != null)
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: actions,
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                  ],
                )
              : Row(
                  children: <Widget>[
                    _circleAction(
                      context,
                      icon: LucideIcons.arrowLeft,
                      label: 'Quay lại',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    if (_imageGone && title.isNotEmpty) ...<Widget>[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label,
                        ),
                      ),
                    ] else
                      const Spacer(),
                    if (detail != null) actions,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _circleAction(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    ValueChanged<BuildContext>? onPressedWithContext,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: SizedBox.square(
        dimension: 44,
        child: Builder(
          builder: (BuildContext buttonContext) => IconButton(
            onPressed: onPressedWithContext == null
                ? onPressed
                : () => onPressedWithContext(buttonContext),
            style: IconButton.styleFrom(
              backgroundColor: _imageGone
                  ? AppColors.stone
                  : AppColors.surface.withValues(alpha: .94),
              foregroundColor: AppColors.ink,
            ),
            icon: Icon(icon, size: 19),
          ),
        ),
      ),
    );
  }

  Future<void> _openGallery(
    BuildContext context,
    List<PropertyMedia> images,
  ) async {
    final int? index = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => GalleryView(
          images: images,
          initialIndex: _imageIndex,
          imageUrlBuilder: context.read<PropertyService>().imageUrl,
          onShare: (BuildContext button) => _share(
            button,
            context.read<PropertyDetailController>().detail!.item,
          ),
          onPageChanged: (int index) {
            if (mounted && index != _imageIndex) {
              setState(() => _imageIndex = index);
            }
          },
        ),
      ),
    );
    if (mounted && _imageController.hasClients) {
      _imageController.jumpToPage(index ?? _imageIndex);
    }
  }

  Future<void> _share(BuildContext context, Property property) async {
    final RenderBox? renderBox = context.findRenderObject() as RenderBox?;
    final Rect origin = renderBox == null
        ? const Rect.fromLTWH(0, 0, 1, 1)
        : renderBox.localToGlobal(Offset.zero) & renderBox.size;
    final String title = property.name.trim().replaceAll(RegExp(r'\s+'), ' ');
    final String text =
        '$title\n${priceLabel(property)}\nhttps://terava.vercel.app/properties/${property.id}';
    try {
      await (widget.shareProperty ?? _defaultShare)(text, origin);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể chia sẻ lúc này.')),
        );
      }
    }
  }

  Future<void> _report(BuildContext context, String id) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool sent = await showReportSheet(
      context,
      id,
      context.read<PropertyService>(),
    );
    if (sent && mounted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Cảm ơn bạn. TERAVA sẽ kiểm tra lại tin này.'),
        ),
      );
    }
  }

  Future<void> _openMap(BuildContext context, String location) async {
    final Uri uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      <String, String>{'api': '1', 'query': location},
    );
    await _launch(context, uri, 'Không thể mở bản đồ.');
  }

  Future<void> _openDocument(
    BuildContext context,
    PropertyMedia document,
  ) async {
    final Uri uri = Uri.parse(
      context.read<PropertyService>().imageUrl(document.id),
    );
    await _launch(context, uri, 'Không thể mở tài liệu.');
  }

  Future<void> _launch(BuildContext context, Uri uri, String error) async {
    try {
      final bool opened = await (widget.launchExternal ?? _defaultLaunch)(uri);
      if (!opened && context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error)));
      }
    }
  }
}

Future<void> _defaultShare(String text, Rect origin) async {
  await SharePlus.instance.share(
    ShareParams(text: text, sharePositionOrigin: origin),
  );
}

Future<bool> _defaultLaunch(Uri uri) {
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}
