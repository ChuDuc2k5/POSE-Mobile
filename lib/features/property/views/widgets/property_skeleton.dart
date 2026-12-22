import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';

enum PropertySkeletonVariant { list, grid, carousel }

class PropertySkeleton extends StatefulWidget {
  const PropertySkeleton({
    super.key,
    this.count = 1,
    this.variant = PropertySkeletonVariant.list,
    this.width,
  });

  const PropertySkeleton.list({super.key, this.count = 1})
    : variant = PropertySkeletonVariant.list,
      width = null;

  const PropertySkeleton.grid({super.key, this.count = 1})
    : variant = PropertySkeletonVariant.grid,
      width = null;

  const PropertySkeleton.carousel({super.key, this.count = 1, this.width})
    : variant = PropertySkeletonVariant.carousel;

  final int count;
  final PropertySkeletonVariant variant;
  final double? width;

  @override
  State<PropertySkeleton> createState() => _PropertySkeletonState();
}

class _PropertySkeletonState extends State<PropertySkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, _) {
        final double t = AppMotion.reduced(context)
            ? 0
            : Curves.easeInOut.transform(_controller.value);
        final Color color = Color.lerp(AppColors.stone, AppColors.surface, t)!;
        return Column(
          children: List<Widget>.generate(
            widget.count,
            (_) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SizedBox(
                width: widget.variant == PropertySkeletonVariant.carousel
                    ? widget.width
                    : double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: AspectRatio(
                    aspectRatio: widget.variant == PropertySkeletonVariant.list
                        ? .95
                        : .78,
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
