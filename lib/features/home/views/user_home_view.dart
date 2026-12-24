import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/controllers/session_controller.dart';
import '../../property/controllers/favorites_controller.dart';
import '../../property/models/home_feed.dart';
import '../../property/models/project_summary.dart';
import '../../property/models/property.dart';
import '../../property/models/property_filters.dart';
import '../../property/services/property_service.dart';
import '../../property/views/widgets/waking_notice.dart';
import '../../recent/controllers/recently_viewed_controller.dart';
import '../controllers/user_home_controller.dart';
import 'widgets/home_chrome_widgets.dart';
import 'widgets/home_feed_widgets.dart';
import 'widgets/home_recent_section.dart';

class UserHomeView extends StatefulWidget {
  const UserHomeView({super.key});

  @override
  State<UserHomeView> createState() => _UserHomeViewState();
}

class _UserHomeViewState extends State<UserHomeView> {
  late final UserHomeController _controller;
  String? _shownRefreshError;

  @override
  void initState() {
    super.initState();
    _controller = UserHomeController(
      context.read<PropertyService>(),
      favorites: context.read<FavoritesController?>(),
    )..addListener(_controllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.load();
        _loadRecent();
      }
    });
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_controllerChanged)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final RecentlyViewedController? recent = context
        .read<RecentlyViewedController?>();
    final FavoritesController? favorites = context.read<FavoritesController?>();
    await recent?.load();
    final List<Property> homes = recent?.items ?? const <Property>[];
    if (homes.isNotEmpty) {
      await favorites?.load(homes.map((Property home) => home.id));
    }
  }

  void _controllerChanged() {
    if (!mounted) {
      return;
    }
    final String? error = _controller.refreshError;
    if (error == null) {
      _shownRefreshError = null;
      return;
    }
    if (_shownRefreshError == error) {
      return;
    }
    _shownRefreshError = error;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final SessionController session = context.watch<SessionController>();
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: HomeAppBar(
        initials: _initials(session.name),
        onAccount: () => goToAccount(context),
      ),
      body: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, Widget? child) {
          return RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surface,
            onRefresh: _controller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: <Widget>[
                HomeHero(
                  onSearch: () => openSearch(context),
                  onAssistant: () => goToAssistant(context),
                ),
                const SizedBox(height: 44),
                HomeFacts(
                  typeCount: _controller.feed?.types.length,
                  total: _controller.feed?.total,
                ),
                const SizedBox(height: 30),
                const HomeRecentSection(),
                _FeedContent(controller: _controller),
                const SizedBox(height: 34),
                HomeAssistantCard(onTap: () => goToAssistant(context)),
                const SizedBox(height: 34),
                SectionHeader(
                  label: _sectionLabel(
                    'PHILOSOPHY',
                    _sectionNumbers(_controller.feed).philosophy,
                  ),
                  title: 'Tại sao chọn TERAVA',
                ),
                const SizedBox(height: 4),
                const HomeBenefits(),
                const SizedBox(height: 34),
                HomeConsultationCard(
                  sectionNumber: _sectionNumbers(_controller.feed).enquiry,
                  onTap: () => goToAssistant(context),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FeedContent extends StatelessWidget {
  const _FeedContent({required this.controller});

  final UserHomeController controller;

  @override
  Widget build(BuildContext context) {
    final HomeFeed? feed = controller.feed;
    if (feed == null) {
      if (controller.status == UserHomeStatus.error &&
          controller.error != null) {
        return HomeInlineError(
          message: controller.error!,
          onRetry: controller.retry,
        );
      }
      return Column(
        children: <Widget>[
          if (controller.isWaking) ...<Widget>[
            const WakingNotice(),
            const SizedBox(height: 20),
          ],
          const HomeFeedSkeleton(),
        ],
      );
    }

    int section = 1;
    final int portfolioSection = section;
    if (feed.types.isNotEmpty) {
      section++;
    }
    final int projectsSection = section;
    if (feed.projects.isNotEmpty) {
      section++;
    }
    final int latestSection = section;
    if (feed.latest.isNotEmpty) {
      section++;
    }
    final int rentSection = section;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (controller.isWaking) ...<Widget>[
          const WakingNotice(),
          const SizedBox(height: 20),
        ],
        if (feed.types.isNotEmpty) ...<Widget>[
          SectionHeader(
            label: _sectionLabel('PRIVATE PORTFOLIO', portfolioSection),
            title: 'Không gian được tuyển chọn',
          ),
          const SizedBox(height: 12),
          HomeHorizontalList(
            children: feed.types.take(8).map((TypeSummary type) {
              return HomeTypeCard(
                summary: type,
                onTap: () => openResults(
                  context,
                  PropertyFilters(types: <PropertyType>{type.type}),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 34),
        ],
        if (feed.projects.isNotEmpty) ...<Widget>[
          SectionHeader(
            label: _sectionLabel('DỰ ÁN NỔI BẬT', projectsSection),
            title: 'Dự án nổi bật',
            link: 'Xem tất cả',
            onLink: () => openResults(context, const PropertyFilters()),
          ),
          const SizedBox(height: 12),
          HomeHorizontalList(
            children: feed.projects.take(8).map((ProjectSummary project) {
              return HomeProjectCard(
                project: project,
                onTap: () =>
                    openResults(context, PropertyFilters(project: project)),
              );
            }).toList(),
          ),
          const SizedBox(height: 34),
        ],
        if (feed.latest.isNotEmpty) ...<Widget>[
          SectionHeader(
            label: _sectionLabel('LATEST', latestSection),
            title: 'Bất động sản mới cập nhật',
            link: 'Xem tất cả',
            onLink: () => openResults(context, const PropertyFilters()),
          ),
          const SizedBox(height: 12),
          HomePropertyCarousel(
            properties: feed.latest.take(8).toList(),
            onTap: (Property property) => openProperty(context, property.id),
          ),
          const SizedBox(height: 34),
        ],
        if (feed.rent.isNotEmpty) ...<Widget>[
          SectionHeader(
            label: _sectionLabel('RENT', rentSection),
            title: 'Đang cho thuê',
            link: 'Xem tất cả',
            onLink: () => openResults(
              context,
              const PropertyFilters(transaction: TransactionType.rent),
            ),
          ),
          const SizedBox(height: 12),
          HomePropertyCarousel(
            properties: feed.rent.take(8).toList(),
            onTap: (Property property) => openProperty(context, property.id),
          ),
        ],
      ],
    );
  }
}

String _sectionLabel(String name, int number) {
  return '$name / ${number.toString().padLeft(2, '0')}';
}

_HomeSectionNumbers _sectionNumbers(HomeFeed? feed) {
  int next = 1;
  if (feed?.types.isNotEmpty ?? false) {
    next++;
  }
  if (feed?.projects.isNotEmpty ?? false) {
    next++;
  }
  if (feed?.latest.isNotEmpty ?? false) {
    next++;
  }
  if (feed?.rent.isNotEmpty ?? false) {
    next++;
  }
  return _HomeSectionNumbers(philosophy: next, enquiry: next + 1);
}

class _HomeSectionNumbers {
  const _HomeSectionNumbers({required this.philosophy, required this.enquiry});

  final int philosophy;
  final int enquiry;
}

String _initials(String? name) {
  final List<String> words = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((String word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) {
    return 'U';
  }
  if (words.length == 1) {
    return words.single.characters.first.toUpperCase();
  }
  return '${words.first.characters.first}${words.last.characters.first}'
      .toUpperCase();
}
