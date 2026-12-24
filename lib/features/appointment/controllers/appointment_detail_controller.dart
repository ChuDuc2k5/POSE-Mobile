import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../property/models/property_detail.dart';
import '../../property/services/property_service.dart';
import '../models/my_appointment.dart';
import '../services/appointment_service.dart';

/// What the customer did to the visit, told to the list when going back.
enum AppointmentChange { cancelled, moved }

class AppointmentDetailController extends ChangeNotifier {
  AppointmentDetailController(
    this.service,
    this.properties, {
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final AppointmentService service;
  final PropertyService properties;
  final DateTime Function() clock;
  MyAppointment? appointment;
  PropertyDetail? home;
  String? error;
  bool loading = false;
  bool notFound = false;
  bool cancelling = false;
  bool cancellationUncertain = false;
  AppointmentChange? change;
  int _request = 0;
  bool _disposed = false;

  String? get imageUrl => appointment?.thumbnailId == null
      ? null
      : properties.imageUrl(appointment!.thumbnailId!);

  bool get canCancel =>
      !cancelling &&
      !cancellationUncertain &&
      (appointment?.canCancel(clock().toUtc()) ?? false);

  Future<void> load(String id) async {
    final int run = ++_request;
    loading = true;
    error = null;
    notFound = false;
    _notify();
    try {
      final MyAppointment value = await service.detail(id);
      if (!_valid(run)) return;
      if (appointment?.propertyId != value.propertyId) home = null;
      appointment = value;
      cancellationUncertain = false;
      loading = false;
      _notify();
      if (value.propertyId != null) {
        unawaited(_loadHome(value.propertyId!, run));
      }
    } on ApiException catch (failure) {
      if (_valid(run)) {
        loading = false;
        notFound = failure.status == 404 || failure.code == 'NOT_FOUND';
        error = notFound ? null : failure.message;
        if (notFound) appointment = null;
        _notify();
      }
    } catch (_) {
      if (_valid(run)) {
        loading = false;
        error = 'Không thể tải lịch hẹn. Vui lòng thử lại.';
        _notify();
      }
    }
  }

  /// The customer may move a visit whenever they may still cancel it.
  bool get canReschedule => canCancel;

  void markMoved(MyAppointment value) {
    appointment = value;
    change = AppointmentChange.moved;
    _notify();
  }

  void markReviewed(MyAppointment value) {
    appointment = value;
    _notify();
  }

  Future<void> _loadHome(String propertyId, int run) async {
    try {
      final PropertyDetail result = await properties.detail(propertyId);
      if (_valid(run) && appointment?.propertyId == propertyId) {
        home = result;
        _notify();
      }
    } catch (_) {
      // The home may have been removed. Appointment details still load.
    }
  }

  Future<ApiException?> cancel(String reason) async {
    final MyAppointment? value = appointment;
    if (value == null || !canCancel) return null;
    cancelling = true;
    _notify();
    try {
      await service.cancel(value.id, reason: reason);
      if (_disposed) return null;
      _markCancelled(value, reason);
      return null;
    } on ApiException catch (failure) {
      if (_disposed) return failure;
      if (failure.status == 404 || failure.code == 'NOT_FOUND') {
        await load(value.id);
      } else if (failure.isNetworkFailure) {
        cancellationUncertain = true;
        await load(value.id);
        if (appointment?.status == AppointmentStatus.cancelled) {
          change = AppointmentChange.cancelled;
          return null;
        }
      }
      return failure;
    } catch (_) {
      if (_disposed) return null;
      cancellationUncertain = true;
      await load(value.id);
      if (appointment?.status == AppointmentStatus.cancelled) {
        change = AppointmentChange.cancelled;
        return null;
      }
      return const ApiException(
        kind: ApiFailureKind.network,
        message: 'Không thể kết nối. Vui lòng thử lại.',
      );
    } finally {
      if (!_disposed) {
        cancelling = false;
        _notify();
      }
    }
  }

  void _markCancelled(MyAppointment value, String reason) {
    appointment = MyAppointment(
      id: value.id,
      startsAt: value.startsAt,
      endsAt: value.endsAt,
      status: AppointmentStatus.cancelled,
      advisorName: value.advisorName,
      propertyId: value.propertyId,
      propertyName: value.propertyName,
      thumbnailId: value.thumbnailId,
      notes: value.notes,
      cancelReason: reason,
    );
    change = AppointmentChange.cancelled;
    _notify();
  }

  bool _valid(int run) => !_disposed && run == _request;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    super.dispose();
  }
}
