part of 'chat_controller.dart';

enum PhotoSourceChoice { camera, gallery }

extension ChatControllerPhotos on ChatController {
  Future<void> addFromCamera() {
    return _readPickedPhotos(() async {
      final Uint8List? bytes = await photoPicker.camera();
      return bytes == null ? <Uint8List>[] : <Uint8List>[bytes];
    });
  }

  Future<void> addFromGallery() {
    return _readPickedPhotos(() => photoPicker.gallery(3 - photos.length));
  }

  /// Photos of a picker that Android closed together with the app. Nobody asked
  /// for them just now, so nothing is shown unless there really are some.
  Future<void> recoverLostPhotos() async {
    final int generation = ++_photoPreparationGeneration;
    List<Uint8List> bytes = const <Uint8List>[];
    try {
      bytes = await photoPicker.retrieveLostData();
    } catch (_) {
      return;
    }
    if (bytes.isEmpty || !_isPhotoCurrent(generation)) return;
    await _readPickedPhotos(() async => bytes);
  }

  Future<void> _readPickedPhotos(
    Future<List<Uint8List>> Function() pick,
  ) async {
    if (!canAddPhoto) return;
    final int generation = ++_photoPreparationGeneration;
    _preparingPhotos = true;
    _notify();
    try {
      final List<Uint8List> bytes = await pick();
      if (!_isPhotoCurrent(generation)) return;
      if (bytes.isEmpty) {
        _preparingPhotos = false;
        _notify();
        return;
      }
      await _addRawPhotos(bytes, generation);
    } on PhotoException catch (exception) {
      if (!_isPhotoCurrent(generation)) return;
      _showPhotoException(exception, 1);
    } catch (_) {
      if (!_isPhotoCurrent(generation)) return;
      _showPhotoFailure();
    }
  }

  Future<void> replacePhoto(
    String messageId,
    int number,
    PhotoSourceChoice choice,
  ) async {
    if (_disposed || _busy || _preparingPhotos) return;
    final ChatMessage? answer = _findMessage(messageId);
    if (answer == null) return;
    final List<ChatPhoto> original = photosFor(answer);
    if (original.isEmpty || number < 1 || number > original.length) return;
    final int generation = ++_photoPreparationGeneration;
    _preparingPhotos = true;
    _notify();
    try {
      final Uint8List? bytes = choice == PhotoSourceChoice.camera
          ? await photoPicker.camera()
          : (await photoPicker.gallery(1)).firstOrNull;
      if (!_isPhotoCurrent(generation)) return;
      if (bytes == null) {
        _preparingPhotos = false;
        _notify();
        return;
      }
      final ChatPhoto prepared = await photoPreparer.preparePhoto(bytes);
      if (!_isPhotoCurrent(generation)) return;
      final List<ChatPhoto> next = <ChatPhoto>[...original];
      next[number - 1] = prepared;
      _photos = next;
      _restoredText = _findMessage(answer.photosOf)?.text ?? '';
      _photoNotice = null;
      _badPhoto = null;
      _preparingPhotos = false;
      _notify();
    } on PhotoException catch (exception) {
      if (!_isPhotoCurrent(generation)) return;
      _showPhotoException(exception, number);
    } catch (_) {
      if (!_isPhotoCurrent(generation)) return;
      _showPhotoFailure();
    }
  }

  void removePhoto(int index) {
    if (index < 0 || index >= _photos.length) return;
    final int removedNumber = index + 1;
    _photos = <ChatPhoto>[..._photos]..removeAt(index);
    _photoNotice = null;
    if (_badPhoto == removedNumber) {
      _badPhoto = null;
    } else if (_badPhoto != null && _badPhoto! > removedNumber) {
      _badPhoto = _badPhoto! - 1;
    }
    _notify();
  }

  void clearPhotoNotice() {
    if (_photoNotice == null) return;
    _photoNotice = null;
    _notify();
  }

  String? takeRestoredText() {
    final String? value = _restoredText;
    _restoredText = null;
    return value;
  }

  void requestComposerFocus() {
    _composerFocusRequest++;
    _notify();
  }

  List<ChatPhoto> photosFor(ChatMessage answer) {
    final String? userId = answer.photosOf;
    if (userId == null) return const <ChatPhoto>[];
    return _findMessage(userId)?.photos ?? const <ChatPhoto>[];
  }

  ChatPhoto? photoFor(ChatMessage answer, int number) {
    final List<ChatPhoto> available = photosFor(answer);
    return number > 0 && number <= available.length
        ? available[number - 1]
        : null;
  }

  Future<void> _addRawPhotos(List<Uint8List> raw, int generation) async {
    final int available = 3 - _photos.length;
    final int trayCount = _photos.length;
    final bool tooMany = raw.length > available;
    final List<Uint8List> selected = raw.take(available).toList();
    final List<ChatPhoto> prepared = <ChatPhoto>[];
    String? failureNotice;
    _photoNotice = null;
    for (int index = 0; index < selected.length; index++) {
      if (!_isPhotoCurrent(generation)) return;
      try {
        prepared.add(await photoPreparer.preparePhoto(selected[index]));
      } on PhotoException catch (exception) {
        failureNotice ??= _photoExceptionNotice(
          exception,
          trayCount + index + 1,
        );
      } catch (_) {
        failureNotice ??= 'Chưa thể mở ảnh. Bạn thử lại nhé.';
      }
    }
    if (!_isPhotoCurrent(generation)) return;
    _photos = <ChatPhoto>[..._photos, ...prepared];
    _preparingPhotos = false;
    _photoNotice =
        failureNotice ??
        (tooMany ? 'Chỉ gửi được tối đa 3 ảnh mỗi lần.' : null);
    _notify();
  }

  void _showPhotoException(PhotoException exception, int number) {
    _preparingPhotos = false;
    _badPhoto = null;
    _photoNotice = _photoExceptionNotice(exception, number);
    _notify();
  }

  String _photoExceptionNotice(PhotoException exception, int number) {
    switch (exception.kind) {
      case PhotoExceptionKind.invalid:
        return 'Ảnh $number không hợp lệ. Hãy gửi ảnh JPG, PNG hoặc WebP.';
      case PhotoExceptionKind.tooLarge:
        return 'Mỗi ảnh tối đa 5 MB.';
      case PhotoExceptionKind.denied:
        return 'Ứng dụng chưa được phép dùng máy ảnh hoặc thư viện ảnh. Bạn bật quyền trong Cài đặt nhé.';
      case PhotoExceptionKind.failed:
        return 'Chưa thể mở ảnh. Bạn thử lại nhé.';
    }
  }

  void _showPhotoFailure() {
    _preparingPhotos = false;
    _badPhoto = null;
    _photoNotice = 'Chưa thể mở ảnh. Bạn thử lại nhé.';
    _notify();
  }

  bool _isPhotoCurrent(int generation) =>
      !_disposed && generation == _photoPreparationGeneration;

  ChatMessage? _findMessage(String? id) {
    if (id == null) return null;
    return _messages.where((ChatMessage item) => item.id == id).firstOrNull;
  }
}
