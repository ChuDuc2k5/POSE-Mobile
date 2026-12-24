import '../../property/models/property.dart';
import '../../property/models/property_detail.dart';
import '../../property/models/property_format.dart';

/// One line of the comparison. [best] marks the columns worth a second look and
/// stays empty unless every home gives the figure.
class CompareRow {
  const CompareRow(
    this.label,
    this.values, {
    this.best = const <int>{},
    this.badge = '',
  });

  final String label;
  final List<String?> values;
  final Set<int> best;
  final String badge;
}

/// Lines nobody has a value for are left out.
List<CompareRow> compareRows(List<PropertyDetail> homes) {
  final List<Property> items = homes.map((home) => home.item).toList();
  final Property first = items.first;
  // A monthly rent and a sale price cannot be ranked against each other.
  final bool samePrices = items.every(
    (item) =>
        item.transactionType == first.transactionType &&
        item.currency == first.currency &&
        item.pricePeriod == first.pricePeriod,
  );
  List<double?> figures(num? Function(PropertyDetail home) read) =>
      homes.map((home) => read(home)?.toDouble()).toList();
  final List<double?> prices = figures((home) => home.item.price);
  final List<double?> unitPrices = figures(
    (home) => unitPriceLabel(home.item) == null
        ? null
        : home.item.price! / home.item.area!,
  );
  final List<double?> areas = figures((home) => home.item.area);
  final List<double?> bedrooms = figures((home) => home.item.bedrooms);
  final List<double?> bathrooms = figures((home) => home.details.bathrooms);
  final List<CompareRow> rows = <CompareRow>[
    CompareRow(
      'Giá',
      items.map(priceLabel).toList(),
      best: samePrices ? _best(prices, lowest: true) : const <int>{},
      badge: 'Thấp nhất',
    ),
    CompareRow(
      'Giá mỗi m²',
      items.map(unitPriceLabel).toList(),
      best: samePrices ? _best(unitPrices, lowest: true) : const <int>{},
      badge: 'Thấp nhất',
    ),
    CompareRow(
      'Diện tích',
      items.map((item) => areaLabel(item.area)).toList(),
      best: _best(areas),
      badge: 'Rộng nhất',
    ),
    CompareRow(
      'Phòng ngủ',
      items.map((item) => bedroomsLabel(item.bedrooms)).toList(),
      best: _best(bedrooms),
      badge: 'Nhiều nhất',
    ),
    CompareRow(
      'Phòng tắm',
      homes
          .map(
            (home) => home.details.bathrooms == null
                ? null
                : '${home.details.bathrooms} PT',
          )
          .toList(),
      best: _best(bathrooms),
      badge: 'Nhiều nhất',
    ),
    CompareRow('Hướng', homes.map((home) => home.details.direction).toList()),
    CompareRow('Tầng', homes.map(_floor).toList()),
    CompareRow('Pháp lý', homes.map((home) => home.details.legal).toList()),
    CompareRow(
      'Nội thất',
      homes.map((home) => home.details.furniture).toList(),
    ),
    CompareRow(
      'Loại hình',
      items.map((item) => item.propertyType.label).toList(),
    ),
    CompareRow('Khu vực', items.map((item) => item.location).toList()),
    CompareRow('Dự án', homes.map((home) => home.project?.name).toList()),
    CompareRow(
      'Tiện ích',
      homes
          .map((home) => home.amenities.map((item) => item.label).join(', '))
          .toList(),
    ),
    CompareRow(
      'Tình trạng',
      items
          .map((item) => item.availability.labelFor(item.transactionType))
          .toList(),
    ),
  ];
  return rows
      .where((row) => row.values.any((value) => value?.isNotEmpty == true))
      .toList();
}

String? _floor(PropertyDetail home) {
  if (home.details.floor case final int floor) return 'Tầng $floor';
  if (home.details.floors case final int floors) return '$floors tầng';
  return null;
}

Set<int> _best(List<double?> values, {bool lowest = false}) {
  if (values.length < 2 || values.any((value) => value == null || value <= 0)) {
    return const <int>{};
  }
  final List<double> known = values.nonNulls.toList();
  final double target = known.reduce(
    (left, right) => (left < right) == lowest ? left : right,
  );
  final Set<int> found = <int>{
    for (int index = 0; index < known.length; index++)
      if (known[index] == target) index,
  };
  return found.length == known.length ? const <int>{} : found;
}
