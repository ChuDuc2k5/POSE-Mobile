import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../property/controllers/favorites_controller.dart';
import '../../property/models/property.dart';
import '../../property/models/detail_choices.dart';
import '../../property/models/property_filters.dart';
import '../../property/services/property_service.dart';
import '../../property/views/widgets/property_card.dart';
import '../../property/views/widgets/property_skeleton.dart';
import '../../property/views/widgets/state_message.dart';
import '../../property/views/widgets/waking_notice.dart';
import '../controllers/results_controller.dart';
import 'filter_sheet.dart';
import 'widgets/results_widgets.dart';
import 'widgets/search_widgets.dart';

class ResultsView extends StatefulWidget {
  const ResultsView({super.key, required this.filters, this.controller});

  final PropertyFilters filters;
  final ResultsController? controller;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  late final ResultsController _controller;
  late final bool _ownsController;
  late final TextEditingController _query;
  late final ScrollController _scroll;
  bool _grid = false;
  int _loadedFavouriteCount = 0;
  String? _shownRefreshError;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller =
        widget.controller ??
        ResultsController(context.read<PropertyService>(), widget.filters);
    _query = TextEditingController(text: widget.filters.q ?? '');
    _scroll = ScrollController()..addListener(_scrollChanged);
    _controller.addListener(_changed);
    _controller.load();
  }

  void _changed() {
    if (!mounted) return;
    final String query = _controller.filters.q ?? '';
    if (_query.text != query) {
      _query.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    final String? refreshError = _controller.refreshErrorMessage;
    if (refreshError != null && refreshError != _shownRefreshError) {
      _shownRefreshError = refreshError;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(refreshError)));
      });
    } else if (refreshError == null) {
      _shownRefreshError = null;
    }
    if (_controller.state == ResultsState.loading &&
        _controller.items.isEmpty) {
      _loadedFavouriteCount = 0;
    }
    final FavoritesController? favorites = Provider.of<FavoritesController?>(
      context,
      listen: false,
    );
    if (favorites != null && _controller.items.length > _loadedFavouriteCount) {
      _loadedFavouriteCount = _controller.items.length;
      favorites.load(_controller.items.map((item) => item.id));
    }
    setState(() {});
  }

  void _scrollChanged() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.maxScrollExtent - _scroll.position.pixels <= 600) {
      _controller.loadNext();
    }
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_scrollChanged)
      ..dispose();
    _query.dispose();
    _controller.removeListener(_changed);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    final PropertyFilters? next = await showPropertyFilters(
      context,
      _controller.filters,
    );
    if (next != null && mounted) await _updateFiltersAndScroll(next);
  }

  Future<void> _openSort() async {
    final PropertySort? selected = await showModalBottomSheet<PropertySort>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surface,
      builder: (BuildContext sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: <Widget>[
            const ListTile(
              title: Text('Sắp xếp', style: AppTextStyles.heading),
            ),
            if (_hasQuery) _sortOption(sheet, PropertySort.relevance),
            _sortOption(sheet, PropertySort.newest),
            _sortOption(sheet, PropertySort.priceAsc),
            _sortOption(sheet, PropertySort.priceDesc),
            _sortOption(sheet, PropertySort.areaAsc),
            _sortOption(sheet, PropertySort.areaDesc),
          ],
        ),
      ),
    );
    if (selected == null || !mounted) return;
    await _controller.updateFilters(
      _controller.filters.copyWith(sort: selected),
    );
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _sortOption(BuildContext sheet, PropertySort sort) {
    return ListTile(
      title: Text(sort.label),
      trailing: _effectiveSort == sort
          ? const Icon(LucideIcons.check, color: AppColors.accent)
          : null,
      onTap: () => Navigator.pop(sheet, sort),
    );
  }

  void _removeChip(String key) {
    PropertyFilters next = _controller.filters;
    if (key == 'q') {
      next = next.copyWith(
        q: null,
        sort: next.sort == PropertySort.relevance ? null : next.sort,
      );
    }
    if (key == 'transaction') {
      next = next.copyWith(transaction: null, minPrice: null, maxPrice: null);
    }
    if (key == 'project') next = next.copyWith(project: null);
    if (key == 'location') next = next.copyWith(location: null);
    if (key.startsWith('type:')) {
      final PropertyType type = PropertyType.values.firstWhere(
        (PropertyType value) => value.name == key.substring(5),
      );
      next = next.copyWith(types: <PropertyType>{...next.types}..remove(type));
    }
    if (key == 'price') next = next.copyWith(minPrice: null, maxPrice: null);
    if (key == 'area') next = next.copyWith(minArea: null, maxArea: null);
    if (key == 'bedrooms') next = next.copyWith(bedrooms: null);
    if (key == 'bathrooms') next = next.copyWith(bathrooms: null);
    if (key == 'directions') {
      next = next.copyWith(directions: const <HomeDirection>{});
    }
    if (key == 'legal') next = next.copyWith(legal: const <LegalPaper>{});
    if (key == 'furniture') {
      next = next.copyWith(furniture: const <FurnitureLevel>{});
    }
    if (key == 'availability') next = next.copyWith(availability: null);
    _updateFiltersAndScroll(next);
  }

  Future<void> _updateFiltersAndScroll(PropertyFilters next) async {
    await _controller.updateFilters(next);
    if (!mounted || !_scroll.hasClients) return;
    _scroll.jumpTo(0);
  }

  void _clearFilters() => _updateFiltersAndScroll(const PropertyFilters());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            children: <Widget>[
              SearchTopBar(
                controller: _query,
                readOnly: true,
                hint: 'Từ khoá / khu vực',
                filterCount: _activeFilterCount,
                onBack: () => context.pop(),
                onFieldTap: () =>
                    openSearch(context, query: _controller.filters.q),
                onFilter: _openFilters,
              ),
              const SizedBox(height: 8),
              ResultsChips(
                filters: _controller.filters,
                onRemove: _removeChip,
                onClear: _clearFilters,
              ),
              const SizedBox(height: 2),
              if (_controller.waking) const WakingNotice(),
              if (_controller.state == ResultsState.data ||
                  _controller.state == ResultsState.idle ||
                  (_controller.state == ResultsState.loading &&
                      _controller.items.isNotEmpty))
                _content()
              else if (_controller.state == ResultsState.loading)
                const Expanded(
                  child: SingleChildScrollView(
                    child: PropertySkeleton.list(count: 3),
                  ),
                )
              else
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: _shellBottomPadding),
                    child: StateMessage(
                      icon: LucideIcons.cloudOff,
                      title: 'Không thể tải kết quả',
                      message:
                          _controller.errorMessage ??
                          'Đã xảy ra lỗi. Vui lòng thử lại.',
                      primaryLabel: 'Thử lại',
                      onPrimary: _controller.refresh,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  int get _activeFilterCount =>
      _controller.filters.activeCount +
      (_controller.filters.transaction == null ? 0 : 1);

  bool get _hasQuery => _controller.filters.q?.trim().isNotEmpty ?? false;

  PropertySort get _effectiveSort =>
      _controller.filters.sort ??
      (_hasQuery ? PropertySort.relevance : PropertySort.newest);

  double get _shellBottomPadding => MediaQuery.paddingOf(context).bottom;

  Widget _content() {
    if (_controller.items.isEmpty && _controller.state == ResultsState.data) {
      return Expanded(
        child: Padding(
          padding: EdgeInsets.only(bottom: _shellBottomPadding),
          child: ResultsEmptyState(
            onReset: _clearFilters,
            onAssistant: () => goToAssistant(context),
          ),
        ),
      );
    }
    return Expanded(
      child: RefreshIndicator(
        onRefresh: _controller.refresh,
        color: AppColors.accent,
        child: CustomScrollView(
          controller: _scroll,
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ResultsToolbar(
                  total: _controller.total,
                  sort: _controller.filters.sort,
                  hasQuery: _hasQuery,
                  grid: _grid,
                  onSort: _openSort,
                  onGridChanged: (bool value) => setState(() => _grid = value),
                ),
              ),
            ),
            if (_grid) _gridSliver() else _listSliver(),
            if (_controller.pageErrorMessage != null)
              SliverToBoxAdapter(
                child: Center(
                  child: TextButton(
                    onPressed: _controller.retryNext,
                    child: const Text('Thử lại'),
                  ),
                ),
              )
            else if (_controller.loadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: CircularProgressIndicator()),
                ),
              )
            else if (!_controller.hasMore && _controller.items.isNotEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'Đã hiển thị tất cả',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption,
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: _shellBottomPadding + 20),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listSliver() {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PropertyCard.list(
            property: _controller.items[index],
            onTap: () => openProperty(context, _controller.items[index].id),
          ),
        ),
        childCount: _controller.items.length,
      ),
    );
  }

  Widget _gridSliver() {
    final double cardWidth = (MediaQuery.sizeOf(context).width - 52) / 2;
    final double textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return SliverGrid(
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int index) => PropertyCard.grid(
          property: _controller.items[index],
          onTap: () => openProperty(context, _controller.items[index].id),
        ),
        childCount: _controller.items.length,
      ),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        // Photo (1.6 : 1), fixed gaps, then six lines of text.
        mainAxisExtent: cardWidth / 1.6 + 48 + 124 * textScale,
      ),
    );
  }
}
