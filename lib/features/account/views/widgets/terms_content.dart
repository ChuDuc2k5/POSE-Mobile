class TermsEntry {
  const TermsEntry({required this.title, required this.body});

  final String title;
  final String body;
}

const List<TermsEntry> termsEntries = <TermsEntry>[
  TermsEntry(
    title: 'Phạm vi sử dụng',
    body: 'TERAVA là phần mềm quản lý thông tin bất động sản, tài khoản khách hàng và không gian làm việc của đội ngũ tư vấn. Các công cụ được cung cấp theo vai trò và phạm vi truy cập của tài khoản. Thông tin sản phẩm hỗ trợ việc tìm hiểu và tư vấn; việc tạo tài khoản hoặc cập nhật trạng thái sản phẩm không xác lập giao dịch mua bán.',
  ),
  TermsEntry(
    title: 'Tài khoản và dữ liệu',
    body: 'Khi đăng ký, bạn cung cấp tên hiển thị, email, mật khẩu và chấp thuận điều khoản. Email được sử dụng để xác minh tài khoản và hỗ trợ khôi phục mật khẩu. Cookie phiên phục vụ đăng nhập và kiểm soát quyền truy cập. Bạn có trách nhiệm bảo vệ mật khẩu, cung cấp thông tin phù hợp và chỉ sử dụng dữ liệu mà bạn có quyền xử lý.',
  ),
];

const List<TermsEntry> privacyEntries = <TermsEntry>[
  TermsEntry(
    title: 'Liên hệ và quyền lựa chọn',
    body: 'Đăng ký tài khoản không đồng nghĩa với đồng ý nhận cuộc gọi tư vấn hoặc ghi âm. Việc liên hệ, xử lý hội thoại và ghi âm cần có thông báo và lựa chọn đồng ý riêng theo mục đích sử dụng.',
  ),
  TermsEntry(
    title: 'Quản lý thông tin cá nhân',
    body: 'Bạn có thể xem và cập nhật tên, số liên hệ, ảnh đại diện và tùy chọn thông báo trong trang hồ sơ. Khi cần hỗ trợ truy cập hoặc yêu cầu xử lý dữ liệu, liên hệ quản trị viên phụ trách đơn vị đang sử dụng TERAVA.',
  ),
];
