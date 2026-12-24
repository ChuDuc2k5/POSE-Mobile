import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/images/disk_cached_image.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

typedef PropertyImageBuilder = Widget Function(
  BuildContext context,
  String? url,
  int cacheWidth,
);

class PropertyImageScope extends InheritedWidget {
  const PropertyImageScope({
    super.key,
    required this.builder,
    required super.child,
  });

  final PropertyImageBuilder builder;

  static PropertyImageBuilder of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<PropertyImageScope>()
            ?.builder ??
        _networkImage;
  }

  @override
  bool updateShouldNotify(PropertyImageScope oldWidget) {
    return builder != oldWidget.builder;
  }
}

class PropertyImage extends StatelessWidget {
  const PropertyImage(
    this.url, {
    super.key,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.backgroundColor = AppColors.stone,
    this.cacheWidthMultiplier = 1,
  });

  final String? url;
  final BorderRadius? borderRadius;
  final BoxFit fit;
  final Color backgroundColor;
  final double cacheWidthMultiplier;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320;
        final int cacheWidth =
            (width *
                    MediaQuery.devicePixelRatioOf(context) *
                    cacheWidthMultiplier)
                .round()
                .clamp(1, 4096);
        final Widget image = _PropertyImageOptions(
          fit: fit,
          child: Builder(
            builder: (BuildContext imageContext) => PropertyImageScope.of(
              imageContext,
            )(imageContext, url, cacheWidth),
          ),
        );
        return ClipRRect(
          borderRadius: borderRadius ?? BorderRadius.zero,
          child: ColoredBox(color: backgroundColor, child: image),
        );
      },
    );
  }
}

class _PropertyImageOptions extends InheritedWidget {
  const _PropertyImageOptions({required this.fit, required super.child});

  final BoxFit fit;

  static BoxFit of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<_PropertyImageOptions>()
            ?.fit ??
        BoxFit.cover;
  }

  @override
  bool updateShouldNotify(_PropertyImageOptions oldWidget) {
    return fit != oldWidget.fit;
  }
}

Widget _networkImage(BuildContext context, String? url, int cacheWidth) {
  if (url == null || url.isEmpty) {
    return const _Placeholder();
  }
  return Image(
    image: ResizeImage.resizeIfNeeded(cacheWidth, null, DiskCachedImage(url)),
    fit: _PropertyImageOptions.of(context),
    frameBuilder:
        (
          BuildContext context,
          Widget child,
          int? frame,
          bool wasSynchronouslyLoaded,
        ) {
          return AnimatedOpacity(
            opacity: frame == null ? 0 : 1,
            duration: AppMotion.duration(context, AppMotion.medium),
            child: child,
          );
        },
    errorBuilder: (_, _, _) => const _Placeholder(),
  );
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.stone,
      child: Center(
        child: Icon(LucideIcons.building2, color: AppColors.muted, size: 32),
      ),
    );
  }
}
