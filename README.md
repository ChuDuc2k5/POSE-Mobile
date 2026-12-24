# TERAVA Mobile

Ứng dụng Flutter cho khách hàng (User) và nhân viên Sales của TERAVA, dùng chung máy chủ với
trang web [terava.vercel.app](https://terava.vercel.app). Repo này chỉ có phần app; backend nằm ở
repo [POSE](https://github.com/ChuDuc2k5/POSE), thư mục `backend`.

## Cần cài trước

| Công cụ | Phiên bản | Dùng để |
| --- | --- | --- |
| Flutter | 3.50.3 (Dart 3.14.3) | Chạy và build app |
| Android Studio | Có Android SDK và một máy ảo | Chạy app trên Android |
| Node.js | 24 | Chỉ cần khi chạy backend trên máy |

Kiểm tra máy đã đủ công cụ chưa bằng `flutter doctor`.

## Chạy nhanh với máy chủ thật

Backend đã được deploy nên cách này **không cần chạy backend trên máy**.

1. Tải code và cài thư viện:

   ```powershell
   git clone -b chuduc https://github.com/ChuDuc2k5/POSE-Mobile.git
   cd POSE-Mobile
   flutter pub get
   ```

2. Mở máy ảo trong Android Studio (**Device Manager** > ▶), rồi chạy app:

   ```powershell
   flutter run
   ```

Máy chủ miễn phí sẽ ngủ khi lâu không có người dùng. Nếu lần đầu app báo mất kết nối, chờ khoảng
một phút rồi bấm **Thử lại**.

## Chạy với backend trên máy

Dùng khi cần sửa hoặc thử backend. Mở **hai cửa sổ lệnh**: một cho backend, một cho app. Các lệnh
dưới đây chạy được trong cả CMD và PowerShell.

### Cửa sổ 1: backend

Lần đầu tiên:

```powershell
git clone https://github.com/ChuDuc2k5/POSE.git
cd POSE/backend
npm ci
copy .env.example .env
```

Mở `.env` và điền tối thiểu các giá trị sau, lấy từ người quản lý dự án. Không đưa file này lên git.

- `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY`, `SUPABASE_STORAGE_SECRET_KEY`
- `AI_API_URL`, `AI_API_KEY`, `AI_MODEL`: chỉ cần khi thử Trợ lý AI

Các lần sau, đứng trong thư mục `POSE/backend` và chạy:

```powershell
npm run start:dev
```

Giữ cửa sổ này mở và mở <http://localhost:3001/api/health> để kiểm tra. Kết quả đúng có
`"ok":true`. `"redis":false` vẫn chạy được vì Redis là tùy chọn. Nhấn `Ctrl + C` để dừng backend.

> Nếu `.env` trỏ tới Supabase đang dùng thật thì tin nhắn, lịch hẹn... tạo khi thử cũng là dữ liệu thật.

### Cửa sổ 2: app

Đứng trong thư mục `POSE-Mobile`.

**Máy ảo Android** (`10.0.2.2` là địa chỉ máy tính khi nhìn từ máy ảo):

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3001/api
```

**Điện thoại Android thật**, cắm cáp USB và đã bật gỡ lỗi USB:

```powershell
adb reverse tcp:3001 tcp:3001
flutter run --dart-define=API_BASE_URL=http://localhost:3001/api
```

Chỉ bản debug gọi được địa chỉ `http://`; bản release cần máy chủ `https://`.

### Phím tắt khi app đang chạy

| Phím | Tác dụng |
| --- | --- |
| `r` | Cập nhật giao diện vừa sửa, giữ nguyên màn hình |
| `R` | Khởi động lại app |
| `q` | Thoát |

## Nhận thông báo đẩy

Tạo file `dart_defines.json` ở thư mục gốc (đã được git bỏ qua) với cấu hình app Android lấy trong
Firebase, mục Project settings > Your apps:

```json
{
  "FIREBASE_API_KEY": "...",
  "FIREBASE_APP_ID": "...",
  "FIREBASE_SENDER_ID": "...",
  "FIREBASE_PROJECT_ID": "..."
}
```

Rồi thêm file này vào lệnh chạy:

```powershell
flutter run --dart-define-from-file=dart_defines.json
```

Muốn dùng cùng backend trên máy thì thêm cả `--dart-define=API_BASE_URL=...` như trên. Backend cũng
phải có `FIREBASE_SERVICE_ACCOUNT` trong `.env` mới gửi được thông báo. Thiếu cấu hình Firebase, app
vẫn chạy và vẫn có mục Thông báo, chỉ không nhận thông báo đẩy.

## Các biến cấu hình

| Biến | Ý nghĩa | Mặc định |
| --- | --- | --- |
| `API_BASE_URL` | Địa chỉ API | `https://terava.vercel.app/api` |
| `REALTIME_URL` | Máy chủ tin nhắn tức thời | Tự suy ra từ `API_BASE_URL` |
| `WEB_BASE_URL` | Trang web cho điều khoản, hỗ trợ | `https://terava.vercel.app` |
| `GOOGLE_SERVER_CLIENT_ID` | OAuth server client ID của Google | Có sẵn trong code |
| `FIREBASE_*` | Cấu hình thông báo đẩy, xem mục trên | Trống |

## Kiểm tra và build

```powershell
dart format lib test
flutter analyze
flutter test
```

Build file APK để cài lên điện thoại, kết quả ở `build/app/outputs/flutter-apk/app-debug.apk`:

```powershell
flutter build apk --debug --dart-define-from-file=dart_defines.json
```

Bỏ phần `--dart-define-from-file` nếu chưa có file đó.

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| App báo "Không có kết nối mạng" | Dùng máy chủ thật: chờ khoảng một phút rồi bấm Thử lại. Dùng backend trên máy: kiểm tra địa chỉ `/api/health` ở trên và `API_BASE_URL` |
| Backend báo `EADDRINUSE` cổng 3001 | Đã có một backend đang chạy; tắt cửa sổ cũ rồi chạy lại |
| `No supported devices connected` | Mở máy ảo, rồi xem bằng `flutter devices` |
| Cảnh báo `flutter_tts` dùng Kotlin Gradle Plugin | Chỉ là cảnh báo của thư viện, app vẫn chạy bình thường |
| Build lỗi sau khi đổi thư viện | Chạy `flutter clean` rồi `flutter pub get` |

## Cấu trúc

Code theo MVC và feature-first, dùng `provider` để quản lý trạng thái và `go_router` để điều hướng.

- `lib/app`: khởi tạo ứng dụng, dependency injection và router.
- `lib/core`: cấu hình, mạng Dio, secure store, theme và widget dùng chung.
- `lib/features/<tên>`: mỗi chức năng có thể gồm `models`, `services`, `controllers` và `views`.
  Hiện có `account`, `appointment`, `assistant`, `auth`, `home`, `inquiry`, `messages`, `notifications`,
  `property`, `push`, `saved`, `search` và `shell`.
- `test`: test theo cùng cấu trúc.

Phần dành cho User đã có trong app; các màn hình nghiệp vụ của Sales chưa làm.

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

## Giao diện

Ứng dụng dùng light theme, Be Vietnam Pro cho nội dung và JetBrains Mono cho nhãn mono. Font được `google_fonts` tải ở lần mở đầu tiên rồi lưu lại; khi chạy test việc tải font bị tắt để không cần mạng.
