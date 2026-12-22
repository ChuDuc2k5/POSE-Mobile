// ignore_for_file: prefer_initializing_formals

import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/appointment_slot.dart';
import '../services/appointment_service.dart';

enum AppointmentStatus { idle, loading, loaded, error, sending, success }

class AppointmentController extends ChangeNotifier {
  AppointmentController(
    this.service, {
    String? propertyId,
    DateTime Function()? clock,
    DateTime Function()? now,
    String Function()? requestKeyFactory,
  }) : _propertyId = propertyId,
       _clock = clock ?? now ?? DateTime.now,
       _requestKeyFactory = requestKeyFactory ?? _uuidV4 {
    days = _nextDays(_clock());
    selectedDay = days.first;
  }

  final AppointmentService service;
  final DateTime Function() _clock;
  final String Function() _requestKeyFactory;

  AppointmentStatus status = AppointmentStatus.idle;
  late List<DateTime> days;
  late DateTime selectedDay;
  List<AppointmentSlot> slots = const <AppointmentSlot>[];
  List<SalesAgent> sales = const <SalesAgent>[];
  AppointmentSlot? selectedSlot;
  SalesAgent? selectedSales;
  String? errorMessage;
  bool waking = false;
  bool salesLoading = false;
  bool salesFailed = false;
  DateTime? bookedDay;
  AppointmentSlot? bookedSlot;
  String? bookedSalesName;

  String? _propertyId;
  String? _requestKey;
  int _request = 0;
  bool _disposed = false;

  bool get isLoading => status == AppointmentStatus.loading;
  bool get isSending => status == AppointmentStatus.sending;
  bool get isSuccess => status == AppointmentStatus.success;
  bool get hasFreeSlot => slots.any((AppointmentSlot slot) => slot.available);
  String? get requestKey => _requestKey;

  Future<void> load([String? propertyId]) async {
    final String? id = propertyId ?? _propertyId;
    if (id != null) {
      _propertyId = id;
    }
    if (_propertyId == null || _propertyId!.isEmpty) {
      status = AppointmentStatus.error;
      errorMessage = 'Không thể tải lịch đặt hẹn.';
      _notify();
      return;
    }
    days = _nextDays(_clock());
    selectedDay = days.first;
    await _loadDay(selectedDay);
  }

  Future<void> selectDay(DateTime day) async {
    if (isSending || !days.any((DateTime value) => _sameDay(value, day))) {
      return;
    }
    selectedDay = _dateOnly(day);
    selectedSlot = null;
    selectedSales = null;
    sales = const <SalesAgent>[];
    _requestKey = null;
    await _loadDay(selectedDay);
  }

  Future<void> selectSlot(AppointmentSlot slot) async {
    if (isSending || !slot.available || selectedSlot == slot) {
      return;
    }
    selectedSlot = slot;
    _requestKey = null;
    await _loadSales(slot);
  }

  Future<void> _loadSales(AppointmentSlot slot) async {
    selectedSales = null;
    errorMessage = null;
    salesFailed = false;
    sales = const <SalesAgent>[];
    salesLoading = true;
    final int request = ++_request;
    _notify();
    try {
      final AppointmentSlots result = await service.slots(
        _propertyId!,
        selectedDay,
        start: slot.startIso,
        onWaking: () {
          if (_isCurrent(request)) {
            waking = true;
            _notify();
          }
        },
      );
      if (!_isCurrent(request)) {
        return;
      }
      sales = result.sales;
      salesLoading = false;
      waking = false;
      status = AppointmentStatus.loaded;
      _notify();
    } on ApiException catch (exception) {
      if (!_isCurrent(request)) {
        return;
      }
      salesLoading = false;
      salesFailed = true;
      waking = false;
      errorMessage = exception.message;
      status = AppointmentStatus.loaded;
      _notify();
    } catch (_) {
      if (!_isCurrent(request)) {
        return;
      }
      salesLoading = false;
      salesFailed = true;
      waking = false;
      errorMessage = 'Không thể tải chuyên viên. Vui lòng thử lại.';
      status = AppointmentStatus.loaded;
      _notify();
    }
  }

  void selectSales(SalesAgent? agent) {
    if (isSending || selectedSales == agent) {
      return;
    }
    selectedSales = agent;
    _requestKey = null;
    _notify();
  }

  Future<void> retry() async {
    if (isSending) {
      return;
    }
    if (selectedSlot != null && salesFailed) {
      await _loadSales(selectedSlot!);
      return;
    }
    await _loadDay(selectedDay);
  }

  Future<bool> confirm({required String phone, String note = ''}) async {
    if (isSending || selectedSlot == null || !selectedSlot!.available) {
      return false;
    }
    final String? normalizedPhone = normalizeVietnamesePhone(phone);
    if (normalizedPhone == null) {
      errorMessage = 'Vui lòng nhập số điện thoại hợp lệ.';
      _notify();
      return false;
    }
    final String? propertyId = _propertyId;
    final AppointmentSlot? slot = selectedSlot;
    if (propertyId == null || slot == null) {
      return false;
    }
    final String key = _requestKey ??= _requestKeyFactory();
    final Map<String, dynamic> body = <String, dynamic>{
      'property_id': propertyId,
      'start': slot.startIso,
      'end': slot.endIso,
      'request_key': key,
      'phone': normalizedPhone,
      if (note.trim().isNotEmpty)
        'note': note.trim().substring(0, min(note.trim().length, 500)),
      if (selectedSales != null) 'sales_id': selectedSales!.id,
    };
    final int request = ++_request;
    status = AppointmentStatus.sending;
    salesLoading = false;
    salesFailed = false;
    errorMessage = null;
    waking = false;
    _notify();
    try {
      final String? salesName = await service.createBooking(
        body,
        onWaking: () {
          if (_isCurrent(request)) {
            waking = true;
            _notify();
          }
        },
      );
      if (!_isCurrent(request)) {
        return false;
      }
      bookedDay = selectedDay;
      bookedSlot = slot;
      bookedSalesName = salesName ?? selectedSales?.name;
      status = AppointmentStatus.success;
      waking = false;
      _notify();
      return true;
    } on ApiException catch (exception) {
      if (!_isCurrent(request)) {
        return false;
      }
      waking = false;
      if (_choiceIsGone(exception)) {
        final DateTime day = selectedDay;
        selectedSlot = null;
        selectedSales = null;
        sales = const <SalesAgent>[];
        _requestKey = null;
        status = AppointmentStatus.loading;
        _notify();
        await _loadDay(day, message: exception.message);
      } else {
        status = AppointmentStatus.loaded;
        errorMessage = exception.message;
        _notify();
      }
      return false;
    } catch (_) {
      if (_isCurrent(request)) {
        status = AppointmentStatus.loaded;
        waking = false;
        errorMessage = 'Không thể gửi yêu cầu. Vui lòng thử lại.';
        _notify();
      }
      return false;
    }
  }

  Future<void> _loadDay(DateTime day, {String? message}) async {
    final int request = ++_request;
    status = AppointmentStatus.loading;
    slots = const <AppointmentSlot>[];
    sales = const <SalesAgent>[];
    salesLoading = false;
    salesFailed = false;
    errorMessage = message;
    waking = false;
    _notify();
    try {
      final AppointmentSlots result = await service.slots(
        _propertyId!,
        day,
        onWaking: () {
          if (_isCurrent(request)) {
            waking = true;
            _notify();
          }
        },
      );
      if (!_isCurrent(request)) {
        return;
      }
      slots = result.slots;
      sales = result.sales;
      status = AppointmentStatus.loaded;
      waking = false;
      _notify();
    } on ApiException catch (exception) {
      if (!_isCurrent(request)) {
        return;
      }
      status = AppointmentStatus.error;
      errorMessage = exception.message;
      waking = false;
      _notify();
    } catch (_) {
      if (!_isCurrent(request)) {
        return;
      }
      status = AppointmentStatus.error;
      errorMessage = 'Không thể tải lịch đặt hẹn. Vui lòng thử lại.';
      waking = false;
      _notify();
    }
  }

  /// Other refusals, such as a phone number that needs checking, are about the
  /// contact details, so the chosen day and time stay as they are.
  static bool _choiceIsGone(ApiException exception) {
    return const <String>{
      'APPOINTMENT_OVERLAP',
      'SALES_NOT_AVAILABLE',
      'TIME_WINDOW_INVALID',
    }.contains(exception.code);
  }

  bool _isCurrent(int request) => !_disposed && request == _request;

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static List<DateTime> _nextDays(DateTime now) {
    final DateTime vietnamNow = now.toUtc().add(const Duration(hours: 7));
    final DateTime first = DateTime.utc(
      vietnamNow.year,
      vietnamNow.month,
      vietnamNow.day,
    );
    return List<DateTime>.generate(
      7,
      (int index) => first.add(Duration(days: index)),
      growable: false,
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

String? normalizeVietnamesePhone(String value) {
  final String compact = value.replaceAll(RegExp(r'[\s().-]'), '');
  final String local = compact.replaceFirst(RegExp(r'^\+?84(?=\d{9}$)'), '0');
  if (RegExp(r'^0(3|5|7|8|9)\d{8}$').hasMatch(local)) {
    return local;
  }
  return null;
}

String _uuidV4() {
  final Random random = Random.secure();
  final List<int> bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final String hex = bytes
      .map((int value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}
