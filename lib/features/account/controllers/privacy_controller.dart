import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/profile.dart';
import '../services/account_service.dart';

class PrivacyController extends ChangeNotifier {
  PrivacyController(this._service, {bool user = true}) {
    _user = user;
  }

  final AccountService _service;
  late final bool _user;
  ContactConsents? _consents;
  MarketingEmail? _marketing;
  bool? _behavior;
  bool _contactLoading = false;
  bool _behaviorLoading = false;
  bool _marketingLoading = false;
  String? _contactError;
  String? _behaviorError;
  String? _marketingError;
  final Set<String> _saving = <String>{};
  String? _message;
  bool _disposed = false;
  int _loadToken = 0;

  ContactConsents? get consents => _consents;
  MarketingEmail? get marketing => _marketing;
  bool? get behavior => _behavior;
  bool get contactLoading => _contactLoading;
  bool get behaviorLoading => _behaviorLoading;
  bool get marketingLoading => _marketingLoading;
  String? get contactError => _contactError;
  String? get behaviorError => _behaviorError;
  String? get marketingError => _marketingError;
  bool get loading => _contactLoading || _behaviorLoading || _marketingLoading;
  bool get user => _user;
  bool isSaving(String key) => _saving.contains(key);

  String? takeMessage() {
    final String? value = _message;
    _message = null;
    return value;
  }

  bool get callGranted =>
      _consents?.phoneVerified == true &&
      (_consents?.purposes.any(_isGrantedCall) ?? false);

  Future<void> load({bool force = false}) async {
    if (!force && loading) return;
    final int token = ++_loadToken;
    _contactLoading = true;
    _contactError = null;
    if (_user) {
      _behaviorLoading = true;
      _marketingLoading = true;
      _behaviorError = null;
      _marketingError = null;
    }
    _notify();
    await Future.wait(<Future<void>>[
      _loadContact(token),
      if (_user) _loadBehavior(token),
      if (_user) _loadMarketing(token),
    ]);
  }

  Future<void> retryContact() async {
    _contactLoading = true;
    _contactError = null;
    _notify();
    await _loadContact(_loadToken);
  }

  Future<void> retryBehavior() async {
    _behaviorLoading = true;
    _behaviorError = null;
    _notify();
    await _loadBehavior(_loadToken);
  }

  Future<void> retryMarketing() async {
    _marketingLoading = true;
    _marketingError = null;
    _notify();
    await _loadMarketing(_loadToken);
  }

  Future<void> _loadContact(int token) async {
    try {
      final ContactConsents value = await _service.contactConsents();
      if (!_current(token)) return;
      _consents = value;
    } on Object catch (exception) {
      if (_current(token)) {
        _contactError = _errorMessage(
          exception,
          'Không thể tải lựa chọn liên hệ. Vui lòng thử lại.',
        );
      }
    } finally {
      if (_current(token)) {
        _contactLoading = false;
        _notify();
      }
    }
  }

  Future<void> _loadBehavior(int token) async {
    try {
      final bool value = await _service.behaviorEnabled();
      if (!_current(token)) return;
      _behavior = value;
    } on Object catch (exception) {
      if (_current(token)) {
        _behaviorError = _errorMessage(
          exception,
          'Không thể tải cá nhân hoá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (_current(token)) {
        _behaviorLoading = false;
        _notify();
      }
    }
  }

  Future<void> _loadMarketing(int token) async {
    try {
      final MarketingEmail value = await _service.marketingEmail();
      if (!_current(token)) return;
      _marketing = value;
    } on Object catch (exception) {
      if (_current(token)) {
        _marketingError = _errorMessage(
          exception,
          'Không thể tải email gợi ý. Vui lòng thử lại.',
        );
      }
    } finally {
      if (_current(token)) {
        _marketingLoading = false;
        _notify();
      }
    }
  }

  Future<void> setCall(bool value) async {
    if (_consents == null || !_consents!.phoneVerified || isSaving('call')) {
      return;
    }
    final ContactConsents old = _consents!;
    _consents = _withCall(old, value);
    _saving.add('call');
    _notify();
    try {
      final ContactConsents response = await _service.setContactConsent(
        'Call',
        value,
      );
      _consents = _withCall(response, value);
    } on Object catch (exception) {
      _consents = old;
      _message = _errorMessage(
        exception,
        'Không thể lưu lựa chọn gọi điện. Vui lòng thử lại.',
      );
    } finally {
      _saving.remove('call');
      _notify();
    }
  }

  Future<void> setBehavior(bool value) async {
    if (_behavior == null || isSaving('behavior') || isSaving('marketing')) {
      return;
    }
    final bool old = _behavior!;
    _behavior = value;
    _saving.add('behavior');
    _notify();
    try {
      await _service.setBehavior(value);
      _behavior = value;
      if (!value && _marketing?.enabled == true) {
        _marketing = MarketingEmail(
          enabled: false,
          behaviorEnabled: false,
          email: _marketing!.email,
        );
      }
    } on Object catch (exception) {
      _behavior = old;
      _message = _errorMessage(
        exception,
        'Không thể lưu cá nhân hoá. Vui lòng thử lại.',
      );
    } finally {
      _saving.remove('behavior');
      _notify();
    }
  }

  Future<void> setMarketing(bool value) async {
    final MarketingEmail? old = _marketing;
    if (old == null || isSaving('marketing') || isSaving('behavior')) return;
    if (value && _behavior == false) {
      await _enableBehaviorAndMarketing(old);
      return;
    }
    _marketing = MarketingEmail(
      enabled: value,
      behaviorEnabled: _behavior ?? old.behaviorEnabled,
      email: old.email,
    );
    _saving.add('marketing');
    _notify();
    try {
      final MarketingEmail response = await _service.setMarketingEmail(value);
      _marketing = _withMarketing(
        response,
        value,
        _behavior ?? true,
        old.email,
      );
    } on Object catch (exception) {
      _marketing = old;
      _message = _errorMessage(
        exception,
        'Không thể lưu email gợi ý. Vui lòng thử lại.',
      );
    } finally {
      _saving.remove('marketing');
      _notify();
    }
  }

  Future<void> _enableBehaviorAndMarketing(MarketingEmail oldMarketing) async {
    final bool oldBehavior = _behavior ?? false;
    bool behaviorEnabled = false;
    _behavior = true;
    _marketing = MarketingEmail(
      enabled: true,
      behaviorEnabled: true,
      email: oldMarketing.email,
    );
    _saving.add('marketing');
    _notify();
    try {
      final bool enabled = await _service.setBehavior(true);
      if (!enabled) {
        throw StateError('Không thể bật cá nhân hoá. Vui lòng thử lại.');
      }
      _behavior = true;
      behaviorEnabled = true;
      final MarketingEmail response = await _service.setMarketingEmail(true);
      _marketing = _withMarketing(response, true, true, oldMarketing.email);
    } on Object catch (exception) {
      _behavior = behaviorEnabled ? true : oldBehavior;
      _marketing = oldMarketing;
      _message = _errorMessage(
        exception,
        'Không thể bật email gợi ý. Vui lòng thử lại.',
      );
    } finally {
      _saving.remove('marketing');
      _notify();
    }
  }

  static bool _isGrantedCall(ContactConsent consent) {
    return consent.purpose.toLowerCase() == 'call' && consent.granted;
  }

  static ContactConsents _withCall(ContactConsents old, bool value) {
    return ContactConsents(
      phoneVerified: old.phoneVerified,
      purposes: old.purposes
          .map(
            (ContactConsent consent) => consent.purpose.toLowerCase() == 'call'
                ? ContactConsent(purpose: consent.purpose, granted: value)
                : consent,
          )
          .toList(growable: false),
      history: old.history,
    );
  }

  static MarketingEmail _withMarketing(
    MarketingEmail response,
    bool enabled,
    bool behaviorEnabled,
    String oldEmail,
  ) {
    return MarketingEmail(
      enabled: enabled,
      behaviorEnabled: behaviorEnabled,
      email: response.email.isEmpty ? oldEmail : response.email,
    );
  }

  static String _errorMessage(Object exception, String fallback) {
    return exception is ApiException ? exception.message : fallback;
  }

  bool _current(int token) => !_disposed && token == _loadToken;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _loadToken++;
    super.dispose();
  }
}
