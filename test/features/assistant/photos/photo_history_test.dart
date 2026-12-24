import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/assistant/models/photo_history.dart';

void main() {
  test('keeps visible text before all photo lines', () {
    final ParsedPhotoMessage parsed = parseStoredPhotoMessage(
      'So sánh giúp mình\n[Ảnh 1: one]\n[Ảnh 2: two',
    );
    expect(parsed.text, 'So sánh giúp mình');
    expect(parsed.photoCount, 2);
  });

  test('cuts a same-line photo marker from a session title', () {
    final ParsedPhotoMessage parsed = parseStoredPhotoMessage(
      'So sánh giúp mình [Ảnh 1: apartment]',
    );
    expect(parsed.text, 'So sánh giúp mình');
    expect(parsed.photoCount, 1);
  });

  test(
    'default photo prompt is not visible and ordinary text is unchanged',
    () {
      expect(
        parseStoredPhotoMessage('Đọc ảnh bất động sản\n[Ảnh 1: one]').text,
        isEmpty,
      );
      expect(parseStoredPhotoMessage('Chào bạn').text, 'Chào bạn');
      expect(parseStoredPhotoMessage('Chào bạn').photoCount, 0);
    },
  );
}
