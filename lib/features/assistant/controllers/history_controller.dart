import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_store.dart';
import '../models/chat_models.dart';
import '../services/assistant_service.dart';

class HistoryGroup {
  const HistoryGroup({required this.label, required this.items});
  final String label;
  final List<ChatSessionSummary> items;
}

class HistoryController extends ChangeNotifier {
  HistoryController(
    this.service,
    this.store, {
    String Function()? userId,
    DateTime Function()? now,
  }) : _userId = userId ?? (() => ''),
       _now = now ?? DateTime.now;

  final AssistantService service;
  final SecureStore store;
  final String Function() _userId;
  final DateTime Function() _now;
  List<ChatSessionSummary> _items = const <ChatSessionSummary>[];
  Set<String> _pins = <String>{};
  bool _loading = false;
  String? _error;
  bool _disposed = false;
  CancelToken? _cancelToken;
  int _generation = 0;
  bool _reloadRequested = false;

  List<ChatSessionSummary> get items => _items;
  bool get loading => _loading;
  String? get error => _error;
  DateTime get now => _now();
  String get pinsKey => 'assistant_history_pins:${_userId()}';

  List<HistoryGroup> groups() {
    final DateTime now = _vietnam(_now());
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime week = today.subtract(Duration(days: today.weekday - 1));
    final DateTime month = DateTime(today.year, today.month);
    final Map<String, List<ChatSessionSummary>> grouped =
        <String, List<ChatSessionSummary>>{
          'ĐÃ GHIM': <ChatSessionSummary>[],
          'HÔM NAY': <ChatSessionSummary>[],
          'TUẦN NÀY': <ChatSessionSummary>[],
          'THÁNG NÀY': <ChatSessionSummary>[],
          'CŨ HƠN': <ChatSessionSummary>[],
        };
    for (final ChatSessionSummary item in _items) {
      if (_pins.contains(item.id)) {
        grouped['ĐÃ GHIM']!.add(item);
        continue;
      }
      final DateTime date = _vietnam(item.updatedAt);
      final String label = !date.isBefore(today)
          ? 'HÔM NAY'
          : !date.isBefore(week)
          ? 'TUẦN NÀY'
          : !date.isBefore(month)
          ? 'THÁNG NÀY'
          : 'CŨ HƠN';
      grouped[label]!.add(item);
    }
    return grouped.entries
        .where(
          (MapEntry<String, List<ChatSessionSummary>> entry) =>
              entry.value.isNotEmpty,
        )
        .map(
          (MapEntry<String, List<ChatSessionSummary>> entry) =>
              HistoryGroup(label: entry.key, items: entry.value),
        )
        .toList(growable: false);
  }

  Future<void> load() async {
    if (_disposed) return;
    if (_loading) {
      _reloadRequested = true;
      return;
    }
    final int generation = ++_generation;
    final String user = _userId();
    final CancelToken cancelToken = CancelToken();
    _cancelToken = cancelToken;
    _loading = true;
    _error = null;
    _notify();
    try {
      final String? rawPins = await store.read('assistant_history_pins:$user');
      if (_current(generation, user)) {
        _pins = _decodePins(rawPins);
        final List<Map<String, dynamic>> values = await service.sessions(
          cancelToken: cancelToken,
        );
        if (_current(generation, user)) {
          final List<ChatSessionSummary> loaded = values
              .map(ChatSessionSummary.fromJson)
              .toList();
          loaded.sort(
            (ChatSessionSummary a, ChatSessionSummary b) =>
                b.updatedAt.compareTo(a.updatedAt),
          );
          _items = loaded;
          _applyPins();
        }
      }
    } on ApiException catch (exception) {
      if (_current(generation, user)) _error = exception.message;
    } catch (_) {
      if (_current(generation, user)) {
        _error = 'Không thể tải lịch sử trò chuyện.';
      }
    }
    if (!_disposed && _loading) {
      _loading = false;
      _notify();
    }
    if (identical(_cancelToken, cancelToken)) _cancelToken = null;
    if (_reloadRequested && !_disposed) {
      _reloadRequested = false;
      await load();
    }
  }

  Future<void> togglePin(String id) async {
    if (_disposed) return;
    final Set<String> next = <String>{..._pins};
    if (!next.add(id)) next.remove(id);
    _pins = next;
    _applyPins();
    _notify();
    try {
      await store.write(pinsKey, jsonEncode(_pins.toList(growable: false)));
    } catch (_) {}
  }

  Future<String?> delete(String id) async {
    final String key = pinsKey;
    final List<ChatSessionSummary> before = _items;
    final bool wasPinned = _pins.contains(id);
    if (!before.any((ChatSessionSummary item) => item.id == id)) return null;
    final int generation = ++_generation;
    _items = before
        .where((ChatSessionSummary item) => item.id != id)
        .toList(growable: false);
    _pins.remove(id);
    _notify();
    try {
      await service.deleteSession(id);
      await store.write(key, jsonEncode(_pins.toList(growable: false)));
      return null;
    } on ApiException catch (exception) {
      if (!_disposed && generation == _generation) {
        _items = before;
        if (wasPinned) _pins.add(id);
        _applyPins();
        _notify();
      }
      return exception.message;
    } catch (_) {
      if (!_disposed && generation == _generation) {
        _items = before;
        if (wasPinned) _pins.add(id);
        _applyPins();
        _notify();
      }
      return 'Không thể xoá cuộc trò chuyện.';
    }
  }

  void remove(String id) {
    _items = _items
        .where((ChatSessionSummary item) => item.id != id)
        .toList(growable: false);
    _pins.remove(id);
    _notify();
  }

  void clear() {
    _generation++;
    _reloadRequested = false;
    _items = const <ChatSessionSummary>[];
    _pins = <String>{};
    _loading = false;
    _error = null;
    _notify();
  }

  Set<String> _decodePins(String? raw) {
    try {
      final Object? value = raw == null ? null : jsonDecode(raw);
      return value is List ? value.whereType<String>().toSet() : <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  void _applyPins() {
    _items = _items
        .map(
          (ChatSessionSummary item) => ChatSessionSummary(
            id: item.id,
            title: item.title,
            updatedAt: item.updatedAt,
            messageCount: item.messageCount,
            pinned: _pins.contains(item.id),
          ),
        )
        .toList(growable: false);
  }

  bool _current(int generation, String user) =>
      !_disposed && generation == _generation && user == _userId();
  DateTime _vietnam(DateTime value) =>
      value.toUtc().add(const Duration(hours: 7));
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cancelToken?.cancel();
    _cancelToken = null;
    super.dispose();
  }
}
