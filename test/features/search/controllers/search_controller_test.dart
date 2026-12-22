import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pose_mobile/core/storage/secure_store.dart';
import 'package:pose_mobile/features/property/models/search_suggestions.dart';
import 'package:pose_mobile/features/property/services/property_service.dart';
import 'package:pose_mobile/features/search/controllers/search_controller.dart';

class _MockPropertyService extends Mock implements PropertyService {}

class _MemoryStore implements SecureStore {
  final Map<String, String> values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  late _MockPropertyService service;
  late _MemoryStore store;

  setUp(() {
    service = _MockPropertyService();
    store = _MemoryStore();
  });

  test('stores newest history, removes case-insensitive duplicates, and caps at eight', () async {
    final SearchController controller = SearchController(
      service,
      store: store,
      userId: 'u-1',
      debounceDuration: Duration.zero,
    );
    await controller.initialize();
    for (int i = 0; i < 9; i++) {
      await controller.remember('Term $i');
    }
    await controller.remember('TERM 8');

    expect(controller.history, <String>[
      'TERM 8',
      'Term 7',
      'Term 6',
      'Term 5',
      'Term 4',
      'Term 3',
      'Term 2',
      'Term 1',
    ]);
    expect(store.values.keys, contains('search_history:u-1'));
    controller.dispose();
  });

  test('debounces suggestions and ignores an older response', () async {
    final Completer<SearchSuggestions> first = Completer<SearchSuggestions>();
    final Completer<SearchSuggestions> second = Completer<SearchSuggestions>();
    when(
      () => service.suggest(
        any(),
        transaction: any(named: 'transaction'),
        onWaking: any(named: 'onWaking'),
      ),
    ).thenAnswer((invocation) {
      return invocation.positionalArguments.first == 'ab'
          ? first.future
          : second.future;
    });
    final SearchController controller = SearchController(
      service,
      store: store,
      userId: 'u-1',
      debounceDuration: const Duration(milliseconds: 1),
    );
    controller.queryChanged('ab');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    controller.queryChanged('abc');
    await Future<void>.delayed(const Duration(milliseconds: 5));
    second.complete(
      const SearchSuggestions(projects: [], areas: [], properties: []),
    );
    await second.future;
    first.complete(
      const SearchSuggestions(projects: [], areas: [], properties: []),
    );
    await first.future;
    await Future<void>.delayed(Duration.zero);

    verify(
      () => service.suggest(
        'ab',
        transaction: null,
        onWaking: any(named: 'onWaking'),
      ),
    ).called(1);
    verify(
      () => service.suggest(
        'abc',
        transaction: null,
        onWaking: any(named: 'onWaking'),
      ),
    ).called(1);
    expect(controller.suggestionState, SearchRequestState.data);
    controller.dispose();
  });
}
