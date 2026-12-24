import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'photo_preparer.dart';

export 'photo_preparer.dart' show PhotoException, PhotoExceptionKind;

abstract interface class PhotoPicker {
  bool get hasCamera;
  Future<Uint8List?> camera();
  Future<List<Uint8List>> gallery(int limit);
  Future<List<Uint8List>> retrieveLostData();
}

class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  bool get hasCamera => _picker.supportsImageSource(ImageSource.camera);

  @override
  Future<Uint8List?> camera() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return file == null ? null : await file.readAsBytes();
    } on PlatformException catch (exception) {
      throw _permissionException(exception);
    }
  }

  @override
  Future<List<Uint8List>> gallery(int limit) async {
    try {
      if (limit <= 1) {
        final XFile? file = await _picker.pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 85,
        );
        return file == null
            ? <Uint8List>[]
            : <Uint8List>[await file.readAsBytes()];
      }
      final List<XFile> files = await _picker.pickMultiImage(
        limit: limit,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      return await Future.wait(files.map((XFile file) => file.readAsBytes()));
    } on PlatformException catch (exception) {
      throw _permissionException(exception);
    }
  }

  @override
  Future<List<Uint8List>> retrieveLostData() async {
    try {
      final LostDataResponse result = await _picker.retrieveLostData();
      if (result.isEmpty) return <Uint8List>[];
      if (result.files != null) {
        return await Future.wait(
          result.files!.map((XFile file) => file.readAsBytes()),
        );
      }
      if (result.file != null) {
        return <Uint8List>[await result.file!.readAsBytes()];
      }
      return <Uint8List>[];
    } on PlatformException catch (exception) {
      throw _permissionException(exception);
    }
  }

  PhotoException _permissionException(PlatformException exception) {
    const Set<String> deniedCodes = <String>{
      'camera_access_denied',
      'camera_access_denied_without_prompt',
      'camera_access_restricted',
      'photo_access_denied',
      'photo_access_denied_without_prompt',
      'photo_access_restricted',
    };
    if (deniedCodes.contains(exception.code)) {
      return const PhotoException(PhotoExceptionKind.denied);
    }
    return const PhotoException(PhotoExceptionKind.failed);
  }
}
