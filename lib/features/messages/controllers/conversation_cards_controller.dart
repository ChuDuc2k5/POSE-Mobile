import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../appointment/models/my_appointment.dart';
import '../../appointment/services/appointment_service.dart';
import '../../property/models/property_detail.dart';
import '../../property/services/property_service.dart';

class ConversationCardsController extends ChangeNotifier {
  ConversationCardsController(this.properties, this.appointments);

  final PropertyService properties;
  final AppointmentService appointments;
  final Map<String, PropertyDetail?> homes = <String, PropertyDetail?>{};
  final Map<String, MyAppointment?> visits = <String, MyAppointment?>{};
  final Set<String> _loadingHomes = <String>{};
  final Set<String> _loadingVisits = <String>{};
  bool _disposed = false;
  String imageUrl(String id) => properties.imageUrl(id);

  void home(String id) {
    if (homes.containsKey(id) || !_loadingHomes.add(id)) return;
    unawaited(_home(id));
  }

  Future<void> _home(String id) async {
    PropertyDetail? detail;
    try {
      detail = await properties.detail(id);
      if (detail.item.id != id || detail.item.name.trim().isEmpty) {
        detail = null;
      }
    } catch (_) {}
    if (_disposed) return;
    homes[id] = detail;
    _loadingHomes.remove(id);
    notifyListeners();
  }

  void visit(String id) {
    if (visits.containsKey(id) || !_loadingVisits.add(id)) return;
    unawaited(_visit(id));
  }

  Future<void> _visit(String id) async {
    MyAppointment? detail;
    try {
      detail = await appointments.detail(id);
    } catch (_) {}
    if (_disposed) return;
    visits[id] = detail;
    _loadingVisits.remove(id);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
