import 'detail_choices.dart';
import 'project_summary.dart';
import 'property.dart';

enum PropertySort { relevance, newest, priceAsc, priceDesc, areaAsc, areaDesc }

class PropertyFilters {
  const PropertyFilters({
    this.q,
    this.location,
    this.project,
    this.types = const <PropertyType>{},
    this.transaction,
    this.minPrice,
    this.maxPrice,
    this.minArea,
    this.maxArea,
    this.bedrooms,
    this.bathrooms,
    this.directions = const <HomeDirection>{},
    this.legal = const <LegalPaper>{},
    this.furniture = const <FurnitureLevel>{},
    this.availability,
    this.sort,
  });

  final String? q;
  final String? location;
  final ProjectSummary? project;
  final Set<PropertyType> types;
  final TransactionType? transaction;
  final double? minPrice;
  final double? maxPrice;
  final double? minArea;
  final double? maxArea;
  final int? bedrooms;
  final int? bathrooms;
  final Set<HomeDirection> directions;
  final Set<LegalPaper> legal;
  final Set<FurnitureLevel> furniture;
  final Availability? availability;
  final PropertySort? sort;

  static const Object _unset = Object();

  PropertyFilters copyWith({
    Object? q = _unset,
    Object? location = _unset,
    Object? project = _unset,
    Object? types = _unset,
    Object? transaction = _unset,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    Object? minArea = _unset,
    Object? maxArea = _unset,
    Object? bedrooms = _unset,
    Object? bathrooms = _unset,
    Set<HomeDirection>? directions,
    Set<LegalPaper>? legal,
    Set<FurnitureLevel>? furniture,
    Object? availability = _unset,
    Object? sort = _unset,
  }) {
    return PropertyFilters(
      q: identical(q, _unset) ? this.q : q as String?,
      location: identical(location, _unset)
          ? this.location
          : location as String?,
      project: identical(project, _unset)
          ? this.project
          : project as ProjectSummary?,
      types: identical(types, _unset)
          ? this.types
          : Set<PropertyType>.unmodifiable(types as Iterable<PropertyType>),
      transaction: identical(transaction, _unset)
          ? this.transaction
          : transaction as TransactionType?,
      minPrice: identical(minPrice, _unset)
          ? this.minPrice
          : minPrice as double?,
      maxPrice: identical(maxPrice, _unset)
          ? this.maxPrice
          : maxPrice as double?,
      minArea: identical(minArea, _unset) ? this.minArea : minArea as double?,
      maxArea: identical(maxArea, _unset) ? this.maxArea : maxArea as double?,
      bedrooms: identical(bedrooms, _unset) ? this.bedrooms : bedrooms as int?,
      bathrooms: identical(bathrooms, _unset)
          ? this.bathrooms
          : bathrooms as int?,
      directions: directions ?? this.directions,
      legal: legal ?? this.legal,
      furniture: furniture ?? this.furniture,
      availability: identical(availability, _unset)
          ? this.availability
          : availability as Availability?,
      sort: identical(sort, _unset) ? this.sort : sort as PropertySort?,
    );
  }

  Map<String, String> toQuery() {
    final Map<String, String> query = <String, String>{};
    void add(String key, Object? value) {
      if (value != null && value.toString().isNotEmpty) {
        query[key] = value is num && value == value.toInt()
            ? value.toInt().toString()
            : value.toString();
      }
    }

    add('q', q?.trim());
    final String? trimmedLocation = location?.trim();
    add(
      'location',
      trimmedLocation == null
          ? null
          : trimmedLocation.length > 120
          ? trimmedLocation.substring(0, 120)
          : trimmedLocation,
    );
    add('project', project?.id);
    final List<String> typeValues = types
        .map(_typeValue)
        .whereType<String>()
        .toList();
    if (typeValues.isNotEmpty) {
      query['types'] = typeValues.join(',');
    }
    add('transaction', _transactionValue(transaction));
    add('minPrice', minPrice);
    add('maxPrice', maxPrice);
    add('minArea', minArea);
    add('maxArea', maxArea);
    add('bedrooms', bedrooms);
    add('bathrooms', bathrooms);
    add('directions', directions.map((value) => value.query).join(','));
    add('legal', legal.map((value) => value.query).join(','));
    add('furniture', furniture.map((value) => value.query).join(','));
    add('availability', _availabilityValue(availability));
    if (sort != null) {
      query['sort'] = sort!.name;
    }
    return query;
  }

  int get activeCount {
    return <Object?>[
      location,
      project,
      if (types.isNotEmpty) types,
      if (minPrice != null || maxPrice != null) const Object(),
      if (minArea != null || maxArea != null) const Object(),
      bedrooms,
      bathrooms,
      if (directions.isNotEmpty) directions,
      if (legal.isNotEmpty) legal,
      if (furniture.isNotEmpty) furniture,
      availability,
    ].where((Object? value) => value != null).length;
  }

  @override
  bool operator ==(Object other) {
    return other is PropertyFilters &&
        other.q == q &&
        other.location == location &&
        other.project == project &&
        _same(other.types, types) &&
        other.transaction == transaction &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice &&
        other.minArea == minArea &&
        other.maxArea == maxArea &&
        other.bedrooms == bedrooms &&
        other.bathrooms == bathrooms &&
        _same(other.directions, directions) &&
        _same(other.legal, legal) &&
        _same(other.furniture, furniture) &&
        other.availability == availability &&
        other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
    q,
    location,
    project,
    Object.hashAllUnordered(types),
    transaction,
    minPrice,
    maxPrice,
    minArea,
    maxArea,
    bedrooms,
    bathrooms,
    Object.hashAllUnordered(directions),
    Object.hashAllUnordered(legal),
    Object.hashAllUnordered(furniture),
    availability,
    sort,
  );

  static String? _typeValue(PropertyType value) {
    return switch (value) {
      PropertyType.apartment => 'Apartment',
      PropertyType.house => 'House',
      PropertyType.land => 'Land',
      PropertyType.villa => 'Villa',
      PropertyType.office => 'Office',
      PropertyType.shop => 'Shop',
      _ => null,
    };
  }

  static String? _transactionValue(TransactionType? value) {
    return switch (value) {
      TransactionType.sale => 'Sale',
      TransactionType.rent => 'Rent',
      _ => null,
    };
  }

  static String? _availabilityValue(Availability? value) {
    return switch (value) {
      Availability.available => 'Available',
      Availability.reserved => 'Reserved',
      Availability.sold => 'Sold',
      Availability.unavailable => 'Unavailable',
      _ => null,
    };
  }
}

String propertySortLabel(PropertySort sort) {
  return switch (sort) {
    PropertySort.relevance => 'Phù hợp nhất',
    PropertySort.newest => 'Mới cập nhật',
    PropertySort.priceAsc => 'Giá tăng dần',
    PropertySort.priceDesc => 'Giá giảm dần',
    PropertySort.areaAsc => 'Diện tích tăng dần',
    PropertySort.areaDesc => 'Diện tích giảm dần',
  };
}

extension PropertySortLabel on PropertySort {
  String get label => propertySortLabel(this);
}

bool _same<T>(Set<T> left, Set<T> right) {
  return left.length == right.length && left.containsAll(right);
}
