import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/router/property_navigation.dart';
import '../../../../core/widgets/section_header.dart';
import '../../../property/models/property.dart';
import '../../../recent/controllers/recently_viewed_controller.dart';
import 'home_feed_widgets.dart';

/// Homes opened before; takes no space until there is one.
class HomeRecentSection extends StatelessWidget {
  const HomeRecentSection({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Property> homes =
        context.watch<RecentlyViewedController?>()?.items ?? const <Property>[];
    if (homes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            label: 'Tiếp tục tìm nhà',
            title: 'Đã xem gần đây',
            link: 'Xem tất cả',
            onLink: () => context.push(AppRoutePaths.recent),
          ),
          const SizedBox(height: 12),
          HomePropertyCarousel(
            properties: homes,
            onTap: (Property home) => openProperty(context, home.id),
          ),
        ],
      ),
    );
  }
}
