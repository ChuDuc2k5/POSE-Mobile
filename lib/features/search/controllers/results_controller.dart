import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/models/property.dart';
import '../../property/models/property_filters.dart';
import '../../property/models/property_page.dart';
import '../../property/services/property_service.dart';

enum ResultsState { idle, loading, data, error }

class ResultsController extends ChangeNotifier {
  ResultsController(this.service, this.filters);

  final PropertyService service;
  PropertyFilters filters;

  final List<Property> items = <Property>[];
  ResultsState state = ResultsState.idle;
  String? errorMessage;
  String? pageErrorMessage;
  String? refreshErrorMessage;
  bool loadingMore = false;
  bool waking = false;
  int total = 0;
  int page = 0;

  int _generation = 0;
  bool _disposed = false;
  bool _hasMore = true;
  int _refreshPreviousPage = 0;
  int _refreshPreviousTotal = 0;
  bool _refreshPreviousHasMore = true;

  bool get hasMore => _hasMore;

  Future<void> load() => refresh();

  Future<void> refresh({bool preserveItems = true}) async {
    final int generation = ++_generation;
    final bool hadItems = items.isNotEmpty;
    _refreshPreviousPage = page;
    _refreshPreviousTotal = total;
    _refreshPreviousHasMore = _hasMore;
    state = ResultsState.loading;
    errorMessage = null;
    pageErrorMessage = null;
    refreshErrorMessage = null;
    if (!preserveItems) items.clear();
    page = 0;
    if (!preserveItems) total = 0;
    _hasMore = true;
    _notify();
    await _fetchPage(
      1,
      generation: generation,
      replace: true,
      preserveOnFailure: preserveItems && hadItems,
    );
  }

  Future<void> loadNext() async {
    if (_disposed ||
        state == ResultsState.loading ||
        loadingMore ||
        !_hasMore ||
        pageErrorMessage != null) {
      return;
    }
    loadingMore = true;
    pageErrorMessage = null;
    _notify();
    await _fetchPage(page + 1, generation: _generation, replace: false);
  }

  Future<void> retryNext() async {
    if (pageErrorMessage == null) return;
    pageErrorMessage = null;
    _notify();
    await loadNext();
  }

  Future<void> updateFilters(PropertyFilters next) async {
    if (next.q?.trim().isEmpty ?? false) next = next.copyWith(q: null);
    if (next.q == null && next.sort == PropertySort.relevance) {
      next = next.copyWith(sort: null);
    }
    if (next == filters) return;
    filters = next;
    await refresh(preserveItems: false);
  }

  Future<void> _fetchPage(
    int requestedPage, {
    required int generation,
    required bool replace,
    bool preserveOnFailure = false,
  }) async {
    try {
      final PropertyPage result = await service.search(
        filters,
        page: requestedPage,
        pageSize: 12,
        onWaking: () => _setWaking(generation),
      );
      if (_disposed || generation != _generation) return;
      final Set<String> known = replace
          ? <String>{}
          : items.map((Property item) => item.id).toSet();
      final List<Property> fresh = result.items
          .where(
            (Property item) => item.id.isNotEmpty && !known.contains(item.id),
          )
          .toList(growable: false);
      if (replace) items.clear();
      items.addAll(fresh);
      total = result.total;
      page = result.page > 0 ? result.page : requestedPage;
      _hasMore = items.length < total && result.items.isNotEmpty;
      state = ResultsState.data;
      loadingMore = false;
      pageErrorMessage = null;
      errorMessage = null;
      waking = false;
      _notify();
    } on ApiException catch (exception) {
      _handleFailure(
        exception.message,
        generation: generation,
        replace: replace,
        preserveOnFailure: preserveOnFailure,
      );
    } catch (_) {
      _handleFailure(
        'Không thể tải bất động sản. Vui lòng thử lại.',
        generation: generation,
        replace: replace,
        preserveOnFailure: preserveOnFailure,
      );
    }
  }

  void _handleFailure(
    String message, {
    required int generation,
    required bool replace,
    required bool preserveOnFailure,
  }) {
    if (_disposed || generation != _generation) return;
    waking = false;
    if (replace) {
      if (preserveOnFailure && items.isNotEmpty) {
        state = ResultsState.data;
        refreshErrorMessage = message;
        page = _refreshPreviousPage;
        total = _refreshPreviousTotal;
        _hasMore = _refreshPreviousHasMore;
      } else {
        state = ResultsState.error;
        errorMessage = message;
      }
    } else {
      pageErrorMessage = message;
    }
    loadingMore = false;
    _notify();
  }

  void _setWaking(int generation) {
    if (!_disposed && generation == _generation) {
      waking = true;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
