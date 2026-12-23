// ignore_for_file: prefer_final_fields
import 'package:flutter/foundation.dart';

import '../../../core/storage/secure_store.dart';
import '../models/chat_models.dart';
import '../services/assistant_service.dart';

class HistoryGroup {
  const HistoryGroup({required this.label, required this.items});
  final String label;
  final List<ChatSessionSummary> items;
}

class HistoryController extends ChangeNotifier {
  HistoryController(this.service, this.store);
  final AssistantService service;
  final SecureStore store;

  List<ChatSessionSummary> _items = const <ChatSessionSummary>[];
  bool _loading = false;
  String? _error;

  List<ChatSessionSummary> get items => _items;
  bool get loading => _loading;
  String? get error => _error;
  List<HistoryGroup> groups() => const <HistoryGroup>[];
  Future<void> load() => _unimplemented();
  Future<void> togglePin(String id) => _unimplemented();
  Future<String?> delete(String id) => _unimplementedResult();
  void clear() {
    _items = const <ChatSessionSummary>[];
    _error = null;
    notifyListeners();
  }

  Future<void> _unimplemented() => Future<void>.error(UnimplementedError());
  Future<String?> _unimplementedResult() =>
      Future<String?>.error(UnimplementedError());
}
