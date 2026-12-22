import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_store.dart';
import '../../property/models/home_feed.dart';
import '../../property/models/project_summary.dart';
import '../../property/models/property.dart';
import '../../property/models/search_suggestions.dart';
import '../../property/services/property_service.dart';

enum SearchRequestState { idle, loading, data, error }

class SearchController extends ChangeNotifier {
  SearchController(
    this.service, {
    required this.store,
    required this.userId,
    this.debounceDuration = const Duration(milliseconds: 400),
  });

  final PropertyService service;
  final SecureStore store;
  final String userId;
  final Duration debounceDuration;

  SearchSuggestions? suggestions;
  SearchRequestState suggestionState = SearchRequestState.idle;
  String? errorMessage;
  bool waking = false;
  List<String> history = <String>[];
  List<ProjectSummary> homeProjects = <ProjectSummary>[];
  TransactionType? transaction;

  Timer? _debounce;
  int _generation = 0;
  bool _disposed = false;

  String get historyKey => 'search_history:$userId';

  Future<void> initialize() async {
    unawaited(loadHomeProjects());
    try {
      final String? raw = await store.read(historyKey);
      if (_disposed) return;
      if (raw == null || raw.trim().isEmpty) {
        history = <String>[];
      } else {
        final Object? decoded = jsonDecode(raw);
        history = decoded is List
            ? _cleanHistory(decoded.whereType<String>())
            : <String>[];
      }
    } catch (_) {
      if (!_disposed) history = <String>[];
    }
    _notify();
  }

  void setTransaction(TransactionType? value) {
    if (transaction == value) return;
    transaction = value;
    _generation++;
    _debounce?.cancel();
    suggestions = null;
    suggestionState = _lastQuery.trim().length >= 2
        ? SearchRequestState.loading
        : SearchRequestState.idle;
    if (_lastQuery.trim().length >= 2) {
      _scheduleSuggestionRequest(_lastQuery);
    }
    _notify();
  }

  void queryChanged(String query) {
    if (query == _lastQuery) return;
    _lastQuery = query;
    _generation++;
    _debounce?.cancel();
    errorMessage = null;
    if (query.trim().length < 2) {
      suggestions = null;
      suggestionState = SearchRequestState.idle;
      _notify();
      return;
    }
    _debounce = Timer(debounceDuration, () => _requestSuggestions(query));
    _notify();
  }

  Future<void> submit(String rawQuery) async {
    final String query = rawQuery.trim();
    if (query.isEmpty) return;
    await remember(query);
  }

  Future<void> retrySuggestions() async {
    await _requestSuggestions(_lastQuery);
  }

  Future<void> remember(String rawQuery) async {
    final String query = rawQuery.trim();
    if (query.isEmpty || _disposed) return;
    history = _cleanHistory(<String>[query, ...history]);
    _notify();
    try {
      await store.write(historyKey, jsonEncode(history));
    } catch (_) {
      // Search remains useful when secure storage is temporarily unavailable.
    }
  }

  Future<void> removeHistory(String value) async {
    history = history
        .where((String item) => item.toLowerCase() != value.toLowerCase())
        .toList(growable: false);
    _notify();
    try {
      await store.write(historyKey, jsonEncode(history));
    } catch (_) {}
  }

  Future<void> clearHistory() async {
    history = <String>[];
    _notify();
    try {
      await store.delete(historyKey);
    } catch (_) {}
  }

  Future<void> _requestSuggestions(String rawQuery) async {
    final String query = rawQuery.trim();
    if (query.length < 2 || _disposed) return;
    final int generation = ++_generation;
    suggestionState = SearchRequestState.loading;
    errorMessage = null;
    _notify();
    try {
      final SearchSuggestions result = await service.suggest(
        query,
        transaction: transaction,
        onWaking: () => _setWaking(generation),
      );
      if (_disposed || generation != _generation) return;
      suggestions = result;
      suggestionState = SearchRequestState.data;
      waking = false;
      _notify();
    } on ApiException catch (exception) {
      if (_disposed || generation != _generation) return;
      suggestionState = SearchRequestState.error;
      errorMessage = exception.message;
      waking = false;
      _notify();
    } catch (_) {
      if (_disposed || generation != _generation) return;
      suggestionState = SearchRequestState.error;
      errorMessage = 'Không thể tải gợi ý. Vui lòng thử lại.';
      waking = false;
      _notify();
    }
  }

  String _lastQuery = '';

  Future<void> loadHomeProjects() async {
    if (_disposed || homeProjects.isNotEmpty) return;
    try {
      final HomeFeed feed = await service.home();
      if (_disposed) return;
      homeProjects = feed.projects.take(3).toList(growable: false);
      _notify();
    } catch (_) {
      // The highlighted project block is optional when the feed is unavailable.
    }
  }

  void _scheduleSuggestionRequest(String query) {
    if (query.trim().length < 2) return;
    _debounce = Timer(debounceDuration, () => _requestSuggestions(query));
  }

  void _setWaking(int generation) {
    if (_disposed || generation != _generation) return;
    waking = true;
    _notify();
  }

  List<String> _cleanHistory(Iterable<String> values) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    for (final String value in values) {
      final String item = value.trim();
      final String key = item.toLowerCase();
      if (item.isEmpty || seen.contains(key)) continue;
      seen.add(key);
      result.add(item);
      if (result.length == 8) break;
    }
    return result;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
