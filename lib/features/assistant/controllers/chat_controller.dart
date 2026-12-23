import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/server_event.dart';
import '../../property/models/property.dart';
import '../models/chat_models.dart';
import '../services/assistant_service.dart';

part 'chat_controller_requests.dart';
part 'chat_controller_lifecycle.dart';
part 'chat_controller_answers.dart';
part 'chat_controller_reveal.dart';

class ChatController extends ChangeNotifier {
  ChatController(
    this.service, {
    this.instantResponses = false,
    this.onHistoryChanged,
    this.onFavoriteSaved,
    this.onSessionGone,
    String? initialSessionId,
    Timer Function(Duration, void Function())? timerFactory,
    DateTime Function()? clock,
  }) : _sessionId = initialSessionId,
       timerFactory = timerFactory ?? Timer.new,
       clock = clock ?? DateTime.now;

  final AssistantService service;
  final bool instantResponses;
  final VoidCallback? onHistoryChanged;
  final void Function(List<String> propertyIds)? onFavoriteSaved;
  final void Function(String id)? onSessionGone;
  final Timer Function(Duration, void Function()) timerFactory;
  final DateTime Function() clock;

  List<ChatMessage> _messages = const <ChatMessage>[];
  String? _sessionId;
  Property? _property;
  bool _busy = false;
  bool _opening = false;
  bool _waking = false;
  String? _error;
  bool _offline = false;
  Map<String, dynamic>? _criteria;
  CancelToken? _cancelToken;
  CancelToken? _handoffCancelToken;
  Timer? _wakeTimer;
  Timer? _revealTimer;
  Completer<void>? _revealCompleter;
  int _generation = 0;
  bool _disposed = false;
  String? _lastFailedText;
  String? _lastOpenedId;
  String? _handoffKey;
  bool _historyRefreshed = false;
  final Map<String, Property> _bookingByAction = <String, Property>{};

  List<ChatMessage> get messages => _messages;
  String? get sessionId => _sessionId;
  bool get busy => _busy;
  bool get opening => _opening;
  bool get waking => _waking;
  String? get error => _error;
  bool get offline => _offline;
  Property? get property => _property;

  Future<void> send(String text) async {
    final String value = text.trim();
    if (_busy || value.isEmpty || _disposed) return;
    await _send(value, addUser: true, automaticRetry: true);
  }

  Future<void> retry() async {
    if (_busy || _disposed) return;
    if (_lastFailedText != null) {
      final String value = _lastFailedText!;
      _replaceFailedBubble();
      await _send(value, addUser: false, automaticRetry: false);
    } else if (_lastOpenedId != null) {
      await open(_lastOpenedId!);
    }
  }

  Future<void> stop() => _stopRequest();

  void startNew({Property? about}) {
    _stopRequest();
    _resetConversation(about: about);
    _notify();
  }

  Future<void> open(String id) async => _openSession(id);

  Future<void> confirmAction(String actionId) => _actionRequest(actionId, true);
  Future<void> cancelAction(String actionId) => _actionRequest(actionId, false);
  Future<HandoffResult> requestHandoff() => _handoff();

  void clear() {
    _stopRequest();
    _resetConversation();
    _opening = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _wakeTimer?.cancel();
    _revealTimer?.cancel();
    if (!(_revealCompleter?.isCompleted ?? true)) {
      _revealCompleter!.complete();
    }
    _revealCompleter = null;
    _cancelToken?.cancel();
    _handoffCancelToken?.cancel();
    _handoffCancelToken = null;
    super.dispose();
  }
}
