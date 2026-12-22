import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/controllers/favorites_controller.dart';
import '../../property/models/home_feed.dart';
import '../../property/services/property_service.dart';

enum UserHomeStatus { idle, loading, loaded, error }

class UserHomeController extends ChangeNotifier {
  UserHomeController(this.service, {this.favorites});

  final PropertyService service;
  final FavoritesController? favorites;

  HomeFeed? _feed;
  UserHomeStatus _status = UserHomeStatus.idle;
  String? _error;
  String? _refreshError;
  bool _loading = false;
  bool _waking = false;
  bool _disposed = false;
  int _generation = 0;

  HomeFeed? get feed => _feed;
  UserHomeStatus get status => _status;
  String? get error => _error;
  String? get refreshError => _refreshError;
  bool get hasData => _feed != null;
  bool get isLoading => _loading && !hasData;
  bool get isRefreshing => _loading && hasData;
  bool get isWaking => _waking;

  Future<void> load({bool refresh = false}) async {
    if (_disposed || _loading || (!refresh && _feed != null)) {
      return;
    }

    final int request = ++_generation;
    final bool hadData = _feed != null;
    _loading = true;
    _waking = false;
    _error = null;
    _refreshError = null;
    _status = hadData ? UserHomeStatus.loaded : UserHomeStatus.loading;
    _notify();

    try {
      final HomeFeed next = await service.home(
        onWaking: () {
          if (!_disposed && request == _generation) {
            _waking = true;
            _notify();
          }
        },
      );
      if (_disposed || request != _generation) {
        return;
      }
      _feed = next;
      _status = UserHomeStatus.loaded;
      _loading = false;
      _waking = false;
      _error = null;
      _refreshError = null;
      _notify();
      favorites?.load(_propertyIds(next));
    } on ApiException catch (exception) {
      _finishFailure(request, hadData, exception.message);
    } catch (_) {
      _finishFailure(
        request,
        hadData,
        'Không thể tải dữ liệu trang chủ. Vui lòng thử lại.',
      );
    }
  }

  Future<void> retry() => load(refresh: hasData);

  Future<void> refresh() => load(refresh: true);

  void _finishFailure(int request, bool hadData, String message) {
    if (_disposed || request != _generation) {
      return;
    }
    _loading = false;
    _waking = false;
    _error = hadData ? null : message;
    _refreshError = hadData ? message : null;
    _status = hadData ? UserHomeStatus.loaded : UserHomeStatus.error;
    _notify();
  }

  Iterable<String> _propertyIds(HomeFeed value) sync* {
    yield* value.latest.map((property) => property.id);
    yield* value.rent.map((property) => property.id);
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    super.dispose();
  }
}
