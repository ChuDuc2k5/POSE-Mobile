class AppointmentSlot {
  const AppointmentSlot({
    required this.start,
    required this.end,
    required this.startIso,
    required this.endIso,
    required this.available,
  });

  final DateTime start;
  final DateTime end;
  final String startIso;
  final String endIso;
  final bool available;

  factory AppointmentSlot.fromJson(Map<String, dynamic> json) {
    final String startIso = _string(json['start']);
    final String endIso = _string(json['end']);
    return AppointmentSlot(
      start:
          DateTime.tryParse(startIso) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      end:
          DateTime.tryParse(endIso) ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      startIso: startIso,
      endIso: endIso,
      available: json['available'] == true,
    );
  }

  DateTime get vietnamStart => start.toUtc().add(const Duration(hours: 7));

  DateTime get vietnamEnd => end.toUtc().add(const Duration(hours: 7));

  static String _string(Object? value) => value is String ? value : '';
}

class SalesAgent {
  const SalesAgent({
    required this.id,
    required this.name,
    required this.reason,
    required this.recommended,
  });

  final String id;
  final String name;
  final String reason;
  final bool recommended;

  factory SalesAgent.fromJson(Map<String, dynamic> json) {
    return SalesAgent(
      id: _string(json['id']),
      name: _string(json['name']),
      reason: _string(json['reason']),
      recommended: json['recommended'] == true,
    );
  }

  String get initials {
    final List<String> words = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((String word) => word.isNotEmpty)
        .toList(growable: false);
    if (words.isEmpty) {
      return '?';
    }
    if (words.length == 1) {
      return words.first.substring(0, 1).toUpperCase();
    }
    return '${words.first.substring(0, 1)}${words.last.substring(0, 1)}'
        .toUpperCase();
  }

  static String _string(Object? value) => value is String ? value : '';
}

class AppointmentSlots {
  const AppointmentSlots({
    required this.date,
    required this.slots,
    required this.sales,
  });

  final DateTime date;
  final List<AppointmentSlot> slots;
  final List<SalesAgent> sales;

  factory AppointmentSlots.fromJson(Map<String, dynamic> json) {
    final String dateValue = json['date'] is String
        ? json['date'] as String
        : '';
    final DateTime parsedDate =
        DateTime.tryParse(dateValue) ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
    return AppointmentSlots(
      date: parsedDate,
      slots: _list(json['slots'], AppointmentSlot.fromJson),
      sales: _list(json['sales'], SalesAgent.fromJson),
    );
  }

  static List<T> _list<T>(
    Object? value,
    T Function(Map<String, dynamic>) parse,
  ) {
    return value is List
        ? value
              .whereType<Map>()
              .map((Map item) => parse(Map<String, dynamic>.from(item)))
              .toList(growable: false)
        : <T>[];
  }
}
