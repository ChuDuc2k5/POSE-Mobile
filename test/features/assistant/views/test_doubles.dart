import 'dart:async';

import 'package:dio/dio.dart';
import 'package:pose_mobile/core/config/app_config.dart';
import 'package:pose_mobile/core/network/api_client.dart';
import 'package:pose_mobile/core/storage/secure_store.dart';
import 'package:pose_mobile/features/assistant/controllers/chat_controller.dart';
import 'package:pose_mobile/features/assistant/controllers/history_controller.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';
import 'package:pose_mobile/features/assistant/services/assistant_service.dart';
import 'package:pose_mobile/features/property/models/property.dart';

AssistantService testAssistantService() {
  return AssistantService(ApiClient(Dio(), const AppConfig()));
}

class TestChatController extends ChatController {
  TestChatController({
    List<ChatMessage> messages = const <ChatMessage>[],
    this.testBusy = false,
    this.testWaking = false,
    this.testOpening = false,
    this.testOffline = false,
    this.testError,
    this.testProperty,
  }) : _testMessages = messages,
       super(testAssistantService());

  List<ChatMessage> _testMessages;
  bool testBusy;
  bool testWaking;
  bool testOpening;
  bool testOffline;
  String? testError;
  Property? testProperty;
  final List<String> sent = <String>[];
  final List<String> opened = <String>[];
  int stopCalls = 0;
  int retryCalls = 0;
  int confirmCalls = 0;
  int cancelCalls = 0;
  Completer<void>? actionCompleter;
  int newConversationCalls = 0;

  @override
  List<ChatMessage> get messages => _testMessages;
  @override
  bool get busy => testBusy;
  @override
  bool get waking => testWaking;
  @override
  bool get opening => testOpening;
  @override
  bool get offline => testOffline;
  @override
  String? get error => testError;
  @override
  Property? get property => testProperty;

  void setMessages(List<ChatMessage> value) {
    _testMessages = value;
    notifyListeners();
  }

  @override
  Future<void> send(String text) async {
    sent.add(text);
    notifyListeners();
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    notifyListeners();
  }

  @override
  Future<void> retry() async {
    retryCalls++;
    notifyListeners();
  }

  @override
  Future<void> open(String sessionId) async {
    opened.add(sessionId);
    notifyListeners();
  }

  @override
  Future<void> confirmAction(String actionId) async {
    confirmCalls++;
    await actionCompleter?.future;
    notifyListeners();
  }

  @override
  Future<void> cancelAction(String actionId) async {
    cancelCalls++;
    await actionCompleter?.future;
    notifyListeners();
  }

  @override
  void startNew({Property? about}) {
    newConversationCalls++;
    _testMessages = const <ChatMessage>[];
    testProperty = about;
    notifyListeners();
  }
}

class TestHistoryController extends HistoryController {
  TestHistoryController({
    List<ChatSessionSummary> items = const <ChatSessionSummary>[],
  }) : _testItems = items,
       super(testAssistantService(), _TestStore());

  List<ChatSessionSummary> _testItems;
  int loadCalls = 0;
  final List<String> opened = <String>[];

  @override
  List<ChatSessionSummary> get items => _testItems;

  void setItems(List<ChatSessionSummary> value) {
    _testItems = value;
    notifyListeners();
  }

  @override
  Future<void> load() async {
    loadCalls++;
  }
}

class _TestStore implements SecureStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}

ChatMessage testMessage({
  String id = 'message-1',
  ChatRole role = ChatRole.assistant,
  String text = '',
  ChatStatus status = ChatStatus.done,
  ChatChoices? choices,
}) {
  return ChatMessage(
    id: id,
    role: role,
    text: text,
    status: status,
    choices: choices,
    createdAt: DateTime.utc(2026, 12, 24),
  );
}
