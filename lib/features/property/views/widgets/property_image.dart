import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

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
  const PropertyImage(this.url, {super.key, this.borderRadius});

  final String? url;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : 320;
        final int cacheWidth = (width * MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(1, 4096);
        final Widget image = PropertyImageScope.of(context)(
          context,
          url,
          cacheWidth,
        );
        return ClipRRect(
          borderRadius: borderRadius ?? BorderRadius.zero,
          child: ColoredBox(color: AppColors.stone, child: image),
        );
      },
    );
  }
}

Widget _networkImage(BuildContext context, String? url, int cacheWidth) {
  if (url == null || url.isEmpty) {
    return const _Placeholder();
  }
  return Image(
    image: ResizeImage.resizeIfNeeded(cacheWidth, null, NetworkImage(url)),
    fit: BoxFit.cover,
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
