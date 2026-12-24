import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/models/property_detail.dart';
import '../../property/services/property_service.dart';

/// Loads the homes the customer put side by side.
class CompareController extends ChangeNotifier {
  CompareController(this.service, Iterable<String> ids)
    : ids = ids.toSet().take(limit).toList();

  static const int limit = 3;

  final PropertyService service;
  final List<String> ids;
  List<PropertyDetail> homes = <PropertyDetail>[];

  /// How many of the chosen homes are no longer public.
  int missing = 0;
  bool loading = false;
  String? error;
  bool _disposed = false;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    error = null;
    _notify();
    try {
      final List<PropertyDetail?> found = await Future.wait(ids.map(_read));
      if (_disposed) return;
      homes = found.nonNulls.toList();
      missing = found.length - homes.length;
    } catch (failure) {
      error = failure is ApiException
          ? failure.message
          : 'Không thể tải thông tin để so sánh. Vui lòng thử lại.';
    }
    loading = false;
    _notify();
  }

  void remove(String id) {
    ids.remove(id);
    homes = homes.where((home) => home.item.id != id).toList();
    _notify();
  }

  Future<PropertyDetail?> _read(String id) async {
    try {
      return await service.detail(id);
    } on ApiException catch (failure) {
      if (failure.status == 404) return null;
      rethrow;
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
