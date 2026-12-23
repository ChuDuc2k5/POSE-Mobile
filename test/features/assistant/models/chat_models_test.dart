import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/models/chat_models.dart';

void main() {
  test('missing lists are empty and choices without options are null', () {
    final ChatMessage message = ChatMessage.fromJson(<String, dynamic>{
      'id': 'm1',
      'role': 'assistant',
      'clarify': <String, dynamic>{'needed': true, 'question': 'Loại nào?'},
    });

    expect(message.sources, isEmpty);
    expect(message.related, isEmpty);
    expect(message.actions, isEmpty);
    expect(message.choices, isNull);
  });

  test('copyWith can clear nullable choice and booking fields', () {
    final ChatMessage message = ChatMessage.fromJson(<String, dynamic>{
      'id': 'm1',
      'role': 'assistant',
      'clarify': <String, dynamic>{
        'needed': true,
        'question': 'Loại nào?',
        'options': <String>['Căn hộ'],
      },
      'booking': <String, dynamic>{
        'type': 'booking_form',
        'property': <String, dynamic>{'id': 'p1'},
      },
    });

    final ChatMessage cleared = message.copyWith(
      clearChoices: true,
      clearBooking: true,
    );
    expect(cleared.choices, isNull);
    expect(cleared.booking, isNull);
  });
}
