import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../property/models/home_feed.dart';
import '../../../property/models/project_summary.dart';
import '../../../property/models/property.dart';
import '../../../property/services/property_service.dart';
import '../../../property/views/widgets/property_card.dart';
import '../../../property/views/widgets/property_image.dart';
import '../../../property/views/widgets/property_skeleton.dart';

class HomeTypeCard extends StatelessWidget {
  const HomeTypeCard({super.key, required this.summary, required this.onTap});

  final TypeSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PropertyService service = context.read<PropertyService>();
    return Pressable(
      child: Semantics(
        button: true,
        label: '${summary.type.label}, ${summary.total} tin',
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 132,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(
                      aspectRatio: 1.1,
                      child: PropertyImage(
                        summary.coverId == null
                            ? null
                            : service.imageUrl(summary.coverId!),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 9, 2, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          summary.type.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${summary.total} tin',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeProjectCard extends StatelessWidget {
  const HomeProjectCard({
    super.key,
    required this.project,
    required this.onTap,
  });

  final ProjectSummary project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final PropertyService service = context.read<PropertyService>();
    return Pressable(
      child: Semantics(
        button: true,
        label: project.name,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: AppColors.line.withValues(alpha: .6)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 252,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  AspectRatio(
                    aspectRatio: 1.55,
                    child: PropertyImage(
                      project.coverId == null
                          ? null
                          : service.imageUrl(project.coverId!),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          project.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(fontSize: 15),
                        ),
                        if (project.area case final String area) ...<Widget>[
                          const SizedBox(height: 5),
                          Row(
                            children: <Widget>[
                              const Icon(
                                LucideIcons.mapPin,
                                size: 14,
                                color: AppColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  area,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (project.total case final int total) ...<Widget>[
                          const SizedBox(height: 7),
                          Text('$total tin', style: AppTextStyles.caption),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomePropertyCarousel extends StatelessWidget {
  const HomePropertyCarousel({
    super.key,
    required this.properties,
    required this.onTap,
  });

  final List<Property> properties;
  final ValueChanged<Property> onTap;

  @override
  Widget build(BuildContext context) {
    return HomeHorizontalList(
      children: properties.take(8).map((Property property) {
        return PropertyCard.carousel(
          property: property,
          width: 280,
          onTap: () => onTap(property),
        );
      }).toList(),
    );
  }
}

class HomeHorizontalList extends StatelessWidget {
  const HomeHorizontalList({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final List<Widget> spacedChildren = <Widget>[];
    for (int index = 0; index < children.length; index++) {
      if (index > 0) {
        spacedChildren.add(const SizedBox(width: 12));
      }
      spacedChildren.add(children[index]);
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: spacedChildren,
      ),
    );
  }
}

class HomeFeedSkeleton extends StatelessWidget {
  const HomeFeedSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _SkeletonHeader(),
        SizedBox(height: 12),
        SizedBox(
          height: 184,
          child: Row(
            children: <Widget>[
              Expanded(child: _SkeletonTile()),
              SizedBox(width: 12),
              Expanded(child: _SkeletonTile()),
            ],
          ),
        ),
        SizedBox(height: 30),
        _SkeletonHeader(),
        SizedBox(height: 12),
        PropertySkeleton.carousel(count: 1, width: 280),
      ],
    );
  }
}

class HomeInlineError extends StatelessWidget {
  const HomeInlineError({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.accentSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.accent.withValues(alpha: .25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(
            LucideIcons.circleAlert,
            color: AppColors.accent,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Không thể tải trang chủ', style: AppTextStyles.label),
                const SizedBox(height: 4),
                Text(message, style: AppTextStyles.caption),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onRetry,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonHeader extends StatelessWidget {
  const _SkeletonHeader();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 190,
      height: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.stone,
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.stone,
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    );
  }
}
