import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_store.dart';
import '../../property/models/property.dart';
import '../../property/models/property_detail.dart';
import '../../property/services/property_service.dart';
import '../models/viewed_property.dart';

/// The homes this person opened last, newest first. Kept on the phone, one
/// list per account.
class RecentlyViewedController extends ChangeNotifier {
  RecentlyViewedController(this.service, this.store, {required this.userId});

  static const int limit = 20;
  static const int _refreshBatch = 4;

  final PropertyService service;
  final SecureStore store;
  final String? Function() userId;
  List<Property> _items = const <Property>[];
  String? _owner;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();
  bool _refreshing = false;
  bool _disposed = false;

  List<Property> get items => _items;

  static String key(String userId) => 'recently_viewed:$userId';

  /// Reads the stored list of whoever is signed in; later calls do nothing.
  Future<void> load() {
    final String? user = userId();
    if (user == null) return Future<void>.value();
    if (_owner == user) return _loading ?? Future<void>.value();
    _owner = user;
    _items = const <Property>[];
    return _loading = _read(user);
  }

  Future<void> _read(String user) async {
    List<Property> stored = const <Property>[];
    try {
      final Object? raw = jsonDecode(await store.read(key(user)) ?? '[]');
      stored = <Property>[
        for (final Object? row in raw is List ? raw : const <Object?>[])
          if (row is Map) Property.fromJson(Map<String, dynamic>.from(row)),
      ].where((Property home) => home.id.isNotEmpty).take(limit).toList();
    } catch (_) {
      // An unreadable list starts again empty.
    }
    if (_owner != user) return;
    _items = stored;
    _notify();
  }

  Future<void> record(PropertyDetail detail) async {
    final String? user = userId();
    if (user == null || detail.item.id.isEmpty) return;
    await load();
    if (_owner != user) return;
    final Property home = viewedProperty(detail);
    _change(<Property>[
      home,
      ..._items.where((Property item) => item.id != home.id),
    ]);
    await _writes;
  }

  void remove(String id) =>
      _change(_items.where((Property item) => item.id != id).toList());

  void clear() => _change(const <Property>[]);

  /// Puts back a list taken from [items], after an undo.
  void restore(List<Property> previous) => _change(previous);

  /// Brings prices and status up to date and drops homes no longer listed.
  /// Without a connection the stored cards stay.
  Future<void> refresh() async {
    await load();
    final String? user = _owner;
    if (_refreshing || user == null) return;
    _refreshing = true;
    try {
      final List<String> ids = _items
          .map((Property home) => home.id)
          .toList(growable: false);
      for (int start = 0; start < ids.length; start += _refreshBatch) {
        final Iterable<String> batch = ids.skip(start).take(_refreshBatch);
        final List<(String, Property?, bool)> results = await Future.wait(
          batch.map(_fetch),
        );
        if (_disposed || _owner != user) return;
        // Applied to the current list: it may have changed meanwhile.
        final Map<String, Property?> found = <String, Property?>{
          for (final (String id, Property? home, bool answered) in results)
            if (answered) id: home,
        };
        // No answer at all means no connection, so stop asking.
        if (found.isEmpty) return;
        _change(<Property>[
          for (final Property item in _items)
            if (!found.containsKey(item.id)) item else ?found[item.id],
        ]);
      }
    } finally {
      _refreshing = false;
    }
  }

  Future<(String, Property?, bool)> _fetch(String id) async {
    try {
      return (id, viewedProperty(await service.detail(id)), true);
    } on ApiException catch (failure) {
      return (id, null, failure.status == 404);
    } catch (_) {
      return (id, null, false);
    }
  }

  /// Forgets the list in memory when the account changes; it stays stored.
  void signedOut() {
    _owner = null;
    _loading = null;
    _items = const <Property>[];
    _notify();
  }

  /// Removes the stored list too, once the account itself is deleted.
  Future<void> forget(String user) async {
    if (_owner == user) signedOut();
    await _write(() => store.delete(key(user)));
  }

  void _change(List<Property> next) {
    final String? user = _owner;
    if (user == null) return;
    _items = List<Property>.unmodifiable(next.take(limit));
    final String json = jsonEncode(
      _items.map((Property home) => viewedPropertyJson(home)).toList(),
    );
    unawaited(_write(() => store.write(key(user), json)));
    _notify();
  }

  Future<void> _write(Future<void> Function() action) {
    return _writes = _writes.then((_) => action()).catchError((Object _) {
      // The list still works until the app closes.
    });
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
