import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../models/property_detail.dart';
import '../services/property_service.dart';
import 'widgets/property_image.dart';

class GalleryView extends StatefulWidget {
  const GalleryView({
    super.key,
    required this.images,
    this.initialIndex = 0,
    this.imageUrlBuilder,
    this.onPageChanged,
    this.onShare,
  });

  final List<PropertyMedia> images;
  final int initialIndex;
  final String Function(String id)? imageUrlBuilder;
  final ValueChanged<int>? onPageChanged;
  final ValueChanged<BuildContext>? onShare;

  @override
  State<GalleryView> createState() => _GalleryViewState();
}

class _GalleryViewState extends State<GalleryView> {
  late final PageController _pageController;
  late final ScrollController _thumbnailController;
  late final List<TransformationController> _transformations;
  late int _index;
  bool _zoomed = false;
  Offset? _doubleTapPosition;

  @override
  void initState() {
    super.initState();
    _index = widget.images.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.images.length - 1);
    _pageController = PageController(initialPage: _index);
    _thumbnailController = ScrollController();
    _transformations = List<TransformationController>.generate(
      widget.images.length,
      (_) => TransformationController(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _revealThumbnail(_index, animate: false);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    _thumbnailController.dispose();
    for (final TransformationController controller in _transformations) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.deep,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              _topBar(context),
              Expanded(child: _gallery()),
              _thumbnails(),
              SizedBox(height: MediaQuery.paddingOf(context).bottom + 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(BuildContext context) {
    return SizedBox(
      height: 58,
      child: Row(
        children: <Widget>[
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: 'Đóng thư viện ảnh',
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(_index),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.ink.withValues(alpha: .72),
                foregroundColor: AppColors.onDark,
              ),
              icon: const Icon(LucideIcons.x, size: 20),
            ),
          ),
          const Spacer(),
          if (widget.images.isNotEmpty)
            Text(
              '${_index + 1}/${widget.images.length}',
              style: AppTextStyles.mono(color: AppColors.onDark, fontSize: 11),
            ),
          const Spacer(),
          if (widget.onShare == null)
            const SizedBox(width: 48)
          else
            Builder(
              builder: (BuildContext button) => IconButton(
                tooltip: 'Chia sẻ',
                onPressed: () => widget.onShare!(button),
                style: IconButton.styleFrom(foregroundColor: AppColors.onDark),
                icon: const Icon(LucideIcons.share2, size: 19),
              ),
            ),
          const SizedBox(width: 10),
        ],
      ),
    );
  }

  Widget _gallery() {
    if (widget.images.isEmpty) {
      return const Center(
        child: Icon(
          LucideIcons.imageOff,
          color: AppColors.onDarkMuted,
          size: 40,
        ),
      );
    }
    return PageView.builder(
      controller: _pageController,
      itemCount: widget.images.length,
      physics: _zoomed
          ? const NeverScrollableScrollPhysics()
          : const PageScrollPhysics(),
      onPageChanged: _changePage,
      itemBuilder: (BuildContext context, int index) {
        final PropertyMedia media = widget.images[index];
        final TransformationController transformation = _transformations[index];
        return GestureDetector(
          onDoubleTapDown: (TapDownDetails details) {
            _doubleTapPosition = details.localPosition;
          },
          onDoubleTap: () =>
              _toggleZoom(index, _doubleTapPosition ?? Offset.zero),
          child: InteractiveViewer(
            transformationController: transformation,
            minScale: 1,
            maxScale: 4,
            panEnabled: true,
            scaleEnabled: true,
            onInteractionUpdate: (_) => _updateZoomState(transformation),
            onInteractionEnd: (_) => _updateZoomState(transformation),
            child: PropertyImage(
              _imageUrl(context, media.id),
              fit: BoxFit.contain,
              backgroundColor: AppColors.deep,
              cacheWidthMultiplier: 2,
            ),
          ),
        );
      },
    );
  }

  Widget _thumbnails() {
    if (widget.images.isEmpty) {
      return const SizedBox(height: 76);
    }
    return SizedBox(
      height: 76,
      child: ListView.separated(
        controller: _thumbnailController,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: widget.images.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (BuildContext context, int index) {
          final bool active = index == _index;
          return GestureDetector(
            onTap: () => _goTo(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 60,
              foregroundDecoration: BoxDecoration(
                color: active
                    ? Colors.transparent
                    : AppColors.deep.withValues(alpha: .5),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: active ? AppColors.onDark : Colors.transparent,
                  width: 2,
                ),
              ),
              child: PropertyImage(
                _imageUrl(context, widget.images[index].id),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          );
        },
      ),
    );
  }

  String? _imageUrl(BuildContext context, String id) {
    final String Function(String id)? builder = widget.imageUrlBuilder;
    if (builder != null) {
      return builder(id);
    }
    try {
      return context.read<PropertyService>().imageUrl(id);
    } on ProviderNotFoundException {
      return null;
    }
  }

  void _changePage(int index) {
    _resetZoom(_index);
    setState(() {
      _index = index;
      _zoomed = false;
    });
    _revealThumbnail(index);
    widget.onPageChanged?.call(index);
  }

  void _goTo(int index) {
    if (index == _index) {
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _toggleZoom(int index, Offset position) {
    final TransformationController transformation = _transformations[index];
    if (_zoomed) {
      _resetZoom(index);
    } else {
      transformation.value = Matrix4.identity()
        ..translateByDouble(position.dx, position.dy, 0, 1)
        ..scaleByDouble(2.2, 2.2, 2.2, 1)
        ..translateByDouble(-position.dx, -position.dy, 0, 1);
    }
    _updateZoomState(transformation);
  }

  void _updateZoomState(TransformationController transformation) {
    final bool zoomed = transformation.value.getMaxScaleOnAxis() > 1.01;
    if (mounted && zoomed != _zoomed) {
      setState(() => _zoomed = zoomed);
    }
  }

  void _resetZoom(int index) {
    if (index < 0 || index >= _transformations.length) {
      return;
    }
    _transformations[index].value = Matrix4.identity();
  }

  void _revealThumbnail(int index, {bool animate = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_thumbnailController.hasClients) {
        return;
      }
      const double itemExtent = 68;
      const double itemWidth = 60;
      const double horizontalPadding = 14;
      final double viewport = _thumbnailController.position.viewportDimension;
      final double desired =
          horizontalPadding + index * itemExtent - (viewport - itemWidth) / 2;
      final double offset = desired.clamp(
        0,
        _thumbnailController.position.maxScrollExtent,
      );
      if (animate) {
        _thumbnailController.animateTo(
          offset,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      } else {
        _thumbnailController.jumpTo(offset);
      }
    });
  }
}
