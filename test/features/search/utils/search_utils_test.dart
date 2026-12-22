import 'package:flutter_test/flutter_test.dart';
import 'package:pose_mobile/features/search/utils/filter_formatters.dart';
import 'package:pose_mobile/features/search/utils/search_text.dart';

void main() {
  test('formats price and area ranges in Vietnamese display units', () {
    expect(
      formatFilterRange(min: null, max: 3000000000, price: true),
      'Dưới 3 tỷ',
    );
    expect(
      formatFilterRange(min: 1000000000, max: 3000000000, price: true),
      '1–3 tỷ',
    );
    expect(
      formatFilterRange(min: 30000000, max: null, price: true),
      'Trên 30 triệu',
    );
    expect(formatFilterRange(min: 50, max: 100, price: false), '50 m²–100 m²');
    expect(formatFilterRange(min: null, max: 50, price: false), 'Dưới 50 m²');
  });

  test('folds accents and maps highlights without splitting emoji', () {
    expect(foldSearchText('Quận 7'), 'quan 7');
    final List<SearchTextSegment> highlighted = highlightSearchText(
      'Quận 7',
      'quan 7',
    );
    expect(highlighted.single.text, 'Quận 7');
    expect(highlighted.single.highlighted, isTrue);
    expect(
      highlightSearchText('🏙️ Vinhomes', 'vinho').map((item) => item.text),
      <String>['🏙️ ', 'Vinho', 'mes'],
    );
  });
}
