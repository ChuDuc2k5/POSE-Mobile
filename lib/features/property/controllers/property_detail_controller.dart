import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/property.dart';
import '../models/property_detail.dart';
import '../services/property_service.dart';
import 'favorites_controller.dart';

enum PropertyDetailStatus { idle, loading, loaded, error, notFound }

class PropertyDetailController extends ChangeNotifier {
  PropertyDetailController(this.service, [this.favorites, this.onLoaded]);

  final PropertyService service;
  final FavoritesController? favorites;
  final void Function(PropertyDetail detail)? onLoaded;

  PropertyDetailStatus status = PropertyDetailStatus.idle;
  PropertyDetail? detail;
  List<Property> similar = const <Property>[];
  String? errorMessage;
  bool waking = false;
  bool similarFailed = false;

  String? _id;
  int _request = 0;
  bool _viewRecorded = false;
  bool _disposed = false;

  bool get isLoading => status == PropertyDetailStatus.loading;
  bool get isNotFound => status == PropertyDetailStatus.notFound;

  Future<void> load(String id) async {
    final int request = ++_request;
    if (_id != id) {
      _viewRecorded = false;
    }
    _id = id;
    detail = null;
    similar = const <Property>[];
    errorMessage = null;
    waking = false;
    similarFailed = false;

    if (!_isUuid(id)) {
      status = PropertyDetailStatus.notFound;
      _notify();
      return;
    }

    status = PropertyDetailStatus.loading;
    _notify();
    try {
      final PropertyDetail loaded = await service.detail(
        id,
        onWaking: () {
          if (_isCurrent(request)) {
            waking = true;
            _notify();
          }
        },
      );
      if (!_isCurrent(request)) {
        return;
      }
      detail = loaded;
      status = PropertyDetailStatus.loaded;
      waking = false;
      _notify();
      onLoaded?.call(loaded);

      await Future.wait<void>(<Future<void>>[
        _recordViewOnce(id),
        favorites?.load(<String>[loaded.item.id]) ?? Future<void>.value(),
      ]);
      if (!_isCurrent(request)) {
        return;
      }
      await _loadSimilar(id, request);
      if (_isCurrent(request) && detail != null) {
        await favorites?.load(similar.map((Property value) => value.id));
      }
    } on ApiException catch (exception) {
      if (!_isCurrent(request)) {
        return;
      }
      if (exception.status == 404) {
        status = PropertyDetailStatus.notFound;
        errorMessage = null;
      } else {
        status = PropertyDetailStatus.error;
        errorMessage = exception.message;
      }
      waking = false;
      _notify();
    } catch (_) {
      if (!_isCurrent(request)) {
        return;
      }
      status = PropertyDetailStatus.error;
      errorMessage = 'Không thể tải thông tin bất động sản. Vui lòng thử lại.';
      waking = false;
      _notify();
    }
  }

  Future<void> retry() async {
    final String? id = _id;
    if (id != null) {
      await load(id);
    }
  }

  Future<void> _recordViewOnce(String id) async {
    if (_viewRecorded) {
      return;
    }
    _viewRecorded = true;
    await service.recordView(id);
  }

  Future<void> _loadSimilar(String id, int request) async {
    try {
      final List<Property> values = await service.similar(id);
      if (_isCurrent(request)) {
        similar = values.take(4).toList(growable: false);
        similarFailed = false;
        waking = false;
        _notify();
      }
    } catch (_) {
      if (_isCurrent(request)) {
        similar = const <Property>[];
        similarFailed = true;
        waking = false;
        _notify();
      }
    }
  }

  bool _isCurrent(int request) => !_disposed && request == _request;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static bool _isUuid(String value) {
    return RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
    ).hasMatch(value);
  }
}
