import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../assistant/services/photo_picker.dart';
import '../../assistant/services/photo_preparer.dart';
import '../models/saved_home.dart';
import '../services/messages_service.dart';

class MessageAttachmentsController extends ChangeNotifier {
  MessageAttachmentsController(
    this.service, {
    PhotoPicker? picker,
    PhotoPreparer? preparer,
  }) : picker = picker ?? ImagePickerPhotoPicker(),
       preparer = preparer ?? PhotoPreparer();

  final MessagesService service;
  final PhotoPicker picker;
  final PhotoPreparer preparer;
  final List<SavedHome> homes = <SavedHome>[];
  bool loading = false;
  String? error;
  int _generation = 0;
  bool _disposed = false;

  bool get hasCamera => picker.hasCamera;
  void clearError() {
    error = null;
    _notify();
  }

  Future<List<Uint8List>> gallery() async {
    try {
      final List<Uint8List> raw = await picker.gallery(10);
      return await _prepare(raw.take(10));
    } on PhotoException catch (failure) {
      error = _photoError(failure);
      _notify();
      return <Uint8List>[];
    } catch (_) {
      error = 'Không thể đọc ảnh. Vui lòng thử lại.';
      _notify();
      return <Uint8List>[];
    }
  }

  Future<List<Uint8List>> camera() async {
    try {
      final Uint8List? raw = await picker.camera();
      return raw == null ? <Uint8List>[] : await _prepare(<Uint8List>[raw]);
    } on PhotoException catch (failure) {
      error = _photoError(failure);
      _notify();
      return <Uint8List>[];
    } catch (_) {
      error = 'Không thể đọc ảnh. Vui lòng thử lại.';
      _notify();
      return <Uint8List>[];
    }
  }

  Future<List<Uint8List>> _prepare(Iterable<Uint8List> values) async {
    final List<Uint8List> ready = <Uint8List>[];
    for (final Uint8List bytes in values) {
      try {
        final photo = await preparer.preparePhoto(bytes);
        if (photo.bytes.length > 5 * 1024 * 1024) {
          throw const PhotoException(PhotoExceptionKind.tooLarge);
        }
        ready.add(photo.bytes);
      } on PhotoException catch (failure) {
        error = _photoError(failure);
        _notify();
      }
    }
    return ready;
  }

  Future<void> loadHomes() async {
    final int generation = ++_generation;
    homes.clear();
    loading = true;
    error = null;
    _notify();
    try {
      int page = 1;
      int total = 0;
      do {
        final Map<String, dynamic> result = await service.favorites(page: page);
        if (_disposed || generation != _generation) return;
        final List rows = result['items'] is List
            ? result['items'] as List
            : const [];
        total = (result['total'] as num?)?.toInt() ?? rows.length;
        homes.addAll(
          rows
              .whereType<Map>()
              .map((row) => SavedHome.fromJson(Map<String, dynamic>.from(row)))
              .nonNulls,
        );
        page++;
        if (rows.isEmpty) break;
      } while (homes.length < total && page <= 20);
    } catch (failure) {
      if (!_disposed && generation == _generation) {
        error = failure is ApiException
            ? failure.message
            : 'Không thể tải bất động sản đã lưu.';
      }
    } finally {
      if (!_disposed && generation == _generation) {
        loading = false;
        _notify();
      }
    }
  }

  String _photoError(PhotoException failure) => switch (failure.kind) {
    PhotoExceptionKind.denied => 'Bạn chưa cấp quyền truy cập ảnh hoặc camera.',
    PhotoExceptionKind.tooLarge => 'Ảnh quá lớn. Vui lòng chọn ảnh khác.',
    PhotoExceptionKind.invalid => 'Không thể đọc ảnh này.',
    PhotoExceptionKind.failed => 'Không thể chọn ảnh. Vui lòng thử lại.',
  };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    ++_generation;
    super.dispose();
  }
}
