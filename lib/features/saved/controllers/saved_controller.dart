import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/controllers/favorites_controller.dart';
import '../../property/models/property.dart';
import '../../property/services/property_service.dart';
import '../models/saved_property.dart';
import 'compare_controller.dart';

/// Every bookmark is loaded, so the type filter and price order cover the whole
/// list: the server only returns bookmarks newest first.
class SavedController extends ChangeNotifier {
  SavedController(this.service, this.favorites) {
    favorites.addListener(_notify);
  }

  static const int pageSize = 50;

  final PropertyService service;
  final FavoritesController favorites;
  List<SavedProperty> _rows = <SavedProperty>[];
  PropertyType? type;
  SavedSort sort = SavedSort.newest;
  bool loading = false;
  bool loadingRest = false;

  /// Null unless the customer is choosing homes to compare.
  Set<String>? _chosen;
  String? error;
  int _run = 0;
  bool _disposed = false;

  /// Rows stay here after being unsaved, so a failed request or an undo puts
  /// them back in the same place.
  List<SavedProperty> get saved =>
      _rows.where((row) => favorites.isSaved(row.id)).toList();

  List<PropertyType> get types {
    final Set<PropertyType> present = <PropertyType>{
      ?type,
      for (final SavedProperty row in saved)
        if (row.property != null) row.property!.propertyType,
    };
    return PropertyType.values
        .where((value) => value != PropertyType.unknown)
        .where(present.contains)
        .toList();
  }

  List<SavedProperty> get visible {
    final List<SavedProperty> result = saved
        .where((row) => type == null || row.property?.propertyType == type)
        .toList();
    if (sort == SavedSort.newest) return result;
    final Map<String, int> order = <String, int>{
      for (int index = 0; index < result.length; index++)
        result[index].id: index,
    };
    result.sort((a, b) {
      final double? left = a.property?.price;
      final double? right = b.property?.price;
      final int prices = left == null || right == null
          ? (left == null ? 1 : 0) - (right == null ? 1 : 0)
          : sort == SavedSort.priceAscending
          ? left.compareTo(right)
          : right.compareTo(left);
      return prices != 0 ? prices : order[a.id]!.compareTo(order[b.id]!);
    });
    return result;
  }

  bool get choosing => _chosen != null;

  List<String> get chosen => <String>[
    for (final SavedProperty row in saved)
      if (row.property != null && _chosen?.contains(row.id) == true) row.id,
  ];

  bool get canCompare => saved.where((row) => row.property != null).length >= 2;

  void toggleChoosing() {
    _chosen = choosing ? null : <String>{};
    _notify();
  }

  /// False when the comparison is already full.
  bool toggleChosen(String id) {
    final Set<String>? values = _chosen;
    if (values == null) return true;
    if (!values.remove(id)) {
      if (chosen.length >= CompareController.limit) return false;
      values.add(id);
    }
    _notify();
    return true;
  }

  void selectType(PropertyType? value) {
    type = type == value ? null : value;
    _notify();
  }

  void selectSort(SavedSort value) {
    sort = value;
    _notify();
  }

  Future<void> load({bool silent = false}) async {
    final int run = ++_run;
    final bool firstLoad = _rows.isEmpty;
    loading = !silent && firstLoad;
    loadingRest = false;
    if (!silent) error = null;
    _notify();
    final Map<String, SavedProperty> merged = <String, SavedProperty>{};
    try {
      for (int page = 1; ; page++) {
        final Map<String, int> before = favorites.versions();
        final SavedPropertyPage result = await service.favourites(
          page: page,
          pageSize: pageSize,
        );
        if (!_valid(run)) return;
        for (final SavedProperty row in result.items) {
          merged[row.id] = row;
        }
        favorites.remember(result.items.map((row) => row.id), before);
        if (firstLoad || !result.hasMore) _rows = merged.values.toList();
        loading = false;
        loadingRest = result.hasMore;
        error = null;
        _notify();
        if (!result.hasMore) return;
      }
    } catch (failure) {
      if (!_valid(run)) return;
      loading = false;
      loadingRest = false;
      if (!silent) {
        error = failure is ApiException
            ? failure.message
            : 'Không thể tải bất động sản đã lưu. Vui lòng thử lại.';
      }
      _notify();
    }
  }

  bool _valid(int run) => !_disposed && run == _run;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    favorites.removeListener(_notify);
    super.dispose();
  }
}
