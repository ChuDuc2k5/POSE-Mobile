import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../models/appointment_slot.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';
import '../utils/appointment_time.dart';

/// Picks a new time for one appointment; the advisor stays the same.
class RescheduleController extends ChangeNotifier {
  RescheduleController(
    this.service,
    this.appointment, {
    DateTime Function()? clock,
  }) {
    final DateTime now = vietnamTime((clock ?? DateTime.now)());
    final DateTime today = DateTime.utc(now.year, now.month, now.day);
    days = List<DateTime>.generate(
      dayCount,
      (int index) => today.add(Duration(days: index)),
      growable: false,
    );
    final DateTime start = vietnamTime(appointment.startsAt);
    final DateTime current = DateTime.utc(start.year, start.month, start.day);
    selectedDay = days.contains(current) ? current : days.first;
  }

  static const int dayCount = 14;

  final AppointmentService service;
  final MyAppointment appointment;
  late final List<DateTime> days;
  late DateTime selectedDay;
  List<AppointmentSlot> slots = const <AppointmentSlot>[];
  AppointmentSlot? selectedSlot;
  bool loading = false;
  bool loadFailed = false;
  bool sending = false;
  bool waking = false;

  /// The reply was lost, so the visit may or may not have moved.
  bool uncertain = false;

  /// The visit itself changed meanwhile, so there is nothing left to pick.
  bool outdated = false;
  String? message;
  int _request = 0;
  bool _disposed = false;

  bool get hasFreeSlot => slots.any((AppointmentSlot slot) => slot.available);

  Future<void> load() => _loadDay();

  Future<void> selectDay(DateTime day) async {
    if (sending || (day == selectedDay && !loadFailed)) return;
    selectedDay = day;
    await _loadDay();
  }

  void selectSlot(AppointmentSlot slot) {
    if (sending || !slot.available) return;
    selectedSlot = slot;
    message = null;
    _notify();
  }

  Future<void> _loadDay({String? notice}) async {
    final int run = ++_request;
    loading = true;
    loadFailed = false;
    waking = false;
    slots = const <AppointmentSlot>[];
    selectedSlot = null;
    message = notice;
    _notify();
    String? failure;
    try {
      final AppointmentSlots result = await service.rescheduleSlots(
        appointment.id,
        selectedDay,
        onWaking: () => _wake(run),
      );
      if (!_valid(run)) return;
      slots = result.slots;
    } on ApiException catch (exception) {
      if (!_valid(run)) return;
      failure = exception.message;
      outdated = _isOutdated(exception);
    } catch (_) {
      if (!_valid(run)) return;
      failure = 'Không thể tải khung giờ. Vui lòng thử lại.';
    }
    loading = false;
    waking = false;
    loadFailed = failure != null;
    message = failure ?? message;
    _notify();
  }

  /// Returns the moved appointment, or null when nothing was confirmed.
  /// Sending the same time again is safe: the server moves the visit once.
  Future<MyAppointment?> confirm() async {
    final AppointmentSlot? slot = selectedSlot;
    if (sending || loading || slot == null) return null;
    final int run = ++_request;
    sending = true;
    waking = false;
    message = null;
    _notify();
    try {
      final MyAppointment moved = await service.reschedule(
        appointment.id,
        start: slot.startIso,
        from: appointment.startsAt,
        onWaking: () => _wake(run),
      );
      uncertain = false;
      return moved;
    } on ApiException catch (exception) {
      if (!_valid(run)) return null;
      if (exception.isNetworkFailure ||
          exception.kind == ApiFailureKind.malformed) {
        uncertain = true;
      }
      if (_isOutdated(exception)) {
        outdated = true;
        message = exception.message;
      } else if (_slotIsGone(exception)) {
        sending = false;
        await _loadDay(notice: exception.message);
      } else {
        message = exception.message;
      }
      return null;
    } catch (_) {
      if (!_valid(run)) return null;
      uncertain = true;
      message = 'Không thể đổi lịch hẹn. Vui lòng thử lại.';
      return null;
    } finally {
      sending = false;
      waking = false;
      _notify();
    }
  }

  static bool _slotIsGone(ApiException exception) => const <String>{
    'APPOINTMENT_OVERLAP',
    'TIME_WINDOW_INVALID',
  }.contains(exception.code);

  static bool _isOutdated(ApiException exception) => const <String>{
    'NOT_FOUND',
    'NOT_RESCHEDULABLE',
    'APPOINTMENT_CHANGED',
  }.contains(exception.code);

  void _wake(int run) {
    if (!_valid(run)) return;
    waking = true;
    _notify();
  }

  bool _valid(int run) => !_disposed && run == _request;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
