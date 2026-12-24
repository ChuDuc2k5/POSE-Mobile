import '../../property/models/property.dart';
import 'photo_chat_models.dart';
import 'photo_history.dart';

enum ChatRole { user, assistant }

enum ChatStatus { sending, streaming, done, stopped, failed }

class ChatSource {
  const ChatSource({required this.property, this.number, this.reason});
  final Property property;
  final int? number;
  final String? reason;

  factory ChatSource.fromJson(Map<String, dynamic> json) {
    return ChatSource(
      property: Property.fromJson(json),
      number: _int(json['number']),
      reason: _stringOrNull(json['reason']),
    );
  }
}

class ChatChoices {
  const ChatChoices({required this.question, required this.options});
  final String question;
  final List<String> options;

  factory ChatChoices.fromJson(Map<String, dynamic> json) {
    return ChatChoices(
      question: _string(json['question']),
      options: _strings(json['options']),
    );
  }
}

enum ChatActionState { pending, working, confirmed, cancelled, expired, failed }

class ChatAction {
  const ChatAction({
    required this.id,
    required this.tool,
    required this.summary,
    this.expiresAt,
    required this.state,
    this.message,
  });
  final String id;
  final String tool;
  final String summary;
  final DateTime? expiresAt;
  final ChatActionState state;
  final String? message;

  factory ChatAction.fromJson(Map<String, dynamic> json) {
    return ChatAction(
      id: _string(json['id']),
      tool: _string(json['tool']),
      summary: _string(json['summary_vi'] ?? json['summary']),
      expiresAt: _date(json['expires_at']),
      state: _actionState(json['status']),
      message: _stringOrNull(json['message']),
    );
  }
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.status,
    this.sources = const <ChatSource>[],
    this.related = const <ChatSource>[],
    this.choices,
    this.actions = const <ChatAction>[],
    this.booking,
    this.photos = const <ChatPhoto>[],
    this.photoAnswer,
    this.photosOf,
    this.rawText,
    required this.createdAt,
  });
  final String id;
  final ChatRole role;
  final String text;
  final ChatStatus status;
  final List<ChatSource> sources;
  final List<ChatSource> related;
  final ChatChoices? choices;
  final List<ChatAction> actions;
  final Property? booking;
  final List<ChatPhoto> photos;
  final PhotoAnswer? photoAnswer;
  final String? photosOf;
  final String? rawText;
  final DateTime createdAt;

  int get photoCount {
    if (photos.isNotEmpty) return photos.length;
    return parseStoredPhotoMessage(rawText ?? text).photoCount;
  }

  ChatMessage copyWith({
    String? id,
    ChatRole? role,
    String? text,
    ChatStatus? status,
    List<ChatSource>? sources,
    List<ChatSource>? related,
    ChatChoices? choices,
    bool clearChoices = false,
    List<ChatAction>? actions,
    Property? booking,
    bool clearBooking = false,
    List<ChatPhoto>? photos,
    PhotoAnswer? photoAnswer,
    bool clearPhotoAnswer = false,
    String? photosOf,
    bool clearPhotosOf = false,
    String? rawText,
    bool clearRawText = false,
    DateTime? createdAt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      text: text ?? this.text,
      status: status ?? this.status,
      sources: sources ?? this.sources,
      related: related ?? this.related,
      choices: clearChoices ? null : choices ?? this.choices,
      actions: actions ?? this.actions,
      booking: clearBooking ? null : booking ?? this.booking,
      photos: photos ?? this.photos,
      photoAnswer: clearPhotoAnswer ? null : photoAnswer ?? this.photoAnswer,
      photosOf: clearPhotosOf ? null : photosOf ?? this.photosOf,
      rawText: clearRawText ? null : rawText ?? this.rawText,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final Map<String, dynamic>? clarify = _map(json['clarify']);
    final Map<String, dynamic>? refine = _map(clarify?['refine']);
    final Map<String, dynamic>? choiceJson = clarify?['needed'] == true
        ? clarify
        : refine;
    final List<String> choiceOptions = choiceJson == null
        ? const <String>[]
        : _strings(choiceJson['options']);
    final dynamic bookingJson = json['booking'];
    final Map<String, dynamic>? propertyJson = bookingJson is Map
        ? _map(bookingJson['property'])
        : null;
    final ChatRole role = json['role'] == 'user'
        ? ChatRole.user
        : ChatRole.assistant;
    final String storedText = _string(json['text'] ?? json['content']);
    final ParsedPhotoMessage parsed = role == ChatRole.user
        ? parseStoredPhotoMessage(storedText)
        : ParsedPhotoMessage(text: storedText, photoCount: 0);
    return ChatMessage(
      id: _string(json['id']),
      role: role,
      text: parsed.text,
      status: _status(json['status']),
      sources: _sources(json['sources']),
      related: _sources(json['related']),
      choices: choiceJson == null || choiceOptions.isEmpty
          ? null
          : ChatChoices(
              question: _string(choiceJson['question']),
              options: choiceOptions,
            ),
      actions: _actions(json['actions']),
      booking: propertyJson == null ? null : Property.fromJson(propertyJson),
      rawText: role == ChatRole.user ? storedText : null,
      createdAt:
          _date(json['created_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
    );
  }
}

class ChatSessionSummary {
  const ChatSessionSummary({
    required this.id,
    required this.title,
    required this.updatedAt,
    required this.messageCount,
    required this.pinned,
  });
  final String id;
  final String title;
  final DateTime updatedAt;
  final int messageCount;
  final bool pinned;

  factory ChatSessionSummary.fromJson(Map<String, dynamic> json) {
    final String title = _string(json['title']);
    final String storedTitle = title.isEmpty ? _string(json['preview']) : title;
    final ParsedPhotoMessage parsed = parseStoredPhotoMessage(storedTitle);
    return ChatSessionSummary(
      id: _string(json['id']),
      title: parsed.photoCount == 0
          ? storedTitle
          : parsed.text.isEmpty
          ? 'Ảnh bất động sản'
          : parsed.text,
      updatedAt:
          _date(json['updated_at']) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      messageCount: _int(json['message_count']) ?? 0,
      pinned: json['pinned'] == true,
    );
  }
}

class HandoffResult {
  const HandoffResult({
    required this.sent,
    required this.needsPhone,
    required this.message,
  });
  final bool sent;
  final bool needsPhone;
  final String message;

  factory HandoffResult.fromJson(Map<String, dynamic> json) => HandoffResult(
    sent: json['sent'] == true,
    needsPhone: json['needs_phone'] == true,
    message: _string(json['message']),
  );
}

String _string(Object? value) => value is String ? value : '';
String? _stringOrNull(Object? value) =>
    value is String && value.isNotEmpty ? value : null;
int? _int(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value');
DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
Map<String, dynamic>? _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : null;
List<String> _strings(Object? value) =>
    value is List ? value.whereType<String>().toList() : <String>[];
List<ChatSource> _sources(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => ChatSource.fromJson(Map<String, dynamic>.from(item)))
          .toList()
    : <ChatSource>[];
List<ChatAction> _actions(Object? value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => ChatAction.fromJson(Map<String, dynamic>.from(item)))
          .toList()
    : <ChatAction>[];
ChatStatus _status(Object? value) => ChatStatus.values.firstWhere(
  (item) => item.name == '$value'.toLowerCase(),
  orElse: () => ChatStatus.done,
);
ChatActionState _actionState(Object? value) =>
    ChatActionState.values.firstWhere(
      (item) => item.name == '$value'.toLowerCase(),
      orElse: () => ChatActionState.pending,
    );
