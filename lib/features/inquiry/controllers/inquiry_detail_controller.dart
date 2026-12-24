import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/inquiry.dart';
import '../services/inquiry_service.dart';

class InquiryDetailController extends ChangeNotifier {
  InquiryDetailController(this.service, this.id, {Inquiry? initial})
    : item = initial?.id == id ? initial : null;

  final InquiryService service;
  final String id;
  Inquiry? item;
  bool loading = false;
  bool missing = false;
  String? error;
  bool _disposed = false;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    error = null;
    missing = false;
    _notify();
    try {
      final Inquiry? found = await service.find(id);
      item = found ?? item;
      missing = item == null;
    } catch (failure) {
      error = failure is ApiException
          ? failure.message
          : 'Không thể tải yêu cầu tư vấn. Vui lòng thử lại.';
    } finally {
      loading = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
