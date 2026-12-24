import '../../../core/network/api_client.dart';
import '../../../core/network/wake_up_retry.dart';
import '../models/inquiry.dart';

class InquiryService {
  InquiryService(this.client);

  final ApiClient client;

  Future<InquiryPage> mine({int page = 1, int pageSize = 20}) async {
    final Map<String, dynamic> response = await withWakeUp(
      () => client.get(
        '/customer/inquiries',
        query: <String, String>{'page': '$page', 'pageSize': '$pageSize'},
      ),
    );
    return InquiryPage.fromJson(response, page: page, pageSize: pageSize);
  }

  /// The server only lists requests, so one is looked up page by page. Null
  /// when it is not there.
  Future<Inquiry?> find(String id) async {
    for (int page = 1; ; page++) {
      final InquiryPage result = await mine(page: page, pageSize: 50);
      for (final Inquiry item in result.items) {
        if (item.id == id) return item;
      }
      if (!result.hasMore) return null;
    }
  }
}
