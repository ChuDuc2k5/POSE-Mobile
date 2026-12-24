part of 'conversation_controller.dart';

extension ConversationSending on ConversationController {
  Future<void> send(String raw) async {
    final String body = raw.trim();
    if (body.isEmpty || body.length > 2000 || _disposed || unavailable) return;
    final String clientId = _uuid();
    _pending(clientId, MessageKind.text, body);
    await _transmit(clientId);
  }

  Future<void> sendProperty(String propertyId) async {
    if (propertyId.isEmpty || _disposed || unavailable) return;
    final String clientId = _uuid();
    _pending(clientId, MessageKind.property, '', propertyId: propertyId);
    await _transmit(clientId);
  }

  Future<void> sendImage(Uint8List bytes) async {
    if (bytes.isEmpty ||
        bytes.length > 5 * 1024 * 1024 ||
        _disposed ||
        unavailable) {
      return;
    }
    final String clientId = _uuid();
    _imageBytes[clientId] = bytes;
    _pending(clientId, MessageKind.image, '', localBytes: bytes);
    await _transmit(clientId);
  }

  void _pending(
    String clientId,
    MessageKind kind,
    String body, {
    String? propertyId,
    Uint8List? localBytes,
  }) {
    _messages.add(
      ConversationMessage(
        id: 'local:$clientId',
        clientId: clientId,
        kind: kind,
        body: body,
        propertyId: propertyId,
        localBytes: localBytes,
        createdAt: _clock().toUtc(),
        mine: true,
        delivery: MessageDelivery.sending,
      ),
    );
    _notify();
  }

  Future<void> retry(String clientId) async {
    final int index = _messages.indexWhere(
      (m) => m.clientId == clientId && m.delivery == MessageDelivery.failed,
    );
    if (index < 0 || _disposed) return;
    _messages[index] = _messages[index].copyWith(
      delivery: MessageDelivery.sending,
    );
    _sendErrors.remove(clientId);
    _notify();
    await _transmit(clientId);
  }

  void deleteFailed(String clientId) {
    _messages.removeWhere(
      (m) => m.clientId == clientId && m.delivery == MessageDelivery.failed,
    );
    _imageBytes.remove(clientId);
    _sendErrors.remove(clientId);
    _notify();
  }

  Future<void> _transmit(String clientId) async {
    final ConversationMessage? pending = _messages
        .where((m) => m.clientId == clientId)
        .firstOrNull;
    if (pending == null) return;
    try {
      final ConversationMessage answer = switch (pending.kind) {
        MessageKind.text => await service.sendText(id, clientId, pending.body),
        MessageKind.property => await service.sendProperty(
          id,
          clientId,
          pending.propertyId!,
        ),
        MessageKind.image => await service.sendImage(
          id,
          clientId,
          _imageBytes[clientId]!,
          'anh.jpg',
        ),
        MessageKind.appointment => throw StateError('Unsupported message kind'),
      };
      if (_disposed) return;
      final Uint8List? photo = _imageBytes.remove(clientId);
      final int local = _messages.indexWhere((m) => m.clientId == clientId);
      final int echo = _messages.indexWhere((m) => m.id == answer.id);
      if (local >= 0) {
        if (echo >= 0) {
          _messages.removeAt(local);
        } else {
          // The photo is already here; do not download it again.
          _messages[local] = answer.copyWith(localBytes: photo);
        }
      } else if (echo < 0) {
        _messages.add(answer);
      }
      _echoByClient.remove(clientId);
      _merge(const <ConversationMessage>[], pageCursor: null);
      _notify();
      onSent?.call(answer);
    } catch (failure) {
      if (_disposed || _echoByClient.containsKey(clientId)) return;
      final int local = _messages.indexWhere((m) => m.clientId == clientId);
      if (local >= 0) {
        _messages[local] = _messages[local].copyWith(
          delivery: MessageDelivery.failed,
        );
        if (failure is ApiException) _sendErrors[clientId] = failure.message;
        _notify();
      }
    }
  }

  String _uuid() {
    final Random random = Random.secure();
    String digits(int count) => List<String>.generate(
      count,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
    return '${digits(8)}-${digits(4)}-4${digits(3)}-'
        '${(8 + random.nextInt(4)).toRadixString(16)}${digits(3)}-'
        '${digits(12)}';
  }
}
