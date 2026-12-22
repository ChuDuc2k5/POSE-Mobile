enum PropertyType { apartment, house, land, villa, office, shop, unknown }

enum TransactionType { sale, rent, unknown }

enum Availability { available, reserved, sold, unavailable, unknown }

PropertyType propertyTypeFromJson(Object? value) {
  return switch (value) {
    'Apartment' => PropertyType.apartment,
    'House' => PropertyType.house,
    'Land' => PropertyType.land,
    'Villa' => PropertyType.villa,
    'Office' => PropertyType.office,
    'Shop' => PropertyType.shop,
    _ => PropertyType.unknown,
  };
}

TransactionType transactionTypeFromJson(Object? value) {
  return switch (value) {
    'Sale' => TransactionType.sale,
    'Rent' => TransactionType.rent,
    _ => TransactionType.unknown,
  };
}

Availability availabilityFromJson(Object? value) {
  return switch (value) {
    'Available' => Availability.available,
    'Reserved' => Availability.reserved,
    'Sold' => Availability.sold,
    'Unavailable' => Availability.unavailable,
    _ => Availability.unknown,
  };
}

class Property {
  const Property({
    required this.id,
    required this.code,
    required this.name,
    required this.location,
    required this.description,
    required this.propertyType,
    required this.area,
    required this.bedrooms,
    required this.price,
    required this.currency,
    required this.availability,
    required this.transactionType,
    required this.pricePeriod,
    required this.projectId,
    required this.projectName,
    required this.subdivisionName,
    required this.amenities,
    required this.coverId,
    required this.updatedAt,
    required this.bathrooms,
    required this.direction,
  });

  final String id;
  final String code;
  final String name;
  final String location;
  final String description;
  final PropertyType propertyType;
  final double? area;
  final int? bedrooms;
  final double? price;
  final String currency;
  final Availability availability;
  final TransactionType transactionType;
  final String pricePeriod;
  final String? projectId;
  final String? projectName;
  final String? subdivisionName;
  final String amenities;
  final String? coverId;
  final DateTime? updatedAt;
  final int? bathrooms;
  final String? direction;

  factory Property.fromJson(Map<String, dynamic> json) {
    return Property(
      id: _string(json['id']),
      code: _string(json['code']),
      name: _string(json['name']),
      location: _string(json['location']),
      description: _string(json['description']),
      propertyType: propertyTypeFromJson(json['property_type']),
      area: _number(json['area']),
      bedrooms: _integer(json['bedrooms']),
      price: _number(json['price']),
      currency: _string(json['currency'], fallback: 'VND'),
      availability: availabilityFromJson(json['availability']),
      transactionType: transactionTypeFromJson(json['transaction_type']),
      pricePeriod: _string(json['price_period'], fallback: 'Total'),
      projectId: _nullableString(json['project_id']),
      projectName: _nullableString(json['project_name']),
      subdivisionName: _nullableString(json['subdivision_name']),
      amenities: _string(json['amenities']),
      coverId: _nullableString(json['cover_id']),
      updatedAt: _date(json['updated_at']),
      bathrooms: _integer(json['bathrooms']),
      direction: _nullableString(json['direction']),
    );
  }

  static String _string(Object? value, {String fallback = ''}) {
    return value is String ? value : fallback;
  }

  static String? _nullableString(Object? value) {
    return value is String && value.isNotEmpty ? value : null;
  }

  static double? _number(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    return value is String ? double.tryParse(value) : null;
  }

  static int? _integer(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return value is String ? int.tryParse(value) : null;
  }

  static DateTime? _date(Object? value) {
    return value is String ? DateTime.tryParse(value) : null;
  }
}

String propertyTypeLabel(PropertyType type) {
  return switch (type) {
    PropertyType.apartment => 'Căn hộ',
    PropertyType.house => 'Nhà phố',
    PropertyType.land => 'Đất nền',
    PropertyType.villa => 'Biệt thự',
    PropertyType.office => 'Văn phòng',
    PropertyType.shop => 'Shophouse',
    PropertyType.unknown => 'Bất động sản',
  };
}

String transactionTypeLabel(TransactionType type) {
  return switch (type) {
    TransactionType.sale => 'Mua bán',
    TransactionType.rent => 'Cho thuê',
    TransactionType.unknown => 'Bất động sản',
  };
}

String availabilityLabel(
  Availability availability,
  TransactionType transaction,
) {
  if (transaction == TransactionType.sale) {
    return switch (availability) {
      Availability.available => 'Đang mở bán',
      Availability.reserved => 'Đã giữ chỗ',
      Availability.sold => 'Đã bán',
      Availability.unavailable => 'Chưa mở bán',
      Availability.unknown => 'Trạng thái chưa rõ',
    };
  }
  return switch (availability) {
    Availability.available => 'Đang cho thuê',
    Availability.reserved => 'Đã giữ chỗ',
    Availability.sold => 'Đã cho thuê',
    Availability.unavailable => 'Chưa cho thuê',
    Availability.unknown => 'Trạng thái chưa rõ',
  };
}

extension PropertyTypeLabel on PropertyType {
  String get label => propertyTypeLabel(this);
}

extension TransactionTypeLabel on TransactionType {
  String get label => transactionTypeLabel(this);
}

extension AvailabilityLabel on Availability {
  String labelFor(TransactionType transaction) =>
      availabilityLabel(this, transaction);
}
