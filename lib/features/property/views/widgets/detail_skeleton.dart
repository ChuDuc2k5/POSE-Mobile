import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';

class DetailSkeleton extends StatelessWidget {
  const DetailSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: <Widget>[
        const _SkeletonBlock(height: 320, radius: 0),
        Transform.translate(
          offset: const Offset(0, -24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 40),
            decoration: const BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SkeletonBlock(width: 110, height: 18),
                SizedBox(height: 16),
                _SkeletonBlock(width: 260, height: 28),
                SizedBox(height: 8),
                _SkeletonBlock(width: 180, height: 14),
                SizedBox(height: 28),
                _SkeletonBlock(height: 72),
                SizedBox(height: 30),
                _SkeletonBlock(width: 160, height: 18),
                SizedBox(height: 14),
                _SkeletonBlock(height: 150),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({this.width, required this.height, this.radius = 8});

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
