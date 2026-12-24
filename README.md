# TERAVA Mobile

Ứng dụng Flutter cho khách hàng và nhân viên Sales của TERAVA. Luồng xác thực dùng MVC theo feature-first, `provider` để quản lý trạng thái và `go_router` để bảo vệ điều hướng.

## Cấu trúc

- `lib/app`: khởi tạo ứng dụng, dependency injection và router.
- `lib/core`: cấu hình, mạng Dio, secure store, theme và widget dùng chung.
- `lib/features/auth`: model, service, controller và các màn hình xác thực.
- `lib/features/home`: màn hình đích mẫu theo vai trò `User` và `Sales`.
- `test`: test model, API, refresh, controller, router và widget theo cùng cấu trúc.

## Chạy ứng dụng

Máy chủ mặc định là `https://terava.vercel.app/api`:

```powershell
flutter pub get
flutter run
```

Android Emulator kết nối backend chạy trên máy phát triển:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001/api
```

Các dart-defines:

- `API_BASE_URL`: URL API, mặc định `https://terava.vercel.app/api`.
- `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID`, `FIREBASE_PROJECT_ID`:
  cấu hình app Android trong Firebase (Project settings > Your apps). Thiếu một giá trị thì
  app vẫn chạy và vẫn có mục Thông báo, chỉ không nhận thông báo đẩy.
  Có thể đặt chúng trong `dart_defines.json` ở thư mục gốc (không đưa lên git) rồi chạy
  `flutter run --dart-define-from-file=dart_defines.json`.
- `WEB_BASE_URL`: URL web dùng cho điều khoản, hỗ trợ và tài khoản quản trị, mặc định `https://terava.vercel.app`.
- `GOOGLE_SERVER_CLIENT_ID`: OAuth server client ID của Google.

## Google Sign-In

1. Tạo OAuth client Android với package `com.terava.app`.
2. Lấy SHA-1 của keystore debug bằng:

   ```powershell
   keytool -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -keypass android
   ```

3. Thêm package name và SHA-1 vào Android OAuth client trong Google Cloud Console.
4. Tạo iOS OAuth client với bundle ID `com.terava.app`; ghi lại iOS client ID và URL scheme tương ứng.
5. Cấu hình server client ID bằng `GOOGLE_SERVER_CLIENT_ID`. Không lưu client secret trong mã nguồn.

Android đã dùng namespace và application ID `com.terava.app`. iOS còn cần bổ sung `GIDClientID` và URL scheme được cấp cho iOS vào `ios/Runner/Info.plist` khi có bộ OAuth client chính thức.

Không thể chạy build iOS trên môi trường Windows này; cần xác nhận thêm trên macOS với Xcode, signing team và Google URL scheme.

## Đăng nhập Facebook

Ứng dụng không dùng Facebook SDK và không cần Facebook App ID. Luồng đăng nhập:

1. Ứng dụng tạo cặp PKCE rồi gọi `POST /auth/mobile/facebook-start` để lấy URL đăng nhập.
2. Trình duyệt mở URL đó và quay lại ứng dụng qua `terava://auth-callback`.
3. Ứng dụng gửi mã nhận được cùng code verifier tới `POST /auth/mobile/facebook` để lấy phiên.

Địa chỉ `terava://auth-callback` đã khai báo sẵn cho Android và iOS. Phía máy chủ phải cho phép địa chỉ này trong danh sách redirect.

## Kiểm tra

```powershell
dart format lib test
flutter analyze
flutter test --no-pub
```

Ứng dụng dùng light theme, Be Vietnam Pro cho nội dung và JetBrains Mono cho nhãn mono. Font được `google_fonts` tải ở lần mở đầu tiên rồi lưu lại; khi chạy test việc tải font bị tắt để không cần mạng.
