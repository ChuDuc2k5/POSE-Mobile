import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/inquiry.dart';
import '../services/inquiry_service.dart';

class InquiriesController extends ChangeNotifier {
  InquiriesController(this.service);

  final InquiryService service;
  List<Inquiry> items = <Inquiry>[];
  bool loading = false;
  bool loadingMore = false;
  bool hasMore = false;
  String? error;
  String? loadMoreError;
  int _page = 0;
  int _run = 0;
  bool _disposed = false;

  Future<void> load() async {
    final int run = ++_run;
    loading = true;
    loadingMore = false;
    error = null;
    loadMoreError = null;
    _notify();
    try {
      final InquiryPage result = await service.mine();
      if (!_valid(run)) return;
      items = result.items;
      hasMore = result.hasMore;
      _page = 1;
    } catch (failure) {
      if (_valid(run)) error = _message(failure);
    } finally {
      if (_valid(run)) {
        loading = false;
        _notify();
      }
    }
  }

  Future<void> loadMore() async {
    if (loading || loadingMore || !hasMore) return;
    final int run = _run;
    loadingMore = true;
    loadMoreError = null;
    _notify();
    try {
      final InquiryPage result = await service.mine(page: _page + 1);
      if (!_valid(run)) return;
      final Set<String> known = items.map((item) => item.id).toSet();
      items = <Inquiry>[
        ...items,
        ...result.items.where((item) => known.add(item.id)),
      ];
      hasMore = result.hasMore;
      _page++;
    } catch (failure) {
      if (_valid(run)) loadMoreError = _message(failure);
    } finally {
      if (_valid(run)) {
        loadingMore = false;
        _notify();
      }
    }
  }

  String _message(Object failure) => failure is ApiException
      ? failure.message
      : 'Không thể tải yêu cầu tư vấn. Vui lòng thử lại.';

  bool _valid(int run) => !_disposed && run == _run;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
