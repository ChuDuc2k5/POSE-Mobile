// ignore_for_file: prefer_final_fields
import 'package:flutter/foundation.dart';

import '../../property/models/property.dart';
import '../models/chat_models.dart';
import '../services/assistant_service.dart';

class ChatController extends ChangeNotifier {
  ChatController(this.service);
  final AssistantService service;

  List<ChatMessage> _messages = const <ChatMessage>[];
  String? _sessionId;
  Property? _property;
  bool _busy = false;
  bool _opening = false;
  bool _waking = false;
  String? _error;
  bool _offline = false;

  List<ChatMessage> get messages => _messages;
  String? get sessionId => _sessionId;
  bool get busy => _busy;
  bool get opening => _opening;
  bool get waking => _waking;
  String? get error => _error;
  bool get offline => _offline;
  Property? get property => _property;

  Future<void> send(String text) => _unimplemented();
  Future<void> stop() => _unimplemented();
  Future<void> retry() => _unimplemented();
  void startNew({Property? about}) {
    _messages = const <ChatMessage>[];
    _sessionId = null;
    _property = about;
    _error = null;
    notifyListeners();
  }

  Future<void> open(String sessionId) => _unimplemented();
  Future<void> confirmAction(String actionId) => _unimplemented();
  Future<void> cancelAction(String actionId) => _unimplemented();
  Future<HandoffResult> requestHandoff() => _unimplementedResult();
  void clear() => startNew();

  Future<void> _unimplemented() => Future<void>.error(UnimplementedError());
  Future<HandoffResult> _unimplementedResult() =>
      Future<HandoffResult>.error(UnimplementedError());
}
