import '../../models/photo_chat_models.dart';
import '../../../property/models/property_format.dart';
import '../utils/photo_edit.dart';

class PhotoReadField {
  const PhotoReadField({
    required this.key,
    required this.label,
    required this.read,
    this.choices,
    this.write,
    this.parseAndWrite,
    this.editText,
  });

  final String key;
  final String label;
  final String? Function(PhotoListing value) read;
  final List<String>? choices;
  final PhotoListing Function(PhotoListing value, String text)? write;
  final PhotoListing Function(PhotoListing value, String text)? parseAndWrite;
  final String Function(PhotoListing value)? editText;
}

List<PhotoReadField> photoReadFields() => <PhotoReadField>[
  PhotoReadField(
    key: 'transaction_type',
    label: 'Hình thức',
    read: (PhotoListing value) => value.transactionType == 'Rent'
        ? 'Cho thuê'
        : value.transactionType == 'Sale'
        ? 'Bán'
        : null,
    choices: const <String>['Bán', 'Cho thuê', 'Không rõ'],
    write: (PhotoListing value, String text) => value.copyWith(
      transactionType: text == 'Không rõ'
          ? null
          : text == 'Cho thuê'
          ? 'Rent'
          : 'Sale',
    ),
  ),
  PhotoReadField(
    key: 'property_type',
    label: 'Loại',
    read: (PhotoListing value) => _propertyLabel(value.propertyType),
    choices: const <String>[
      'Căn hộ',
      'Nhà ở',
      'Đất',
      'Biệt thự',
      'Văn phòng',
      'Mặt bằng',
      'Không rõ',
    ],
    write: (PhotoListing value, String text) => value.copyWith(
      propertyType: text == 'Không rõ' ? null : _propertyValue(text),
    ),
  ),
  PhotoReadField(
    key: 'price_vnd',
    label: 'Giá',
    read: (PhotoListing value) => value.priceVnd == null
        ? null
        : formatPhotoPrice(
            value.priceVnd!,
            transactionType: value.transactionType,
          ),
    parseAndWrite: (PhotoListing value, String text) =>
        value.copyWith(priceVnd: parsePhotoPrice(text)),
    editText: (PhotoListing value) => value.priceVnd == null
        ? ''
        : groupedPhotoNumber(value.priceVnd!.round()),
  ),
  PhotoReadField(
    key: 'area_m2',
    label: 'Diện tích',
    read: (PhotoListing value) =>
        value.areaM2 == null ? null : formatPhotoArea(value.areaM2!),
    parseAndWrite: (PhotoListing value, String text) =>
        value.copyWith(areaM2: parsePhotoArea(text)),
    editText: (PhotoListing value) => value.areaM2 == null
        ? ''
        : '${value.areaM2}'
              .replaceFirst(RegExp(r'\.0$'), '')
              .replaceFirst('.', ','),
  ),
  PhotoReadField(
    key: 'bedrooms',
    label: 'Phòng ngủ',
    read: (PhotoListing value) =>
        value.bedrooms == null ? null : '${value.bedrooms} PN',
    parseAndWrite: (PhotoListing value, String text) =>
        value.copyWith(bedrooms: parsePhotoBedrooms(text)),
  ),
  PhotoReadField(
    key: 'location',
    label: 'Khu vực',
    read: (PhotoListing value) => value.location,
    parseAndWrite: (PhotoListing value, String text) =>
        value.copyWith(location: parsePhotoLocation(text)),
  ),
  PhotoReadField(
    key: 'legal',
    label: 'Pháp lý',
    read: (PhotoListing value) => value.legal,
    parseAndWrite: (PhotoListing value, String text) =>
        value.copyWith(legal: parsePhotoLegal(text)),
  ),
];

String? _propertyLabel(String? value) => switch (value) {
  'Apartment' => 'Căn hộ',
  'House' => 'Nhà ở',
  'Land' => 'Đất',
  'Villa' => 'Biệt thự',
  'Office' => 'Văn phòng',
  'Shop' => 'Mặt bằng',
  _ => value,
};

String _propertyValue(String value) => switch (value) {
  'Căn hộ' => 'Apartment',
  'Nhà ở' => 'House',
  'Đất' => 'Land',
  'Biệt thự' => 'Villa',
  'Văn phòng' => 'Office',
  'Mặt bằng' => 'Shop',
  _ => value,
};
