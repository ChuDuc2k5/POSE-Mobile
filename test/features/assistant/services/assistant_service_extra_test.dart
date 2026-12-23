import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';

void main() {
  test('handoff result decodes the needs-phone response', () {
    final HandoffResult result = HandoffResult.fromJson(<String, dynamic>{
      'sent': false,
      'needs_phone': true,
      'message': 'verify phone',
    });
    expect(result.sent, isFalse);
    expect(result.needsPhone, isTrue);
    expect(result.message, 'verify phone');
  });

  test('session summary defaults an absent message count to zero', () {
    final ChatSessionSummary summary = ChatSessionSummary.fromJson(
      <String, dynamic>{
        'id': 's1',
        'title': 'Conversation',
        'updated_at': '2026-12-24T00:00:00Z',
      },
    );
    expect(summary.messageCount, 0);
    expect(summary.pinned, isFalse);
  });
}
