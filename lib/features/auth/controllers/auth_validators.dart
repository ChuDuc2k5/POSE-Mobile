class AuthValidators {
  const AuthValidators._();

  static const String emailMessage = 'Vui lòng nhập địa chỉ email hợp lệ.';
  static const String passwordMessage =
      'Vui lòng nhập mật khẩu hợp lệ (tối đa 128 ký tự).';
  static const String signUpPasswordMessage = 'Mật khẩu cần ít nhất 12 ký tự.';
  static const String nameMessage = 'Tên hiển thị cần từ 2 đến 80 ký tự.';
  static const String confirmationMessage = 'Mật khẩu xác nhận chưa khớp.';
  static const String termsMessage =
      'Bạn cần chấp thuận điều khoản để tạo tài khoản.';
  static const String socialTermsMessage =
      'Vui lòng đồng ý điều khoản trước khi tiếp tục.';

  static String normalizeEmail(String value) {
    return value.trim().toLowerCase();
  }

  static String? email(String value) {
    final String normalized = normalizeEmail(value);
    if (normalized.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(normalized)) {
      return emailMessage;
    }
    return null;
  }

  static String? password(String value, {required bool signUp}) {
    if (value.isEmpty || value.length > 128) {
      return passwordMessage;
    }
    if (signUp && value.length < 12) {
      return signUpPasswordMessage;
    }
    return null;
  }

  static String? name(String value) {
    final int length = value.trim().length;
    return length < 2 || length > 80 ? nameMessage : null;
  }

  static String? confirmation(String password, String confirmation) {
    return password == confirmation ? null : confirmationMessage;
  }

  static String? terms(bool accepted) {
    return accepted ? null : termsMessage;
  }
}
