import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../services/property_service.dart';

class FavoritesController extends ChangeNotifier {
  FavoritesController(this.service);

  final PropertyService service;
  final Set<String> _saved = <String>{};
  final Set<String> _known = <String>{};
  final Set<String> _busy = <String>{};
  final Map<String, int> _versions = <String, int>{};
  int _generation = 0;
  bool _disposed = false;

  bool isSaved(String id) => _saved.contains(id);
  bool isBusy(String id) => _busy.contains(id);

  /// Take this before asking for a list of bookmarks, for [remember].
  Map<String, int> versions() => Map<String, int>.of(_versions);

  /// Marks [ids] as saved, except those changed since [before] was taken: the
  /// list the server sent is older than that change.
  void remember(Iterable<String> ids, Map<String, int> before) {
    if (_disposed) {
      return;
    }
    for (final String id in ids) {
      if (_versions[id] == before[id] && !_busy.contains(id)) {
        _known.add(id);
        _saved.add(id);
      }
    }
    _notify();
  }

  Future<void> load(Iterable<String> ids, {bool force = false}) async {
    final List<String> unknown = ids
        .where((String id) => id.isNotEmpty && (force || !_known.contains(id)))
        .toSet()
        .toList();
    if (unknown.isEmpty || _disposed) {
      return;
    }
    final int generation = _generation;
    final Map<String, int> versions = <String, int>{
      for (final String id in unknown) id: _versions[id] ?? 0,
    };
    for (int start = 0; start < unknown.length; start += 50) {
      final List<String> batch = unknown.sublist(
        start,
        (start + 50).clamp(0, unknown.length),
      );
      try {
        final Set<String> saved = await service.favouriteIds(batch);
        if (_disposed || generation != _generation) {
          return;
        }
        for (final String id in batch) {
          if ((_versions[id] ?? 0) != (versions[id] ?? 0)) {
            continue;
          }
          _known.add(id);
          if (saved.contains(id)) {
            _saved.add(id);
          } else {
            _saved.remove(id);
          }
        }
        _notify();
      } catch (_) {
        // Favourites are enhancement data; the catalogue remains usable.
      }
    }
  }

  Future<String?> toggle(String id) async {
    if (_disposed || _busy.contains(id)) {
      return null;
    }
    final bool wasSaved = _saved.contains(id);
    final int generation = _generation;
    _busy.add(id);
    _versions[id] = (_versions[id] ?? 0) + 1;
    if (wasSaved) {
      _saved.remove(id);
    } else {
      _saved.add(id);
    }
    _known.add(id);
    _notify();
    try {
      if (wasSaved) {
        await service.removeFavourite(id);
      } else {
        await service.saveFavourite(id);
      }
      if (!_disposed) {
        _busy.remove(id);
        _notify();
      }
      return null;
    } on ApiException catch (exception) {
      return _rollback(id, wasSaved, exception.message, generation);
    } catch (_) {
      return _rollback(
        id,
        wasSaved,
        'Không thể cập nhật mục đã lưu. Vui lòng thử lại.',
        generation,
      );
    }
  }

  void clear() {
    if (_disposed) {
      return;
    }
    _generation++;
    _versions.clear();
    _saved.clear();
    _known.clear();
    _busy.clear();
    _notify();
  }

  String? _rollback(String id, bool wasSaved, String message, int generation) {
    if (!_disposed && generation == _generation) {
      if (wasSaved) {
        _saved.add(id);
      } else {
        _saved.remove(id);
      }
      _busy.remove(id);
      _notify();
    }
    return message;
  }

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
}
