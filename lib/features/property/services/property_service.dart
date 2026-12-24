import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/wake_up_retry.dart';
import '../../saved/models/saved_property.dart';
import '../models/home_feed.dart';
import '../models/property.dart';
import '../models/property_detail.dart';
import '../models/property_filters.dart';
import '../models/report_reason.dart';
import '../models/property_page.dart';
import '../models/search_suggestions.dart';

class PropertyService {
  PropertyService(this.client, [AppConfig? config])
    : config = config ?? client.config;

  final ApiClient client;
  final AppConfig config;

  Future<HomeFeed> home({void Function()? onWaking}) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/mobile/catalog/home'),
      onWaking: onWaking,
    );
    return HomeFeed.fromJson(response);
  }

  Future<SearchSuggestions> suggest(
    String query, {
    TransactionType? transaction,
    void Function()? onWaking,
  }) async {
    final Map<String, String> params = <String, String>{'q': query};
    final String? transactionValue = _transaction(transaction);
    if (transactionValue != null) {
      params['transaction'] = transactionValue;
    }
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/mobile/catalog/suggest', query: params),
      onWaking: onWaking,
    );
    return SearchSuggestions.fromJson(response);
  }

  Future<PropertyPage> search(
    PropertyFilters filters, {
    int page = 1,
    int pageSize = 12,
    void Function()? onWaking,
  }) async {
    final Map<String, String> query = <String, String>{
      ...filters.toQuery(),
      'page': page.toString(),
      'pageSize': pageSize.clamp(1, 50).toString(),
    };
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/mobile/catalog/search', query: query),
      onWaking: onWaking,
    );
    return PropertyPage.fromJson(response);
  }

  Future<PropertyDetail> detail(String id, {void Function()? onWaking}) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/mobile/catalog/properties/$id'),
      onWaking: onWaking,
    );
    return PropertyDetail.fromJson(response);
  }

  Future<List<Property>> similar(String id, {void Function()? onWaking}) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get('/properties/$id/similar'),
      onWaking: onWaking,
    );
    final Object? items = response['items'];
    return items is List
        ? items
              .whereType<Map>()
              .map(
                (Map item) =>
                    Property.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
        : const <Property>[];
  }

  Future<void> recordView(String id) async {
    try {
      await client.post('/catalog/properties/$id/view');
    } catch (_) {
      // Analytics cannot prevent a detail page from opening.
    }
  }

  /// Tells the staff that a listing is wrong or no longer available.
  Future<void> report(String id, ReportReason reason, String note) async {
    await client.post(
      '/customer/properties/$id/report',
      body: <String, dynamic>{'reason': reason.code, 'note': note},
    );
  }

  Future<Set<String>> favouriteIds(Iterable<String> ids) async {
    final List<String> values = ids
        .where((String id) => id.isNotEmpty)
        .take(50)
        .toList(growable: false);
    if (values.isEmpty) {
      return <String>{};
    }
    final Map<String, dynamic> response = await client.get(
      '/customer/favorites/status',
      query: <String, String>{'ids': values.join(',')},
    );
    final Object? saved = response['ids'];
    return saved is List ? saved.whereType<String>().toSet() : <String>{};
  }

  Future<SavedPropertyPage> favourites({
    int page = 1,
    int pageSize = 50,
  }) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get(
        '/customer/favorites',
        query: <String, String>{'page': '$page', 'pageSize': '$pageSize'},
      ),
    );
    return SavedPropertyPage.fromJson(response, page: page, pageSize: pageSize);
  }

  Future<void> saveFavourite(String id) async {
    await client.put('/customer/favorites/$id');
  }

  Future<void> removeFavourite(String id) async {
    await client.delete('/customer/favorites/$id');
  }

  String imageUrl(String id) {
    return '${config.apiBaseUrl}/catalog/media/$id?public=true';
  }

  static String? _transaction(TransactionType? value) {
    return switch (value) {
      TransactionType.sale => 'Sale',
      TransactionType.rent => 'Rent',
      _ => null,
    };
  }
}
