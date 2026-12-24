/// Why a customer reports a listing; [code] is what the server stores.
enum ReportReason {
  sold('Sold', 'Đã bán hoặc đã cho thuê'),
  wrongPrice('WrongPrice', 'Sai giá'),
  wrongInfo('WrongInfo', 'Sai thông tin mô tả'),
  wrongPhotos('WrongPhotos', 'Ảnh không đúng thực tế'),
  duplicate('Duplicate', 'Tin bị trùng'),
  other('Other', 'Lý do khác');

  const ReportReason(this.code, this.label);

  final String code;
  final String label;
}
