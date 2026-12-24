import '../../property/models/property.dart';
import '../../property/models/property_detail.dart';

/// What is kept on the phone about a home that was opened: enough to draw its
/// card without a connection. Reads back with [Property.fromJson].
Map<String, dynamic> viewedPropertyJson(Property home, {String? coverId}) {
  return <String, dynamic>{
    'id': home.id,
    'code': home.code,
    'name': home.name,
    'location': home.location,
    'property_type': _wire(home.propertyType),
    'area': home.area,
    'bedrooms': home.bedrooms,
    'bathrooms': home.bathrooms,
    'price': home.price,
    'currency': home.currency,
    'availability': _wire(home.availability),
    'transaction_type': _wire(home.transactionType),
    'price_period': home.pricePeriod,
    'project_name': home.projectName,
    'cover_id': coverId ?? home.coverId,
    'direction': home.direction,
  };
}

Property viewedProperty(PropertyDetail detail) {
  return Property.fromJson(
    viewedPropertyJson(
      detail.item,
      coverId: detail.item.coverId ?? detail.images.firstOrNull?.id,
    ),
  );
}

/// The server writes these values with a capital letter.
String _wire(Enum value) =>
    '${value.name[0].toUpperCase()}${value.name.substring(1)}';
