import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide SearchController;
import 'package:provider/provider.dart';

import '../../../core/router/property_navigation.dart';
import '../../../core/storage/secure_store.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../auth/controllers/session_controller.dart';
import '../../property/models/project_summary.dart';
import '../../property/models/property.dart';
import '../../property/models/property_filters.dart';
import '../../property/models/search_suggestions.dart';
import '../../property/services/property_service.dart';
import '../../property/views/widgets/property_image.dart';
import '../controllers/search_controller.dart';
import 'filter_sheet.dart';
import 'widgets/search_widgets.dart';

class SearchView extends StatefulWidget {
  const SearchView({
    super.key,
    this.controller,
    this.userId,
    this.initialQuery,
  });

  final SearchController? controller;
  final String? userId;
  final String? initialQuery;

  @override
  State<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<SearchView> {
  late final TextEditingController _text;
  late final SearchController _controller;
  late final bool _ownsController;

  SearchController _createController() {
    final SessionController? session = Provider.of<SessionController?>(
      context,
      listen: false,
    );
    return SearchController(
      context.read<PropertyService>(),
      store: context.read<SecureStore>(),
      userId: widget.userId ?? session?.session?.user.id ?? 'anonymous',
    );
  }

  @override
  void initState() {
    super.initState();
    final String initial = widget.initialQuery?.trim() ?? '';
    _text = TextEditingController(text: initial);
    _text.selection = TextSelection.collapsed(offset: initial.length);
    _lastText = _text.text;
    _text.addListener(_textChanged);
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? _createController();
    _controller.addListener(_changed);
    _controller.initialize();
    if (initial.isNotEmpty) _controller.queryChanged(initial);
  }

  String _lastText = '';

  void _textChanged() {
    if (_text.text == _lastText) return;
    _lastText = _text.text;
    _controller.queryChanged(_text.text);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _text
      ..removeListener(_textChanged)
      ..dispose();
    _controller.removeListener(_changed);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  Future<void> _submit([String? value]) async {
    final String query = (value ?? _text.text).trim();
    if (query.isEmpty) return;
    await _controller.submit(query);
    if (!mounted) return;
    openResults(
      context,
      PropertyFilters(
        q: query.isEmpty ? null : query,
        transaction: _controller.transaction,
      ),
    );
  }

  Future<void> _openFilters() async {
    final PropertyFilters? result = await showPropertyFilters(
      context,
      PropertyFilters(
        q: _nullableQuery(_text.text),
        transaction: _controller.transaction,
      ),
    );
    if (result == null || !mounted) return;
    openResults(context, result);
  }

  void _useTerm(String value) {
    _text
      ..text = value
      ..selection = TextSelection.collapsed(offset: value.length);
    _submit(value);
  }

  String? _nullableQuery(String value) {
    final String query = value.trim();
    return query.isEmpty ? null : query;
  }

  void _useProject(ProjectSummary project) {
    openResults(
      context,
      PropertyFilters(project: project, transaction: _controller.transaction),
    );
  }

  void _useSuggestion(String? project, String? area, String? type) {
    final PropertyFilters filters = PropertyFilters(
      q: project == null && area == null && type == null
          ? _nullableQuery(_text.text)
          : null,
      location: area,
      project: project == null
          ? null
          : ProjectSummary(id: project, name: project),
      types: type == null
          ? const <PropertyType>{}
          : <PropertyType>{propertyTypeFromJson(type)},
      transaction: _controller.transaction,
    );
    openResults(context, filters);
  }

  @override
  Widget build(BuildContext context) {
    final String query = _text.text.trim();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Column(
            children: <Widget>[
              SearchTopBar(
                controller: _text,
                onBack: () => context.pop(),
                onFilter: _openFilters,
                onSubmitted: _submit,
                onClear: () => _text.clear(),
              ),
              const SizedBox(height: 12),
              TransactionToggle(
                value: _controller.transaction,
                onChanged: _controller.setTransaction,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: query.isEmpty
                    ? _emptyContent()
                    : _suggestionContent(query),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyContent() {
    return ListView(
      padding: const EdgeInsets.only(top: 20, bottom: 40),
      children: <Widget>[
        if (_controller.history.isNotEmpty) ...<Widget>[
          _sectionHeader(
            'TÌM KIẾM GẦN ĐÂY',
            action: 'Xóa tất cả',
            onAction: _controller.clearHistory,
          ),
          ..._controller.history.map(
            (String item) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              leading: const Icon(
                LucideIcons.history,
                size: 18,
                color: AppColors.muted,
              ),
              title: Text(item, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(
                tooltip: 'Xóa lịch sử tìm kiếm',
                onPressed: () => _controller.removeHistory(item),
                icon: const Icon(LucideIcons.x, size: 18),
              ),
              onTap: () => _useTerm(item),
            ),
          ),
          const SizedBox(height: 12),
        ],
        _sectionHeader('GỢI Ý'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _suggestionChip(
              'Căn hộ',
              () => _useSuggestion(null, null, 'Apartment'),
            ),
            _suggestionChip(
              'Nhà phố',
              () => _useSuggestion(null, null, 'House'),
            ),
            _suggestionChip(
              'Quận 7',
              () => _useSuggestion(null, 'Quận 7', null),
            ),
            _suggestionChip(
              'Thủ Đức',
              () => _useSuggestion(null, 'Thủ Đức', null),
            ),
            _suggestionChip(
              'Vũng Tàu',
              () => _useSuggestion(null, 'Vũng Tàu', null),
            ),
            _suggestionChip(
              'Bán dưới 3 tỷ',
              () => openResults(
                context,
                PropertyFilters(
                  transaction: TransactionType.sale,
                  maxPrice: 3000000000,
                ),
              ),
            ),
          ],
        ),
        if (_controller.homeProjects.isNotEmpty) ...<Widget>[
          _sectionHeader('DỰ ÁN NỔI BẬT'),
          ..._controller.homeProjects.map(_projectRow),
        ],
      ],
    );
  }

  Widget _projectRow(ProjectSummary project) {
    final PropertyService service = context.read<PropertyService>();
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      leading: SizedBox(
        width: 52,
        height: 52,
        child: PropertyImage(
          project.coverId == null ? null : service.imageUrl(project.coverId!),
        ),
      ),
      title: Text(project.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: project.area == null ? null : Text(project.area!),
      trailing: const Icon(LucideIcons.arrowUpRight, size: 18),
      onTap: () => _useProject(project),
    );
  }

  Widget _suggestionContent(String query) {
    if (query.length < 2) {
      return const Center(
        child: Text(
          'Nhập ít nhất 2 ký tự để tìm kiếm.',
          style: AppTextStyles.body,
        ),
      );
    }
    if (_controller.suggestionState == SearchRequestState.loading &&
        _controller.suggestions == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_controller.suggestionState == SearchRequestState.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _controller.errorMessage ?? 'Không thể tải gợi ý.',
                textAlign: TextAlign.center,
                style: AppTextStyles.body,
              ),
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _controller.retrySuggestions,
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }
    final SearchSuggestions? suggestions = _controller.suggestions;
    if (suggestions == null) return const SizedBox.shrink();
    return SuggestionList(
      query: query,
      suggestions: suggestions,
      onSubmit: () => _submit(query),
      onProject: _useProject,
      onArea: (String value) => _useSuggestion(null, value, null),
      onProperty: (String id) => openProperty(context, id),
      imageUrl: context.read<PropertyService>().imageUrl,
    );
  }

  Widget _sectionHeader(String text, {String? action, VoidCallback? onAction}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(text, style: AppTextStyles.mono(fontSize: 10)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              action,
              style: AppTextStyles.link.copyWith(fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _suggestionChip(String label, VoidCallback onTap) {
    return ActionChip(
      label: Text(label),
      onPressed: onTap,
      avatar: const Icon(LucideIcons.search, size: 15),
      side: const BorderSide(color: AppColors.line),
      backgroundColor: AppColors.surface,
    );
  }
}
