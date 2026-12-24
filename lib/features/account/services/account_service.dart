import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/wake_up_retry.dart';
import '../models/profile.dart';

class AvatarPick {
  const AvatarPick({
    required this.bytes,
    this.filename = 'avatar.jpg',
    this.contentType = 'image/jpeg',
  });
  final Uint8List bytes;
  final String filename;
  final String contentType;
}

abstract interface class AvatarPicker {
  bool get hasCamera;
  Future<AvatarPick?> camera();
  Future<AvatarPick?> gallery();
  Future<AvatarPick?> retrieveLostData();
}

class ImagePickerAvatarPicker implements AvatarPicker {
  ImagePickerAvatarPicker([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();
  final ImagePicker _picker;
  @override
  bool get hasCamera => _picker.supportsImageSource(ImageSource.camera);
  @override
  Future<AvatarPick?> camera() => _pick(ImageSource.camera);
  @override
  Future<AvatarPick?> gallery() => _pick(ImageSource.gallery);
  @override
  Future<AvatarPick?> retrieveLostData() async {
    final LostDataResponse lost = await _picker.retrieveLostData();
    if (lost.isEmpty || lost.file == null) return null;
    return _fromFile(lost.file!);
  }

  Future<AvatarPick?> _pick(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      preferredCameraDevice: source == ImageSource.camera
          ? CameraDevice.front
          : CameraDevice.rear,
    );
    return file == null ? null : _fromFile(file);
  }

  Future<AvatarPick> _fromFile(XFile file) async {
    final String name = file.name.isEmpty ? 'avatar.jpg' : file.name;
    return AvatarPick(
      bytes: await file.readAsBytes(),
      filename: name,
      contentType: _contentType(name),
    );
  }

  String _contentType(String name) {
    final String lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }
}

class AccountService {
  const AccountService(this.client);
  final ApiClient client;

  Future<ProfileResult> profile({bool retryUnavailable = true}) async {
    final response = retryUnavailable
        ? await withWakeUp(() => client.get('/account/profile'))
        : await client.get('/account/profile');
    return ProfileResult.fromJson(response);
  }

  Future<ProfileResult> updateProfile({
    required String name,
    required String phone,
    required bool notificationsEnabled,
    required int version,
  }) async {
    final response = await client.patch(
      '/account/profile',
      body: <String, dynamic>{
        'name': name,
        'phone': phone,
        'notificationsEnabled': notificationsEnabled,
        'version': version,
      },
    );
    return ProfileResult.fromJson(response);
  }

  Future<ProfileResult> uploadAvatar({
    required Uint8List bytes,
    required int version,
    String filename = 'avatar.png',
    String contentType = 'image/png',
    CancelToken? cancelToken,
  }) async {
    final response = await client.upload(
      '/account/avatar',
      fields: <String, String>{'version': version.toString()},
      fileField: 'file',
      bytes: bytes,
      filename: filename,
      contentType: contentType,
      cancelToken: cancelToken,
    );
    return ProfileResult.fromJson(response);
  }

  Future<String> sendPhoneCode() async {
    final response = await client.post('/account/phone/send');
    return response['message'] is String ? response['message'] as String : '';
  }

  Future<PhoneVerified> verifyPhone(String code) async {
    final response = await client.post(
      '/account/phone/verify',
      body: <String, dynamic>{'token': code},
    );
    return PhoneVerified.fromJson(response);
  }

  Future<ContactConsents> contactConsents() async {
    final response = await withWakeUp(
      () => client.get('/account/contact-consents'),
    );
    return ContactConsents.fromJson(response);
  }

  Future<ContactConsents> setContactConsent(
    String purpose,
    bool granted,
  ) async {
    final response = await client.post(
      '/account/contact-consents',
      body: <String, dynamic>{'purpose': purpose, 'granted': granted},
    );
    return ContactConsents.fromJson(response);
  }

  /// Accounts made with Google or Facebook have no password to ask for.
  Future<bool> deletionNeedsPassword() async {
    final response = await withWakeUp(() => client.get('/account/deletion'));
    return response['requiresPassword'] != false;
  }

  Future<void> deleteAccount({String? password}) async {
    await client.post(
      '/account/deletion',
      body: <String, dynamic>{'confirm': true, 'password': ?password},
    );
  }

  Future<bool> behaviorEnabled() async {
    final response = await withWakeUp(
      () => client.get('/account/lead-behavior'),
    );
    return response['enabled'] == true;
  }

  Future<bool> setBehavior(bool enabled) async {
    final response = await client.put(
      '/account/lead-behavior',
      body: <String, dynamic>{'enabled': enabled},
    );
    return response['enabled'] == true;
  }

  Future<MarketingEmail> marketingEmail() async {
    final response = await withWakeUp(
      () => client.get('/account/marketing-email'),
    );
    return MarketingEmail.fromJson(response);
  }

  Future<MarketingEmail> setMarketingEmail(bool enabled) async {
    final response = await client.put(
      '/account/marketing-email',
      body: <String, dynamic>{'enabled': enabled},
    );
    return MarketingEmail.fromJson(response);
  }
}
