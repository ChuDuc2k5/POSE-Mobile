import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../appointment/views/booking_sheet.dart';
import '../../../property/models/property.dart';
import '../../../property/models/property_format.dart';
import '../../models/chat_models.dart';
import '../../models/photo_chat_models.dart';
import 'photo_comparison_header.dart';

class PhotoComparisonView extends StatefulWidget {
  const PhotoComparisonView({
    super.key,
    required this.comparison,
    required this.photos,
    required this.sources,
  });

  final PhotoComparison comparison;
  final List<ChatPhoto> photos;
  final List<ChatSource> sources;

  @override
  State<PhotoComparisonView> createState() => _PhotoComparisonViewState();
}

class _PhotoComparisonViewState extends State<PhotoComparisonView> {
  final ScrollController _scroll = ScrollController();
  double _offset = 0;

  static const List<String> _labels = <String>[
    'Giá',
    'Diện tích',
    'Giá/m²',
    'Phòng ngủ',
    'Khu vực',
    'Pháp lý',
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_scrolled);
  }

  @override
  void dispose() {
    _scroll
      ..removeListener(_scrolled)
      ..dispose();
    super.dispose();
  }

  void _scrolled() {
    if (mounted) setState(() => _offset = _scroll.offset);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.comparison.columns.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double columnWidth =
            ((constraints.maxWidth - 84) / widget.comparison.columns.length)
                .clamp(134, double.infinity)
                .toDouble();
        final double totalWidth =
            84 + columnWidth * widget.comparison.columns.length;
        final List<Widget> rows = <Widget>[
          _row(
            totalWidth: totalWidth,
            criteria: Text('TIÊU CHÍ', style: AppTextStyles.mono()),
            values: PhotoComparisonHeader(
              comparison: widget.comparison,
              photos: widget.photos,
              sources: widget.sources,
              columnWidth: columnWidth,
            ),
          ),
          for (final String label in _labels)
            _row(
              totalWidth: totalWidth,
              criteria: Text(label, style: AppTextStyles.caption),
              values: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final PhotoColumn column in widget.comparison.columns)
                    SizedBox(
                      width: columnWidth,
                      child: _valueCell(label, column),
                    ),
                ],
              ),
            ),
          if (_hasBookableSource)
            _row(
              totalWidth: totalWidth,
              criteria: const SizedBox.shrink(),
              values: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final PhotoColumn column in widget.comparison.columns)
                    SizedBox(
                      width: columnWidth,
                      child: _bookingCell(context, column),
                    ),
                ],
              ),
            ),
        ];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: totalWidth,
              child: Column(children: rows),
            ),
          ),
        );
      },
    );
  }

  Widget _row({
    required double totalWidth,
    required Widget criteria,
    required Widget values,
  }) {
    final Widget hiddenCriteria = Opacity(
      opacity: 0,
      child: SizedBox(
        width: 84,
        child: Padding(padding: const EdgeInsets.all(8), child: criteria),
      ),
    );
    return IntrinsicHeight(
      child: Stack(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[hiddenCriteria, values],
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 84,
            child: Transform.translate(
              offset: Offset(math.max(0, _offset), 0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.centerLeft,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(
                    right: BorderSide(color: AppColors.line),
                    bottom: BorderSide(color: AppColors.line),
                  ),
                ),
                child: criteria,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _valueCell(String label, PhotoColumn column) {
    final String? value = _value(label, column);
    final bool highlight = _isHighlight(label, column);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: highlight ? AppColors.successSoft : null,
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            value ??
                (column.isTerava ? 'Chưa có dữ liệu' : 'Không thấy trong ảnh'),
            style: AppTextStyles.caption.copyWith(
              color: value == null ? AppColors.muted : AppColors.ink,
              fontWeight: value == null ? null : FontWeight.w600,
            ),
          ),
          if (highlight)
            Text(
              _caption(label),
              style: AppTextStyles.caption.copyWith(color: AppColors.success),
            ),
        ],
      ),
    );
  }

  Widget _bookingCell(BuildContext context, PhotoColumn column) {
    final ChatSource? source = _sourceFor(column);
    if (source == null ||
        !column.isTerava ||
        source.property.availability != Availability.available) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(6),
      child: PrimaryButton(
        onPressed: () => showBookingSheet(context, source.property),
        label: 'Đặt lịch xem',
        dark: true,
      ),
    );
  }

  String? _value(String label, PhotoColumn column) => switch (label) {
    'Giá' =>
      column.price == null
          ? null
          : formatPhotoPrice(
              column.price!,
              transactionType: column.transactionType,
            ),
    'Diện tích' => column.area == null ? null : formatPhotoArea(column.area!),
    'Giá/m²' =>
      column.pricePerM2 == null
          ? null
          : formatPhotoUnitPrice(column.pricePerM2!),
    'Phòng ngủ' => column.bedrooms == null ? null : '${column.bedrooms} PN',
    'Khu vực' => column.location,
    'Pháp lý' => column.legal,
    _ => null,
  };

  bool _isHighlight(String label, PhotoColumn column) {
    final String? kind = switch (label) {
      'Giá' => 'lowest_price',
      'Diện tích' => 'largest_area',
      'Giá/m²' => 'lowest_price_per_m2',
      'Phòng ngủ' => 'most_bedrooms',
      _ => null,
    };
    return kind != null &&
        widget.comparison.highlights.any(
          (PhotoHighlight item) =>
              item.kind == kind && item.number == column.number,
        );
  }

  String _caption(String label) => switch (label) {
    'Giá' => 'Giá thấp nhất',
    'Diện tích' => 'Rộng nhất',
    'Giá/m²' => 'Giá/m² thấp nhất',
    'Phòng ngủ' => 'Nhiều phòng ngủ nhất',
    _ => '',
  };

  ChatSource? _sourceFor(PhotoColumn column) {
    if (column.propertyId == null) return null;
    for (final ChatSource source in widget.sources) {
      if (source.property.id == column.propertyId) return source;
    }
    return null;
  }

  bool get _hasBookableSource =>
      widget.comparison.columns.any((PhotoColumn column) {
        final ChatSource? source = _sourceFor(column);
        return column.isTerava &&
            source?.property.availability == Availability.available;
      });
}
