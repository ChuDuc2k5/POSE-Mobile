import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/models/home_feed.dart';
import '../../property/models/project_summary.dart';
import '../../property/models/property.dart';
import '../../property/models/property_filters.dart';
import '../../property/services/property_service.dart';

enum FilterCountState { idle, loading, data, error }

class FilterController extends ChangeNotifier {
  FilterController(this.service, PropertyFilters initial)
    : draft = initial,
      _original = initial;

  final PropertyService service;
  final PropertyFilters _original;
  PropertyFilters draft;
  List<ProjectSummary> projects = <ProjectSummary>[];
  FilterCountState countState = FilterCountState.idle;
  int? count;
  String? errorMessage;
  bool projectsLoading = false;
  Timer? _timer;
  int _generation = 0;
  bool _disposed = false;

  void change(PropertyFilters next) {
    if (next == draft) return;
    draft = next;
    _generation++;
    countState = FilterCountState.loading;
    errorMessage = null;
    _scheduleCount();
    _notify();
  }

  void scheduleInitialCount() {
    countState = FilterCountState.loading;
    _scheduleCount();
    _notify();
  }

  void reset() {
    draft = PropertyFilters(q: _original.q, sort: _original.sort);
    _generation++;
    countState = FilterCountState.loading;
    errorMessage = null;
    _scheduleCount();
    _notify();
  }

  void setTransaction(TransactionType? value) {
    change(draft.copyWith(transaction: value, minPrice: null, maxPrice: null));
  }

  Future<void> loadProjects() async {
    if (projects.isNotEmpty || projectsLoading || _disposed) return;
    projectsLoading = true;
    _notify();
    try {
      final HomeFeed feed = await service.home();
      if (!_disposed) projects = feed.projects;
    } catch (_) {
      // The selector can still show "Tất cả dự án" when the feed is unavailable.
    }
    if (!_disposed) {
      projectsLoading = false;
      _notify();
    }
  }

  Future<void> countNow() async {
    final int generation = ++_generation;
    countState = FilterCountState.loading;
    errorMessage = null;
    _notify();
    try {
      final result = await service.search(draft, pageSize: 1);
      if (_disposed || generation != _generation) return;
      count = result.total;
      countState = FilterCountState.data;
      _notify();
    } on ApiException catch (exception) {
      if (_disposed || generation != _generation) return;
      countState = FilterCountState.error;
      errorMessage = exception.message;
      _notify();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      countState = FilterCountState.error;
      errorMessage = 'Không thể đếm kết quả. Vui lòng thử lại.';
      _notify();
    }
  }

  void _scheduleCount() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 400), countNow);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
