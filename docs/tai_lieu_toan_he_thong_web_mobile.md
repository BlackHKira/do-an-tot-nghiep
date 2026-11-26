# TÀI LIỆU ĐẶC TẢ TOÀN HỆ THỐNG WEB & MOBILE — DHHSHOP

> **Đề tài Đồ án Tốt nghiệp:** Xây dựng Hệ thống Thương mại Điện tử DHHShop đa nền tảng (Flutter Web & Android Mobile) tích hợp Firebase Serverless & AI Chatbot RAG
> - **Sinh viên thực hiện:** Đặng Huy Hoàng — **MSSV:** `2251162014`
> - **Giảng viên hướng dẫn:** TS. Đỗ Oanh Cường
> - **Hệ thống:** TMĐT DHHShop — Flutter Web & Android + Firebase (`hddshop-bea07`)
> - **Ngày cập nhật:** 23/11/2026

---

## MỤC LỤC 13 CHƯƠNG

1. **CHƯƠNG 1:** Tổng quan Đề tài, Phạm vi & Kiến trúc Kỹ thuật
2. **CHƯƠNG 2:** Hệ thống Thiết kế UI & Điều hướng / Phân quyền Route
3. **CHƯƠNG 3:** Cơ sở Dữ liệu Firestore, Indexes & Bảo mật `firestore.rules`
4. **CHƯƠNG 4:** Phân hệ Xác thực, Tài khoản, Sổ Địa chỉ 63 Tỉnh/TP & Hạng Thành viên VIP
5. **CHƯƠNG 5:** Trang chủ, Danh mục, Chi tiết Sản phẩm, Định giá Thu cũ Đổi mới & Trang Thông tin
6. **CHƯƠNG 6:** Giỏ hàng Realtime, Khuyến mãi Voucher & Quy trình Đặt hàng Checkout
7. **CHƯƠNG 7:** Cổng Thanh toán VietQR EMVCo, Đối soát SePAY 4 Kịch bản & Vòng đời Đơn hàng
8. **CHƯƠNG 8:** Phân hệ Người bán (Seller Module)
9. **CHƯƠNG 9:** Phân hệ Quản trị viên (Admin Module)
10. **CHƯƠNG 10:** Trợ lý AI Chatbot Tư vấn & Kiến trúc RAG
11. **CHƯƠNG 11:** CI/CD Tự động hóa theo Tag, Triển khai Firebase & Năng lực Chịu tải
12. **CHƯƠNG 12:** Đặc tả Chi tiết Responsive Web Desktop vs Mobile & Đóng gói Android
13. **CHƯƠNG 13:** Hệ thống Kiểm thử Tự động (34 Test Suites) & Kiểm thử E2E Web/Mobile

---

## CHƯƠNG 1: TỔNG QUAN ĐỀ TÀI, PHẠM VI & KIẾN TRÚC KỸ THUẬT

### 1.1. Thông tin chung & Bối cảnh đề tài

**DHHShop** là hệ thống thương mại điện tử bán lẻ thiết bị công nghệ và linh kiện điện tử (máy tính, laptop, điện thoại, phụ kiện, thiết bị lưu trữ) hoạt động đa nền tảng trên **Flutter Web** và **Android**, được xây dựng cho đồ án tốt nghiệp đại học:

| Hạng mục | Thông tin chi tiết |
| :--- | :--- |
| **Tên hệ thống** | DHHShop — Hệ thống Thương mại Điện tử Bán lẻ Thiết bị Công nghệ |
| **Sinh viên thực hiện** | Đặng Huy Hoàng (MSSV: `2251162014`) |
| **Giảng viên hướng dẫn** | TS. Đỗ Oanh Cường |
| **Tên gói mã nguồn (`pubspec.yaml`)** | `do_an_tot_nghiem` — Phiên bản `1.0.0+1` |
| **Dự án Firebase** | `hddshop-bea07` (Hosting production: `https://hddshop-bea07.web.app/`) |
| **Mô hình triển khai** | Serverless hoàn toàn trên **Firebase Spark Plan** (không sử dụng Cloud Functions và Cloud Storage ở môi trường production) |

### 1.2. Phạm vi hệ thống & Các nhóm người dùng

Hệ thống phục vụ 4 nhóm tác nhân chính với phân quyền thống nhất từ giao diện (Route Guard) đến cơ sở dữ liệu (Firestore Security Rules):

1. **Khách vãng lai (Guest):** Duyệt danh mục sản phẩm, xem chi tiết sản phẩm kèm thông số kỹ thuật và tồn kho thực tế, tìm kiếm, xem 7 trang thông tin cửa hàng (`/info/:topic`), sử dụng giỏ hàng cục bộ (`localCartProvider`) và trò chuyện với Trợ lý AI DHHShop.
2. **Khách hàng (`customer`):** Đầy đủ quyền của khách vãng lai, đồng bộ giỏ hàng lên Firestore, quản lý sổ địa chỉ, đặt hàng (COD hoặc chuyển khoản VietQR EMVCo có đối soát tự động SePay), áp dụng mã giảm giá (voucher), yêu cầu xuất hoá đơn GTGT (VAT), theo dõi lịch sử trạng thái đơn, tự huỷ đơn ở trạng thái `pending` và gửi yêu cầu đổi trả/hoàn tiền trong 7 ngày.
3. **Người bán (`seller`):** Truy cập phân hệ Seller Panel (`/seller/*`) để xem dashboard bán hàng, xử lý vòng đời đơn hàng (6 bước), xác nhận thanh toán chuyển khoản, thu hộ COD, quản lý sản phẩm & danh mục, nhập/điều chỉnh kho (có ghi `stock_movements`) và xem báo cáo doanh thu.
4. **Quản trị viên (`admin` / Root Admin):** Quyền tối cao (Super Admin), truy cập được cả phân hệ Admin Panel (`/admin/*`) lẫn Seller Panel (`/seller/*`), quản trị người dùng & phân quyền (với cơ chế bảo vệ Root Admin bất khả xâm phạm), quản lý cửa hàng/chi nhánh, hoá đơn VAT, nội dung & tuyển dụng, cấu hình hệ thống (Cửa hàng, Chatbot AI, Voucher, Vận hành, Vùng giao hàng), thực thi **Break-Glass** (can thiệp ngoại lệ đơn hàng/kho/giá) và tra cứu nhật ký kiểm toán `audit_logs` bất biến.

### 1.3. Ngăn xếp công nghệ (Tech Stack)

Toàn bộ phụ thuộc phần mềm được khai báo trong `pubspec.yaml` và cấu hình triển khai trong `firebase.json`:

| Thành phần | Công nghệ / Thư viện | Phiên bản | Vai trò trong hệ thống |
| :--- | :--- | :--- | :--- |
| **Ngôn ngữ & SDK** | Dart SDK / Flutter | Dart `^3.13.4` | Phát triển đa nền tảng (Flutter Web & Android) từ một codebase duy nhất |
| **Quản lý trạng thái** | `flutter_riverpod` | `^3.4.3` | State management phản ứng (Provider, StreamProvider, Notifier), Dependency Injection cho Firebase & Repository |
| **Định tuyến** | `go_router` | `^18.0.2` | Điều hướng khai báo (Declarative Routing), `ShellRoute` đa phân hệ, `refreshListenable` cho Route Guard |
| **Firebase Core** | `firebase_core` | `^3.13.1` | Khởi tạo kết nối Firebase theo nền tảng (`DefaultFirebaseOptions.currentPlatform`) |
| **Xác thực** | `firebase_auth` | `^5.5.2` | Đăng ký, đăng nhập Email/Password, khôi phục mật khẩu qua `oobCode` |
| **Cơ sở dữ liệu** | `cloud_firestore` | `^5.6.7` | CSDL NoSQL thời gian thực, hỗ trợ `WriteBatch`, Transaction, Composite Index và Security Rules |
| **Lưu trữ & Hosting** | Firebase Hosting | `build/web` | Triển khai SPA Web với rewrite `** -> /index.html` và header `Cache-Control: no-cache` cho các file bootstrap |
| **Trí tuệ nhân tạo** | Google Gemini API (`http`) | `^1.2.2` | Chatbot tư vấn sản phẩm kết hợp RAG từ catalog thực tế (`gemini-3.5-flash-lite` mặc định, fallback rule-based khi thiếu key) |
| **Thanh toán & Đối soát** | VietQR EMVCo + SePay API | Tự cài đặt + `http` | Sinh chuỗi QR chuẩn EMVCo (CRC-16/CCITT-FALSE) tại client và gọi SePay API đối soát giao dịch chuyển khoản |
| **Hiển thị Markdown** | `flutter_markdown_plus` | `^1.0.12` | Render mô tả sản phẩm và câu trả lời của Chatbot AI dạng Markdown |
| **Lưu trữ cục bộ** | `shared_preferences` | `^2.5.5` | Lưu cấu hình/trạng thái cục bộ trên trình duyệt và thiết bị di động |
| **Biểu tượng & Lint** | `cupertino_icons`, `flutter_lints` | `^1.0.8`, `^6.0.0` | Bộ icon Cupertino và quy tắc kiểm tra chất lượng mã nguồn tĩnh |
| **Môi trường phát triển** | Firebase Emulators | Auth `9099`, Firestore `8888`, Hosting `5000` | Kiểm thử cục bộ Security Rules, Auth và Hosting với Emulator UI |

### 1.4. Luồng khởi tạo ứng dụng & Cấu hình runtime

#### 1.4.1. Điểm vào ứng dụng (`lib/main.dart` và `lib/app.dart`)

- **`lib/main.dart`:**
  1. Gọi `WidgetsFlutterBinding.ensureInitialized()` để đảm bảo engine Flutter sẵn sàng trước khi gọi plugin bất đồng bộ.
  2. Khởi tạo Firebase bằng `await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)` trỏ tới project `hddshop-bea07` (hỗ trợ cấu hình Web, Android và placeholder iOS trong `lib/firebase_options.dart`).
  3. Trên nền tảng Web (`if (kIsWeb)`), cấu hình `FirebaseFirestore.instance.settings = const Settings(webExperimentalForceLongPolling: true)` nhằm tăng độ ổn định của kết nối realtime qua tường lửa/proxy doanh nghiệp.
  4. Bọc toàn bộ ứng dụng trong `ProviderScope(child: DHHShopApp())` để kích hoạt Riverpod.
- **`lib/app.dart`:**
  - `DHHShopApp` kế thừa `ConsumerWidget`, lắng nghe `routerProvider` và trả về `MaterialApp.router`:
    - `title`: `'DHHShop'`
    - `debugShowCheckedModeBanner`: `false`
    - `theme`: `AppTokens.light()`, `darkTheme`: `AppTokens.dark()`
    - `themeMode`: `ThemeMode.light` (mặc định giao diện sáng Stitch "Tech Commerce Minimal", đã chuẩn bị sẵn `darkTheme` đầy đủ).
    - `routerConfig`: `router`

#### 1.4.2. Cấu hình biến môi trường lúc biên dịch (`lib/core/app_config.dart`)

Các tham số nhạy cảm hoặc phụ thuộc môi trường được đọc qua `String.fromEnvironment` (`--dart-define`) và đều có `defaultValue` an toàn để chạy trực tiếp bằng `flutter run` / `flutter build web`:

| Hằng số | Biến `--dart-define` | Giá trị mặc định | Mục đích sử dụng |
| :--- | :--- | :--- | :--- |
| `resetContinueUrl` | `RESET_CONTINUE_URL` | `'https://hddshop-bea07.web.app/'` | URL tuyệt đối trong Authorized Domains của Firebase Auth để gửi link đặt lại mật khẩu (`?oobCode=...`, hết hạn sau 1 giờ, dùng 1 lần). |
| `geminiApiKey` | `GEMINI_API_KEY` | `''` (chuỗi rỗng) | API key dự phòng cho Chatbot Gemini nếu `settings/chatbot.api_key` chưa cấu hình; nếu cả hai đều rỗng, chatbot chuyển sang chế độ fallback rule-based. |
| `geminiModel` | `GEMINI_MODEL` | `'gemini-2.0-flash'` | Tên model Gemini mặc định ở tầng config; ở tầng cấu hình động `settings/chatbot`, `ChatbotSettings.sanitizeModel()` chuẩn hoá các model cũ (`gemini-2.0-flash`, `gemini-1.5-*`, `gemini-pro`) về `gemini-3.5-flash-lite`. |

*(Ngoài ra, `StoreSettings` trong `lib/models/store_settings.dart` cũng hỗ trợ đọc biến `--dart-define=SEPAY_API_KEY` làm giá trị dự phòng khi `settings/store.sepay_api_key` chưa được thiết lập trên Firestore.)*

#### 1.4.3. Firebase Providers (`lib/core/firebase_providers.dart`)

Để tách biệt phụ thuộc Firebase khỏi UI/logic và dễ dàng mock trong Unit/Widget Test, toàn bộ kết nối Firebase được cấp phát qua 3 Riverpod Provider:

- `firebaseAuthProvider`: `Provider<FirebaseAuth>` trả về `FirebaseAuth.instance`.
- `firestoreProvider`: `Provider<FirebaseFirestore>` trả về `FirebaseFirestore.instance`.
- `authStateProvider`: `StreamProvider<User?>` lắng nghe `firebaseAuthProvider.authStateChanges()` (`null` = chưa đăng nhập).

### 1.5. Đặc thù kiến trúc kỹ thuật trên gói Firebase Spark

Do vận hành trên gói **Firebase Spark (miễn phí)** không có Cloud Functions và Cloud Storage ở production, kiến trúc DHHShop áp dụng các quyết định thiết kế đặc thù sau:

1. **Firestore Security Rules là tầng bảo vệ duy nhất:** Mọi ràng buộc toàn vẹn dữ liệu (tổng tiền đơn hàng, bất biến tồn kho `Δavailable == Δon_hand − Δreserved`, state machine 6 bước của đơn hàng, chống leo thang đặc quyền, bất biến lịch sử và audit log) được cưỡng chế trực tiếp tại `firestore.rules`.
2. **Phân quyền dựa trên Document (`users/{uid}.role`) thay vì Custom Claims:** Vì Custom Claims yêu cầu Firebase Admin SDK (backend), cả `RouteGuardNotifier` phía client và hàm `role()` trong `firestore.rules` cùng đọc một nguồn sự thật duy nhất tại `users/{uid}.role`.
3. **Lưu trữ ảnh Base64 trong Firestore:** Thay thế Cloud Storage bằng chuỗi ảnh JPEG nén Base64 (`image_data`, `image_data_2`, `images`), giới hạn tối đa **700.000 ký tự** (~700 KB) ngay tại `firestore.rules` để không vượt ngưỡng 1 MiB/document của Firestore.
4. **Tính nguyên tử (Atomicity) bằng `WriteBatch` & `runChunkedBatches`:** Các thao tác đa bảng (đặt đơn + tạo items + ghi history + xoá giỏ hàng; hoặc cập nhật đơn + trừ tồn kho + ghi `stock_movements` + ghi `payments`) được gom trong cùng một `WriteBatch` (hoặc chia lô tối đa 400 ops/batch qua `runChunkedBatches()` trong `repository_helpers.dart`).
5. **Hash Routing + Bắt `oobCode` đặt lại mật khẩu:** App không bật `usePathUrlStrategy`, nên URL từ email Firebase có dạng `https://hddshop-bea07.web.app/?oobCode=...` sẽ vào `/` với `oobCode` nằm ở `Uri.base.queryParameters`. `routerProvider` tự bắt tham số này một lần (`resetLinkHandled`) và chuyển hướng tới `/reset-password?oobCode=...`.

### 1.6. Sơ đồ kiến trúc tổng thể hệ thống

```mermaid
flowchart TD
    subgraph Client["Tầng Ứng dụng Flutter (Web & Android)"]
        UI["Giao diện Người dùng (Material 3 / Stitch UI)"]
        Router["GoRouter + RouteGuardNotifier + RouteGuardPolicy"]
        State["Riverpod 3 Providers & Notifiers"]
        Repos["Tầng Repository (Catalog, Cart, Order, Seller, Admin)"]
        Services["Dịch vụ Tích hợp (VietQR EMVCo, SePayService, GeminiChatService)"]
    end

    subgraph Firebase["Nền tảng Firebase (Project: hddshop-bea07 - Spark Plan)"]
        Hosting["Firebase Hosting (build/web SPA)"]
        Auth["Firebase Authentication (Email/Password + oobCode)"]
        Rules["Firestore Security Rules (Tầng Kiểm tra Duy nhất)"]
        FS[("Cloud Firestore (18+ Entity / 6 Nhóm A-F)")]
    end

    subgraph External["Dịch vụ Bên ngoài"]
        Gemini["Google Gemini API (LLM + RAG Catalog)"]
        SePay["SePay Transaction API (Đối soát VietQR)"]
    end

    Hosting -->|"Phân phối ứng dụng Web"| UI
    UI --> Router
    Router -->|"Lắng nghe auth + users/uid.role"| State
    UI --> State
    State --> Repos
    State --> Services
    Repos -->|"SDK + LongPolling (Web)"| Rules
    Rules -->|"Kiểm tra quyền & Bất biến"| FS
    State -->|"authStateChanges()"| Auth
    Services -->|"HTTPS POST (JSON)"| Gemini
    Services -->|"HTTPS GET (API Token)"| SePay
```

---

## CHƯƠNG 2: HỆ THỐNG THIẾT KẾ UI & ĐIỀU HƯỚNG / PHÂN QUYỀN ROUTE

### 2.1. Hệ thống Design Tokens (`lib/core/theme.dart`)

Giao diện DHHShop được thiết kế theo ngôn ngữ **Stitch "Tech Commerce Minimal"** trên nền Material 3 (`useMaterial3: true`), kết hợp giữ tương thích với bộ token nguyên mẫu (legacy).

#### 2.1.1. Bảng màu toàn hệ thống (`AppColors`)

Tất cả 56 hằng số màu được định nghĩa tập trung trong `abstract final class AppColors`:

| Nhóm màu | Token | Mã Hex | Ứng dụng thực tế |
| :--- | :--- | :--- | :--- |
| **Brand Ramp** | `brand50` | `#EFF6FF` | Nền nhấn xanh rất nhạt |
| | `brand100` | `#DBEAFE` | Nền highlight xanh nhạt |
| | `brand200` | `#BFDBFE` | Viền nhấn / màu phụ Dark Mode |
| | `brand500` | `#3B82F6` | Màu chính Dark Mode (`_darkScheme.primary`) |
| | `brand600` | `#1D4ED8` | Màu chính Light Mode (`_lightScheme.primary`) |
| | `brand700` | `#1E40AF` | `primaryContainer` trong Dark Mode |
| | `brand800` | `#1E3A8A` | Xanh đậm tương tác |
| **OK (Thành công / Còn hàng)** | `okLight` | `#DCFCE7` | Nền chip thành công / còn hàng |
| | `okDark` | `#15803D` | Chữ trên nền `okLight` |
| | `ok` | `#16A34A` | Màu trạng thái hoàn thành chuẩn |
| **WARN (Cảnh báo / Sắp hết)** | `warnLight` | `#FEF3C7` | Nền chip cảnh báo / chờ xử lý |
| | `warnDark` | `#A16207` | Chữ cảnh báo đậm |
| | `warn` | `#F59E0B` | Màu trạng thái cảnh báo chuẩn |
| **ERR (Lỗi / Hết hàng / Huỷ)** | `errLight` | `#FEE2E2` | Nền cảnh báo lỗi |
| | `errDark` | `#B91C1C` | Màu lỗi chính (`_lightScheme.error`) |
| | `err` | `#DC2626` | Màu trạng thái lỗi chuẩn |
| **INFO (Đang xử lý)** | `infoLight` | `#DBEAFE` | Nền chip thông tin / đang xử lý |
| | `infoDark` | `#1D4ED8` | Chữ thông tin đậm |
| **Ink (Thang màu chữ)** | `ink1` | `#0F172A` | Chữ tiêu đề đậm nhất (Slate 900) |
| | `ink2` | `#334155` | Chữ nội dung chính (Slate 700) |
| | `ink3` | `#64748B` | Chữ phụ, chú thích (Slate 500) |
| | `ink4` | `#94A3B8` | Chữ mờ, dấu ba chấm phân trang (Slate 400) |
| **Line & Nền cơ bản** | `line` | `#E2E8F0` | Viền thẻ, đường kẻ phân cách (`DividerTheme`) |
| | `line2` | `#CBD5E1` | Viền ô nhập liệu (`enabledBorder`) |
| | `bg` | `#FAF8FF` | Màu nền Scaffold mặc định |
| | `card` | `#FFFFFF` | Nền trắng tinh cho thẻ, AppBar, Dialog |
| **Status Canceled** | `statusCanceledBg` | `#F1F5F9` | Nền chip đơn hàng đã huỷ |
| | `statusCanceledFg` | `#64748B` | Chữ chip đơn hàng đã huỷ |
| **Stitch Surface Hierarchy** | `canvas` | `#FAF8FF` | Bề mặt nền tổng thể |
| | `surfaceLow` | `#F2F3FF` | Nền thanh lọc, thanh phân trang, icon trống |
| | `surfaceContainer` | `#EAEDFF` | Khung chứa trung gian |
| | `surfaceHigh` | `#E2E7FF` | Khung chứa nhấn mạnh mức cao |
| | `surfaceHighest` | `#DAE2FD` | `surfaceContainerHighest` của Light Scheme |
| | `surfaceDim` | `#D2D9F4` | Bề mặt tối hơn cho phân cấp sâu |
| | `inverseSurface` | `#283044` | Bề mặt đảo ngược (tooltip, bar tối) |
| | `inverseOnSurface` | `#EEF0FF` | Chữ trên bề mặt đảo ngược |
| **Stitch Content & Outline** | `onSurface` | `#131B2E` | Màu chữ chính trên nền sáng |
| | `onSurfaceVariant` | `#444653` | Màu chữ phụ trên nền sáng |
| | `outline` | `#757684` | Đường viền đậm, icon trợ giúp, badge chưa chọn |
| | `outlineVariant` | `#C4C5D5` | Viền mặc định ô nhập liệu |
| **Primary & Tertiary Navy** | `navyPrimary` | `#00288E` | Màu xanh navy chủ đạo Stitch (focus border, nút chính, chip đang chọn) |
| | `primaryFixed` | `#DDE1FF` | `primaryContainer` Light Scheme |
| | `onPrimaryFixed` | `#001453` | `onPrimaryContainer` Light Scheme |
| | `tertiary` | `#002E81` | Xanh navy bậc ba |
| | `tertiaryContainer` | `#0042B2` | Container xanh navy bậc ba |
| **Promotional Flame / Orange** | `flame` | `#A73A00` | Màu phụ Light Scheme (`secondary`), điểm nhấn khuyến mãi |
| | `flameBright` | `#FD651E` | Cam rực cho Flash Sale / CTA nổi bật |
| | `flameSoft` | `#FFDBCE` | `secondaryContainer` Light Scheme |
| | `onFlameSoft` | `#571A00` | `onSecondaryContainer` Light Scheme |
| **Semantic Stitch Badges** | `emerald` | `#059669` | Xanh ngọc lục bảo (SnackBar thành công, badge tích cực) |
| | `emeraldBg` | `#ECFDF5` | Nền xanh ngọc nhạt |
| | `amberWarn` | `#D97706` | Cam hổ phách cảnh báo |
| | `amberBg` | `#FFFBEB` | Nền hổ phách nhạt |
| | `crimson` | `#BA1A1A` | Đỏ thẫm (SnackBar lỗi, nút huỷ/xoá destructive, `AppErrorState`) |
| | `crimsonBg` | `#FFDAD6` | Nền đỏ nhạt (`errorContainer`) |
| | `onCrimsonBg` | `#93000A` | Chữ trên nền `crimsonBg` (`onErrorContainer`) |

#### 2.1.2. Typography, Khoảng cách, Bo góc, Bóng đổ & ThemeData (`AppTokens`)

| Danh mục | Token / Thuộc tính | Giá trị | Ghi chú |
| :--- | :--- | :--- | :--- |
| **Typography** | `AppTokens.fontFamily` | `'Plus Jakarta Sans'` | Áp dụng toàn cục cho cả `ThemeData.light()` và `ThemeData.dark()` |
| **Spacing** | `space4`, `space8`, `space12`, `space16`, `space24` | `4`, `8`, `12`, `16`, `24` (dp) | Thang lưới 4pt thống nhất |
| **Border Radius** | `radiusSmall`, `radiusMedium`, `radiusLarge` | `9`, `12`, `14` (dp) | `9` cho input/button/tab; `12` cho card; `14` cho container lớn |
| **Touch Target** | `minTapTarget` | `56` (dp) | Vùng chạm tối thiểu trên thiết bị di động |
| **Elevation / Shadow** | `cardShadow` / `cardShadows` | `BoxShadow(color: #0A000000, blurRadius: 8, offset: (0, 1))` | Bóng đổ siêu nhẹ 4% đen kết hợp viền `1px` `AppColors.line` |
| **Page Transitions** | `_pageTransitionsTheme` | Android: `ZoomPageTransitionsBuilder`<br>iOS/macOS: `CupertinoPageTransitionsBuilder` | Hiệu ứng chuyển trang chuẩn từng hệ điều hành |

**Cấu hình thành phần trong `AppTokens.light()`:**
- **`scaffoldBackgroundColor`:** `AppColors.bg` (`#FAF8FF`).
- **`AppBarTheme`:** Nền `AppColors.card`, chữ `AppColors.onSurface`, `surfaceTintColor: Colors.transparent`, `elevation: 0`, `centerTitle: true`.
- **`CardThemeData`:** Nền `AppColors.card`, `elevation: 0`, bo góc `12`, viền `AppColors.line`.
- **`InputDecorationTheme`:** `filled: true`, `fillColor: AppColors.card`, bo góc `9`; viền mặc định `outlineVariant`, `enabledBorder` màu `line2`, `focusedBorder` màu `navyPrimary` dày `1.5`.
- **`FilledButtonThemeData`:** Chiều cao tối thiểu `48`, bo góc `9`.
- **`ChipTheme`:** Hình viên thuốc (`borderRadius: 999`).
- **`DividerThemeData`:** Màu `AppColors.line`, `space: 1`.

**Cấu hình `AppTokens.dark()`:** Sử dụng `_darkScheme` (nền Scaffold `#0F172A`, bề mặt Card/AppBar `#1E293B`, viền `#334155`, màu chính `brand500` `#3B82F6`, lỗi `#FCA5A5`), sẵn sàng khi bật chế độ tối.

---

### 2.2. Thư viện Reusable UI Components

#### 2.2.1. Thành phần dùng chung toàn hệ thống (`lib/core/widgets/app_ui_components.dart`)

| Widget / Helper | Mô tả & Công dụng | Tham số chính | Hành vi nổi bật |
| :--- | :--- | :--- | :--- |
| **`AppMetricCard`** | Thẻ KPI / chỉ số thống kê cho Admin & Seller Dashboard | `title`, `value`, `icon`, `color`, `width`, `subtitle`, `subtitleColor`, `tooltip`, `iconBgColor`, `valueColor`, `onTap`, `valueFirst`, `iconOnRight` | Hỗ trợ 2 bố cục (icon trái hoặc icon phải), `FittedBox(scaleDown)` chống tràn số tiền lớn, `Tooltip` chạm mở giải thích công thức KPI, tương tác `InkWell` khi có `onTap`. |
| **`AppFilterChip`** | Chip lọc trạng thái dạng viên thuốc có badge đếm số | `label`, `isSelected`, `onTap`, `count`, `selectedColor` | Mặc định chọn nền `navyPrimary` chữ trắng; nếu truyền `selectedColor`, dùng nền alpha `0.12` kèm viền `1.5px` màu nhấn và badge tròn hiển thị `count`. |
| **`AppTabButton`** | Nút tab phân đoạn trong thanh chuyển tab (Break-Glass, Content, Settings) | `title`, `icon`, `isSelected`, `onTap`, `activeIconColor`, `expanded` | Tab đang chọn có nền trắng, viền `AppColors.line`, bóng `cardShadows` và chữ đậm `w700`; hỗ trợ bọc `Expanded` mặc định. |
| **`AppPaginationBar`** | Thanh phân trang responsive kèm tiện ích cắt trang tĩnh `AppPaginationBar.slice<T>()` | `currentPage`, `totalPages`, `totalItems`, `startIndex`, `endIndex`, `onPageChanged`, `itemLabel`, `pageSize` (`20`), `showPageNumbers`, `showEdgeButtons` | Tự động thu gọn ở `< 520px` (`isCompact`); hàm `slice<T>(source, page, pageSize)` tự clamp biên trang an toàn; hỗ trợ hiển thị số trang có dấu `...` (`maxNeighbors`: 1 trên compact, 2 trên desktop). |
| **`AppSearchFilterHeader`** | Khung tìm kiếm kết hợp nút hành động và hàng chip lọc | `controller`, `hintText`, `onSearchChanged`, `onSearchSubmitted`, `trailing`, `filters`, `padding` | Responsive qua `LayoutBuilder`: dưới `560px` tự xếp dọc ô tìm kiếm và `trailing`; trên `560px` xếp ngang; `filters` tự động xuống dòng bằng `Wrap`. |
| **`AppLoadingState`** | Trạng thái đang tải dữ liệu chuẩn | `message` (tuỳ chọn) | `CircularProgressIndicator` màu `navyPrimary` căn giữa kèm dòng mô tả. |
| **`AppErrorState`** | Trạng thái báo lỗi chuẩn | `message`, `onRetry` (tuỳ chọn) | Icon tròn nền `crimsonBg` / `crimson`, thông báo lỗi và nút `OutlinedButton.icon('Thử lại')`. |
| **`AppEmptyState`** | Trạng thái danh sách rỗng chuẩn | `icon`, `title`, `subtitle`, `action` | Icon tròn nền `surfaceLow` / `navyPrimary`, tiêu đề, mô tả phụ và widget CTA tuỳ chọn. |
| **`AppFeedback`** | Tiện ích tĩnh hiển thị phản hồi & hộp thoại xác nhận | `showSnackBar(context, message, isError, backgroundColor, duration)`<br>`confirmDialog(context, title, message, confirmLabel, cancelLabel, isDestructive, icon, extraContent)` | `showSnackBar` kiểm tra `context.mounted`, ẩn snackbar cũ, mặc định nền `emerald` (thành công) hoặc `crimson` (lỗi). `confirmDialog` giới hạn `maxWidth: 460`, cuộn được, đổi màu nút sang `crimson` khi `isDestructive = true`. |

#### 2.2.2. Thành phần dùng chung phân hệ Khách hàng (`lib/features/shell/customer_ui.dart`)

| Widget | Mô tả & Công dụng | Tham số chính |
| :--- | :--- | :--- |
| **`CustomerCard`** | Khung thẻ trắng chuẩn Stitch cho Storefront, Cart, Checkout, Account, Orders | `title`, `trailing`, `child`, `padding` (`18`), `margin`, `radius` (`12`), `color` (trắng), `borderColor` (`line`), `boxShadow`. Tự vẽ tiêu đề + `Divider` khi có `title`. |
| **`CustomerKVRow`** | Dòng key-value căn hai đầu (tóm tắt tiền hàng, phí ship, tổng cộng, thông tin đơn) | `label`, `value`, `valueWidget`, `labelStyle`, `valueStyle`, `padding`. |
| **`CatalogErrorBox`** | Hộp báo lỗi / trạng thái trống dành riêng cho Home & Category | `title` (màu `crimson`), `detail`, `onRetry` (nút `Thử lại`), `margin`. |
| **`CustomerBadge`** | Huy hiệu trạng thái dạng pill (trạng thái đơn, phương thức TT, badge tài khoản) | `label`, `bgColor`, `fgColor`, `borderColor`, `icon`, `fontSize` (`11`), `radius` (`999`), `padding`, `fontWeight`, `letterSpacing`. |
| **`CustomerBanner`** | Khối thông báo nền màu có viền và icon (cảnh báo tồn kho, lưu ý chuyển khoản, khuyến mãi) | `bgColor`, `borderColor`, `child`, `icon`, `iconColor`, `padding`, `margin`, `radius` (`10`). |

---

### 2.3. Kiến trúc Điều hướng & Route Guard (`lib/core/router.dart`, `lib/core/route_guard_policy.dart`)

#### 2.3.1. Cơ chế phản ứng của `RouteGuardNotifier`

`RouteGuardNotifier` (kế thừa `ChangeNotifier`, cung cấp qua `routeGuardNotifierProvider` và `routeGuardProvider`) đồng bộ trạng thái xác thực và vai trò theo thời gian thực:

1. Khởi tạo với `_decision = const RouteGuardDecision.unknown()` (chưa biết đã đăng nhập hay chưa) để giữ nguyên màn hình hiện tại, tránh hiện tượng nháy chuyển hướng về `/login` khi tải trang.
2. Lắng nghe `firebaseAuthProvider.authStateChanges()`:
   - Khi `user == null`: Huỷ subscription Firestore cũ, phát `RouteGuardDecision.signedOut()` và gọi `notifyListeners()`.
   - Khi `user != null`: Đăng ký stream tới `users/{user.uid}.snapshots()`. Mỗi khi document cập nhật, phân tích `UserProfile.fromFirestore(user.uid, doc.data() ?? {}).role`, phát `RouteGuardDecision.signedIn(role)` và gọi `notifyListeners()`.
3. `GoRouter` gắn `refreshListenable: guardNotifier`. Bất cứ khi nào người dùng đăng nhập, đăng xuất hoặc bị Admin thay đổi vai trò từ xa, `GoRouter` tự động chạy lại hàm `redirect` ngay lập tức.

#### 2.3.2. Xử lý liên kết đặt lại mật khẩu trên Web (`oobCode`)

Trước khi kiểm tra `RouteGuardPolicy`, hàm `redirect` của `GoRouter` kiểm tra liên kết đặt lại mật khẩu từ email Firebase:
- Khi `kIsWeb` là `true`, đọc `Uri.base.queryParameters['oobCode']`.
- Nếu tồn tại `oobCode` hợp lệ, chưa xử lý (`!resetLinkHandled`) và chưa ở `/reset-password`, đặt `resetLinkHandled = true` và chuyển hướng sang `/reset-password?oobCode=<encoded>`.

#### 2.3.3. Chính sách phân quyền thuần `RouteGuardPolicy`

`RouteGuardPolicy` được tách thành lớp Dart thuần (không phụ thuộc Flutter/Firestore) để dễ viết Unit Test, với 3 trạng thái `RouteGuardStatus { unknown, signedOut, signedIn }`:

- **Danh sách `privatePaths` (Route riêng của khách hàng):**
  - `'/checkout'`, `'/qr'`, `'/order-success'`, `'/orders'`, `'/order/'`, `'/account'`.
- **Danh sách `roleGatedPaths` (Route yêu cầu vai trò quản trị/vận hành):**
  - `'/seller'` → `UserRole.seller`
  - `'/admin'` → `UserRole.admin`
- **Các hàm kiểm tra:**
  - `isPrivate(location)`: `true` nếu `location.startsWith(path)` với bất kỳ phần tử nào trong `privatePaths`.
  - `requiredRole(location)`: trả về `UserRole` tương ứng nếu `location.startsWith(key)` trong `roleGatedPaths`, ngược lại `null`.
  - `isPublic(location)`: `!isPrivate(location) && requiredRole(location) == null`.

**Thứ tự đánh giá chính xác trong `RouteGuardPolicy.redirect({decision, location})`:**

1. **`decision.status == RouteGuardStatus.unknown`**: Trả về `null` (đứng nguyên màn hình chờ dữ liệu Auth + Firestore).
2. **`decision.status == RouteGuardStatus.signedOut`**: Nếu `isPrivate(location) || requiredRole(location) != null` → chuyển về `'/login'`; ngược lại trả về `null` (cho phép xem route công khai).
3. **Đã đăng nhập mà truy cập `'/login'`**: Chuyển hướng về `'/'`.
4. **Truy cập route có `needRole = requiredRole(location) != null`**:
   - Nếu `decision.role == UserRole.admin`: Trả về `null` (**Admin là Super Admin**, được phép vào cả `/seller/*` và `/admin/*`).
   - Nếu `needRole != decision.role`: Đẩy về trang chủ của đúng vai trò hiện tại (`seller` → `'/seller'`, `admin` → `'/admin'`, còn lại → `'/'`).
5. **Truy cập `privatePaths` khi đã đăng nhập**:
   - Nếu `isPrivate(location) && !location.startsWith('/account') && decision.role != UserRole.customer` → chuyển về `'/'`.
   - *(Lưu ý quan trọng: Ngoại lệ `!location.startsWith('/account')` cho phép cả `seller` và `admin` truy cập trang `/account` để xem/sửa hồ sơ cá nhân, trong khi các màn mua sắm `/checkout`, `/qr`, `/order-success`, `/orders`, `/order/:orderId` chỉ dành cho `customer`.)*
6. **Mọi trường hợp còn lại**: Trả về `null` (cho phép ở lại route hiện tại).

#### 2.3.4. Danh mục đầy đủ toàn bộ Route trong `lib/core/router.dart`

| STT | Đường dẫn (`path`) | Màn hình (`Widget`) | Shell bọc ngoài | Quyền truy cập | Hành vi Redirect đặc biệt |
| :---: | :--- | :--- | :--- | :--- | :--- |
| 1 | `/login` | `AuthScreen` | Không (Standalone) | Guest | Đã đăng nhập → `/` |
| 2 | `/reset-password` | `ResetPasswordScreen` | Không (Standalone) | Công khai | Tự nhận `oobCode` từ query hoặc `Uri.base` |
| 3 | `/` | `HomeScreen` | `CustomerShell` | Công khai (Mọi vai trò) | `initialLocation` của app |
| 4 | `/category` | `CategoryScreen` | `CustomerShell` | Công khai | Hỗ trợ query lọc danh mục/tìm kiếm |
| 5 | `/product/:productId` | `ProductDetailScreen` | `CustomerShell` | Công khai | Truyền `productId` từ `pathParameters` |
| 6 | `/cart` | `CartScreen` | `CustomerShell` | Công khai | Guest dùng giỏ local; Customer đồng bộ Firestore |
| 7 | `/checkout` | `CheckoutScreen` | `CustomerShell` | Chỉ `customer` | Guest → `/login`; Seller/Admin → `/` |
| 8 | `/qr` | `QrPaymentScreen` | `CustomerShell` | Chỉ `customer` | Guest → `/login`; Seller/Admin → `/` |
| 9 | `/order-success` | `OrderSuccessScreen` | `CustomerShell` | Chỉ `customer` | Guest → `/login`; Seller/Admin → `/` |
| 10 | `/orders` | `OrdersScreen` | `CustomerShell` | Chỉ `customer` | Guest → `/login`; Seller/Admin → `/` |
| 11 | `/order/:orderId` | `OrderDetailScreen` | `CustomerShell` | Chỉ `customer` | Guest → `/login`; Seller/Admin → `/` |
| 12 | `/account` | `AccountScreen` | `CustomerShell` | `customer`, `seller`, `admin` | Guest → `/login` (ngoại lệ cho phép mọi user đã đăng nhập) |
| 13 | `/chat` | `ChatScreen` | `CustomerShell` (`showChat: false`) | Công khai | Ẩn nút nổi Chatbot trên `CustomerShell` khi đang ở `/chat` |
| 14 | `/info` | *(Redirect)* | `CustomerShell` | Công khai | Redirect sang `/info/about` |
| 15 | `/info/:topic` | `InfoScreen` | `CustomerShell` | Công khai | `ValueKey(topic)`; mặc định `'about'`; 7 chủ đề tĩnh/động |
| 16 | `/seller` | *(Redirect)* | `SellerShell` | `seller`, `admin` | Redirect sang `/seller/dashboard`; Guest → `/login`; Customer → `/` |
| 17 | `/seller/dashboard` | `AdminDashboardScreen` | `SellerShell` | `seller`, `admin` | Guest → `/login`; Customer → `/` |
| 18 | `/seller/orders` | `SellerOrdersScreen` | `SellerShell` | `seller`, `admin` | Guest → `/login`; Customer → `/` |
| 19 | `/seller/products` | `SellerProductsScreen` | `SellerShell` | `seller`, `admin` | Guest → `/login`; Customer → `/` |
| 20 | `/seller/inventory` | `SellerInventoryScreen` | `SellerShell` | `seller`, `admin` | Guest → `/login`; Customer → `/` |
| 21 | `/seller/revenue` | `SellerRevenueScreen` | `SellerShell` | `seller`, `admin` | Guest → `/login`; Customer → `/` |
| 22 | `/admin` | *(Redirect)* | `SellerShell` | Chỉ `admin` | Redirect sang `/admin/dashboard`; Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 23 | `/admin/dashboard` | `AdminSystemOverviewScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 24 | `/admin/users` | `AdminUsersScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 25 | `/admin/categories` | `AdminCategoriesScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 26 | `/admin/invoices` | `AdminInvoicesScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 27 | `/admin/stores` | `AdminStoresScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 28 | `/admin/break-glass` | `AdminBreakGlassScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 29 | `/admin/content` | `AdminContentScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 30 | `/admin/settings` | `AdminSettingsScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |
| 31 | `/admin/audit-logs` | `AdminAuditLogsScreen` | `SellerShell` | Chỉ `admin` | Guest → `/login`; Seller → `/seller`; Customer → `/` |

---

## CHƯƠNG 3: CƠ SỞ DỮ LIỆU FIRESTORE, INDEXES & BẢO MẬT `firestore.rules`

Cơ sở dữ liệu Cloud Firestore của DHHShop được tổ chức theo **6 nhóm nghiệp vụ (A–F)**, bao quát toàn bộ thực thể định danh, cấu hình, catalog, kho, giỏ hàng, đơn hàng, thanh toán, hội thoại AI và nhật ký kiểm toán.

### 3.1. Chi tiết lược đồ các Collection & Subcollection

#### 3.1.1. Nhóm A — Định danh, phân quyền & cấu hình

**1. `users/{uid}`** (Model: `UserProfile` — `lib/models/user_profile.dart`)

| Trường (Field) | Kiểu dữ liệu | Bắt buộc / Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `role` | `string` | Bắt buộc; thuộc `['customer', 'seller', 'admin']`; tạo mới bắt buộc `'customer'` | Nguồn phân quyền duy nhất cho cả Route Guard và Security Rules |
| `display_name` | `string` | Tuỳ chọn (mặc định `''`) | Tên hiển thị của người dùng |
| `phone` | `string` | Tuỳ chọn (mặc định `''`) | Số điện thoại liên hệ |
| `email` | `string` | Bắt buộc khi tạo (`size() > 0`) | Địa chỉ email đăng nhập |
| `is_active` | `bool` | Bắt buộc `true` khi tạo | Trạng thái hoạt động (Admin có thể khoá/mở khoá) |
| `is_super_admin` | `bool` | Tuỳ chọn (mặc định `false`) | Cờ đánh dấu Root Admin bất khả xâm phạm (cùng `email == 'admin@demo.com'`) |
| `tier_override` | `string?` | Tuỳ chọn (`null` nếu rỗng) | Hạng thành viên được Admin ghi đè thủ công |
| `created_at` | `timestamp` | Bắt buộc `== request.time` khi tạo | Thời điểm tạo tài khoản |

**2. `users/{uid}/addresses/{addrId}`** (Sổ địa chỉ riêng của khách hàng)
- Lưu các địa chỉ giao hàng đã lưu của khách (`receiver_name`, `phone`, `address_line`, `district`, `city`, cờ mặc định). Chỉ chủ sở hữu (`isSelf(uid)`) được tạo/sửa/xoá; chủ sở hữu và `isStaff()` được đọc.

**3. `settings/{docId}`** (4 document cấu hình cố định, công khai quyền đọc `allow read: if true`, chỉ Admin ghi)

- **`settings/store`** (Model: `StoreSettings` — `lib/models/store_settings.dart`):

| Trường (Field) | Kiểu dữ liệu | Mặc định / Ghi chú | Mô tả |
| :--- | :--- | :--- | :--- |
| `name` | `string` | `''` | Tên cửa hàng hiển thị |
| `phone` | `string` | `''` | Hotline cửa hàng |
| `address` | `string` | `''` | Địa chỉ cửa hàng / kho bảo hành |
| `opening_hours` | `string` | `''` | Giờ mở cửa |
| `delivery_fee_flat` | `number` | `0` (preset seed: `35000`) | Phí giao hàng dự phòng khi không khớp `delivery_zones` |
| `bank_bin` | `string` | `''` | Mã BIN 6 chữ số ngân hàng (VD: `970436`, `970422`) để dựng VietQR |
| `bank_account_no` | `string` | `''` | Số tài khoản nhận chuyển khoản VietQR |
| `bank_account_name` | `string` | `''` | Tên chủ tài khoản ngân hàng |
| `sepay_api_key` | `string` | Fallback `--dart-define=SEPAY_API_KEY` | Token API SePay dùng đối soát tự động giao dịch VietQR |
| `about_intro` | `string` | `''` | Đoạn giới thiệu ở `/info/about` |
| `commitments` | `array<string>` | `[]` | Danh sách cam kết của DHHShop |
| `footer_description` | `string` | `''` | Mô tả ngắn ở cột 1 chân trang |
| `footer_badge` | `string` | `'🛡 Hàng chính hãng · tem bảo hành'` | Huy hiệu cam kết ở cột 4 chân trang |
| `show_map` | `bool` | `true` | Bật/tắt khung bản đồ ở Footer |
| `map_note` | `string` | `'Bản đồ sẽ được cập nhật.'` | Chú thích bản đồ ở Footer |
| `copyright` | `string` | `''` | Dòng bản quyền chân trang |
| `updated_at` | `timestamp?` | Server timestamp | Lần cập nhật gần nhất |

- **`settings/chatbot`** (Model: `ChatbotSettings` — `lib/models/chatbot_settings.dart`):

| Trường (Field) | Kiểu dữ liệu | Mặc định / Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `true` | Bật/tắt trợ lý AI trên toàn hệ thống |
| `api_key` | `string` | Fallback `GEMINI_API_KEY` | Khóa Gemini API lưu động trên Firestore |
| `model` | `string` | `'gemini-3.5-flash-lite'` | Tên model Gemini (tự sanitize các model cũ về `gemini-3.5-flash-lite`) |
| `temperature` | `number` | `0.7` (clamp `0.0` – `2.0`) | Độ sáng tạo câu trả lời của LLM |
| `rag_top_k` | `int` | `5` (clamp `1` – `20`) | Số sản phẩm tối đa đưa vào ngữ cảnh RAG |
| `welcome_message` | `string` | Lời chào DHHShop mặc định | Tin nhắn mở đầu khi khách mở khung chat |
| `suggestions` | `array<string>` | 4 câu hỏi gợi ý mẫu | Danh sách chip gợi ý nhanh cho khách |
| `system_prompt` | `string` | `''` | Chỉ dẫn hệ thống tuỳ biến do Admin biên tập |
| `updated_at` | `timestamp?` | Server timestamp | Thời điểm cập nhật gần nhất |

- **`settings/vouchers`** (Model: `VoucherSettings`, `VoucherItemConfig` — `lib/models/voucher_settings.dart`):

| Trường (Field) | Kiểu dữ liệu | Mặc định / Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `enabled` | `bool` | `true` | Bật/tắt tính năng mã giảm giá |
| `default_voucher_code` | `string?` | `'DHHFLASH2026'` | Mã voucher gợi ý mặc định |
| `items` | `array<map>` | 4 voucher mẫu (`DHHFLASH2026`, `DHHTECH250K`, `DHHPRO500K`, `DHHVIP1TR`) | Mỗi phần tử gồm: `code` (uppercase), `title`, `subtitle`, `badge`, `discount_amount` (`num`), `min_order_amount` (`num`), `enabled` (`bool`) |
| `updated_at` | `timestamp?` | Server timestamp | Thời điểm cập nhật gần nhất |

- **`settings/operations`** (Model: `OperationsSettings` — `lib/models/operations_settings.dart`):

| Trường (Field) | Kiểu dữ liệu | Mặc định / Clamp | Mô tả |
| :--- | :--- | :--- | :--- |
| `low_stock_threshold` | `int` | `5` (`1` – `1000`) | Ngưỡng cảnh báo sản phẩm sắp hết hàng |
| `allow_cod` | `bool` | `true` | Cho phép thanh toán tiền mặt khi nhận hàng (COD) |
| `allow_bank_transfer` | `bool` | `true` | Cho phép thanh toán chuyển khoản VietQR |
| `enable_vat_invoice` | `bool` | `true` | Cho phép khách yêu cầu xuất hoá đơn VAT khi checkout |
| `vat_rate_percent` | `number` | `10.0` (`0.0` – `100.0`) | Thuế suất GTGT (%) |
| `auto_cancel_unpaid_hours` | `int` | `24` (`1` – `720`) | Thời hạn tự huỷ đơn chưa thanh toán (giờ) |
| `max_cart_quantity_per_item` | `int` | `10` (`1` – `999`) | Giới hạn số lượng tối đa mỗi sản phẩm trong giỏ |
| `updated_at` | `timestamp?` | Server timestamp | Thời điểm cập nhật gần nhất |

**4. `careers/{careerId}`** (Model: `CareerItem`, `CareerRequirement` — `lib/models/career_item.dart`)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc | Mô tả |
| :--- | :--- | :--- | :--- |
| `title` | `string` | Bắt buộc (`size() > 0`) | Tên vị trí tuyển dụng |
| `pay` | `string` | Mặc định `'Thỏa thuận'` | Mức lương / đãi ngộ |
| `description` | `string` | Mặc định `''` | Mô tả công việc |
| `requirements` | `array<string>` | Mặc định `[]` | Yêu cầu ứng viên (hỗ trợ tiền tố `[x] ` biểu thị điều kiện loại trừ / dấu ✗ đỏ) |
| `status` | `string` | `'active'` hoặc `'paused'` | Trạng thái đang tuyển hoặc tạm dừng |
| `created_at`, `updated_at` | `timestamp?` | Tuỳ chọn | Thời điểm tạo và cập nhật |

**5. `stores/{storeId}`** (Model: `StoreItem` — `lib/models/store_item.dart`)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc / Mặc định | Mô tả |
| :--- | :--- | :--- | :--- |
| `name` | `string` | Bắt buộc (`size() > 0`) | Tên cửa hàng / chi nhánh |
| `code` | `string` | `''` | Mã chi nhánh |
| `phone` | `string` | `''` | Số điện thoại chi nhánh |
| `address` | `string` | `''` | Địa chỉ chi nhánh |
| `opening_hours` | `string` | `'08:00 - 21:30'` | Giờ hoạt động |
| `manager_name` | `string` | `''` | Tên quản lý cửa hàng |
| `is_active` | `bool` | `true` | Trạng thái hoạt động |
| `is_deleted` | `bool` | `false` | Cờ xoá mềm (hỗ trợ khôi phục) |
| `created_at`, `updated_at` | `timestamp?` | Tuỳ chọn | Thời điểm tạo và cập nhật |

**6. `delivery_zones/{zoneId}`** (docID dạng `{city}_{district}` chống trùng vùng, đọc trong `OrderRepository` & `AdminRepository`)

| Trường (Field) | Kiểu dữ liệu | Ghi chú | Mô tả |
| :--- | :--- | :--- | :--- |
| `name` | `string` | VD: `'Hà Nội (Nội thành)'` | Tên hiển thị đầy đủ của vùng |
| `city` | `string` | Bắt buộc có giá trị khi lọc active | Tỉnh / Thành phố |
| `district` | `string` | Có thể rỗng (`''` = toàn tỉnh) | Quận / Huyện / Khu vực |
| `fee` / `delivery_fee` | `number` | `>= 0` (VD: `0`, `15000`, `20000`, `25000`) | Phí vận chuyển áp dụng (ghi đồng thời hai field tương thích) |
| `is_active` | `bool` | `true` | Trạng thái áp dụng |
| `deleted_at` | `timestamp?` | `null` | Cờ xoá mềm |
| `updated_at` | `timestamp` | Server timestamp | Thời điểm cập nhật |

---

#### 3.1.2. Nhóm B — Catalog điện tử

**7. `categories/{catId}`** (Model: `Category` — `lib/models/category.dart`)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `name` | `string` | Bắt buộc, `1 <= size() <= 60` | Tên danh mục hiển thị trên storefront |
| `sort_order` | `int` | Nếu có phải là `int >= 0` | Thứ tự sắp xếp danh mục |
| `slug` | `string?` | Tuỳ chọn | Chuỗi URL thân thiện cho `/category?cat=<slug>` |
| `icon` | `string?` | Tuỳ chọn | Emoji icon hiển thị trên thanh điều hướng / carousel |
| `parent_id` | `string?` | Tuỳ chọn | Tham chiếu danh mục cha (menu 2 cấp) |
| `is_active` | `bool` | Mặc định `true` | Bật/tắt hiển thị trên storefront |
| `description` | `string?` | Tuỳ chọn | Mô tả ngắn danh mục |
| `image_data` | `string?` | Tuỳ chọn (fallback `image_url`, `thumbnail`) | Ảnh thumbnail danh mục (URL hoặc Base64) |

**8. `products/{productId}`** (Model: `Product`, `ProductOption`, `ProductOptionChoice` — `lib/models/product.dart`)

> **Lưu ý kiến trúc:** Document `products/{productId}` **tuyệt đối không chứa** các trường tồn kho (`stock_on_hand`, `stock_reserved`, `stock_available`). Tầng giao diện ghép `Product` với `InventoryStock` qua ViewModel `CatalogItem` (`lib/models/catalog_item.dart`).

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `name` | `string` | Bắt buộc, `1 <= size() <= 120` | Tên sản phẩm |
| `sku` | `string` | Bắt buộc, `1 <= size() <= 40` | Mã định danh SKU duy nhất |
| `price` | `number` | Bắt buộc, `>= 0` | Giá bán niêm yết cơ sở (VND) |
| `category_id` | `string` | Bắt buộc | ID tham chiếu tới `categories/{catId}` |
| `is_available` | `bool` | Bắt buộc | Trạng thái đang kinh doanh (hiển thị trên storefront) |
| `sort_order` | `int` | Tuỳ chọn (dùng cho Composite Index) | Thứ tự sắp xếp sản phẩm |
| `image_data` | `string?` | Nếu có: `string`, `size() <= 700000` | Ảnh chính Base64 (JPEG nén ≤ 700 KB) |
| `image_data_2` | `string?` | Tuỳ chọn | Ảnh phụ thứ 2 |
| `images` | `array<string>` | Tuỳ chọn | Danh sách toàn bộ ảnh minh hoạ |
| `description` | `string?` | Tuỳ chọn | Mô tả sản phẩm định dạng Markdown |
| `options` | `array<map>` | Tuỳ chọn | Danh sách nhóm biến thể `ProductOption` (`name`, `type`: `'color'\|'storage'\|'ram'\|'spec'`, `choices`: mảng `ProductOptionChoice` gồm `label`, `price_diff`, `image_data`) |

**9. `products/{productId}/specs/{specKey}`** (Model: `ProductSpec` — `lib/models/product_spec.dart`)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| *(docID)* `specKey` | `string` | Khóa thông số (`ram`, `rom`, `screen`, `battery`...) | Tên tiêu chí thông số kỹ thuật |
| `value` | `string` | Bắt buộc, `size() <= 120` | Giá trị thông số hiển thị trên trang chi tiết |

*(Ngoài dữ liệu Firestore, 7 trang thông tin cửa hàng `/info/:topic` — gồm `about`, `careers`, `contact`, `warranty`, `return7`, `payguide`, `track` — có cấu trúc fallback tĩnh `InfoTopicData` tại `lib/models/info_topic.dart` và tự động kết hợp dữ liệu động từ `settings/store` và `careers`.)*

---

#### 3.1.3. Nhóm C — Kho chung

**10. `inventory/{productId}`** (Model: `InventoryStock` — `lib/models/inventory_stock.dart`; docID = `productId`)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `stock_on_hand` | `int` | Bắt buộc `int >= 0` | Tổng số lượng hàng thực tế đang có trong kho |
| `stock_reserved` | `int` | Bắt buộc `int >= 0` và `<= stock_on_hand` | Số lượng hàng đang được giữ chỗ cho các đơn đã xác nhận |
| `stock_available` | `int` | Bắt buộc `int >= 0`; tạo mới `== on_hand - reserved`; cập nhật thoả mãn bất biến hiệu | Số lượng khả dụng có thể bán (`derived field`) |
| `updated_at` | `timestamp` | Bắt buộc `== request.time` | Thời điểm biến động tồn gần nhất |

**11. `stock_movements/{movementId}`** (Model: `StockMovement` — `lib/models/stock_movement.dart`; chỉ tạo mới, **bất biến**)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `product_id` | `string` | Bắt buộc | ID sản phẩm biến động tồn |
| `type` | `string` | Bắt buộc thuộc `['purchase', 'reserve', 'sale_online', 'adjustment', 'return', 'release']` | Loại nghiệp vụ biến động kho |
| `quantity` | `int` | Bắt buộc `int != 0` | Số lượng thay đổi (dương = tăng, âm = giảm) |
| `reason` | `string` | Bắt buộc `size() > 0` | Lý do nghiệp vụ bắt buộc để truy vết |
| `actor_id` | `string` | Bắt buộc `== request.auth.uid` | UID nhân viên/Admin thực hiện |
| `reference_id` | `string?` | Tuỳ chọn | Mã đơn hàng hoặc phiếu liên quan |
| `created_at` | `timestamp` | Bắt buộc `== request.time` | Thời điểm ghi nhận |

---

#### 3.1.4. Nhóm D — Giỏ hàng & Đơn online

**12. `users/{uid}/carts/active`** và Subcollection **`items/{productId}`** (`CartRepository`)
- Document cố định `carts/active` đảm bảo mỗi khách chỉ có đúng 1 giỏ hàng đang hoạt động.
- Subcollection `items/{productId}` (docID có thể là `productId` hoặc `productId::variantKey` chống trùng dòng hàng):

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `quantity` | `int` | Bắt buộc `int > 0` | Số lượng sản phẩm trong giỏ |
| `created_at` | `timestamp` | Bắt buộc `== request.time` | Thời điểm thêm/cập nhật dòng hàng |

**13. `orders/{orderId}`** (Model: `Order`, `ShippingInfo`, `InvoiceInfo` — `lib/models/order.dart`)
- `orderId` là **idempotency key** sinh một lần khi mở màn checkout (`OrderRepository.newOrderId()`), chống tạo trùng đơn khi khách bấm đặt hàng nhiều lần.
- Mã ngắn hiển thị và nội dung chuyển khoản: `shortCode = 'DHH' + id.substring(0, 8).toUpperCase()`.
- Cửa sổ thanh toán VietQR: `vietQrPaymentWindow = 15 phút`; cửa sổ đổi trả: `returnWindowDays = 7 ngày`.

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `user_id` | `string` | Bắt buộc `== request.auth.uid` khi tạo; bất biến sau khi tạo | UID khách hàng đặt đơn |
| `status` | `string` | Thuộc `['pending', 'confirmed', 'packing', 'shipped', 'delivered', 'completed', 'canceled']`; tạo mới bắt buộc `'pending'` | Trạng thái xử lý đơn hàng |
| `payment_method` | `string` | Thuộc `['cod', 'bank_transfer']` | Phương thức thanh toán |
| `payment_status` | `string` | Thuộc `['unpaid', 'paid', 'refunded']`; tạo mới bắt buộc `'unpaid'` | Trạng thái thanh toán |
| `subtotal` | `number` | `>= 0` | Tạm tính sau khi trừ giảm giá voucher |
| `delivery_fee` | `number` | `>= 0` | Phí vận chuyển |
| `total` | `number` | Bắt buộc `== subtotal + delivery_fee` | Tổng tiền thanh toán cuối cùng |
| `receiver_name` | `string` | Bắt buộc `size() > 0` | Họ tên người nhận |
| `phone` | `string` | Bắt buộc `string` | Số điện thoại nhận hàng |
| `address_line` | `string` | Bắt buộc `string` | Địa chỉ chi tiết |
| `district` | `string` | Bắt buộc `string` | Quận / Huyện |
| `city` | `string` | Bắt buộc `string` | Tỉnh / Thành phố |
| `note` | `string` | Tuỳ chọn | Ghi chú giao hàng |
| `item_count` | `int` | Tóm tắt hiển thị | Tổng số lượng sản phẩm trong đơn |
| `first_item_name` | `string` | Tóm tắt hiển thị | Tên sản phẩm đầu tiên (tránh đọc subcollection ở màn danh sách) |
| `voucher_code` | `string?` | Tuỳ chọn (uppercase) | Mã giảm giá đã áp dụng |
| `cancel_reason` | `string?` | Bắt buộc `size() > 0` khi `status == 'canceled'` | Lý do huỷ đơn |
| `canceled_by` | `string?` | Bắt buộc `== request.auth.uid` khi huỷ | UID người thực hiện huỷ |
| `return_requested` | `bool` | Mặc định `false` | Cờ khách đã gửi yêu cầu trả hàng/hoàn tiền 7 ngày |
| `return_reason` | `string?` | `1 <= size() <= 500` khi yêu cầu trả hàng | Lý do trả hàng / hoàn tiền |
| `return_requested_at` | `timestamp?` | `== request.time` khi gửi yêu cầu | Thời điểm gửi yêu cầu trả hàng |
| `invoice_required` | `bool` | Mặc định `false` | Khách có yêu cầu xuất hoá đơn VAT hay không |
| `tax_code`, `company_name`, `company_address`, `invoice_email` | `string` | Ghi khi `invoice_required == true` | Thông tin doanh nghiệp xuất hoá đơn GTGT |
| `invoice_issued`, `invoice_number`, `invoice_issued_at`, `invoice_issued_by` | `bool`, `string`, `timestamp?`, `string` | Do Admin cập nhật khi phát hành hoá đơn | Trạng thái và thông tin phát hành hoá đơn VAT |
| `created_at` | `timestamp` | Bắt buộc `== request.time` khi tạo; bất biến sau khi tạo | Thời điểm đặt đơn |
| `paid_at`, `delivered_at`, `updated_at` | `timestamp?` | Tuỳ chọn | Các mốc thời gian thanh toán, giao hàng, cập nhật |

**14. `orders/{orderId}/items/{productId}`** (Model: `OrderItem` — snapshot bất biến sau khi tạo)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `product_id` | `string` | Lưu kèm khi `itemKey` có biến thể (`pid::variant`) | ID gốc của sản phẩm |
| `product_name` | `string` | Bắt buộc `string` | Snapshot tên sản phẩm tại thời điểm đặt |
| `unit_price` | `number` | Bắt buộc `>= 0` | Snapshot đơn giá tại thời điểm đặt |
| `quantity` | `int` | Bắt buộc `int > 0` | Số lượng mua |

**15. `orders/{orderId}/history/{historyId}`** (Nhật ký chuyển trạng thái đơn hàng — **bất biến**)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `from_status` | `string` | Bắt buộc `string` (rỗng `''` lúc mới tạo đơn) | Trạng thái trước khi chuyển |
| `to_status` | `string` | Bắt buộc thuộc 7 trạng thái `OrderStatus` | Trạng thái đích |
| `actor_id` | `string` | Bắt buộc `== request.auth.uid` | UID người thực hiện chuyển trạng thái |
| `reason` | `string?` | Tuỳ chọn (bắt buộc khi huỷ/trả hàng) | Ghi chú / lý do chuyển trạng thái |
| `created_at` | `timestamp` | Bắt buộc `== request.time` | Thời điểm chuyển trạng thái |

---

#### 3.1.5. Nhóm E — Thanh toán

**16. `payments/{orderId}`** (docID = `orderId` đảm bảo quan hệ 1–1 với đơn hàng, chống ghi nhận thanh toán kép)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `order_id` | `string` | Bắt buộc `== orderId` | Tham chiếu mã đơn hàng |
| `method` | `string` | Thuộc `['cod', 'bank_transfer']` | Phương thức thanh toán |
| `status` | `string` | Thuộc `['pending', 'paid', 'refunded']` | Trạng thái giao dịch thanh toán |
| `amount` | `number` | Bắt buộc `>= 0` và `== orders/{orderId}.total` | Số tiền thanh toán khớp tuyệt đối với tổng đơn |
| `cod_collected_amount` | `number?` | Bắt buộc `> 0` khi `method == 'cod'` và `status == 'paid'` | Số tiền mặt thực thu khi giao hàng COD |
| `collected_by` | `string?` | Bắt buộc `== request.auth.uid` khi thu COD | UID nhân viên thu tiền COD |
| `collected_at` | `timestamp?` | Bắt buộc `== request.time` khi thu COD | Thời điểm thu tiền COD |
| `verified_by` | `string?` | Ghi khi xác nhận `bank_transfer` | UID nhân viên xác nhận chuyển khoản |
| `refund_reason` | `string?` | Bắt buộc `size() > 0` khi chuyển `paid -> refunded` | Lý do hoàn tiền để truy vết tài chính |
| `created_at` | `timestamp?` | Server timestamp | Thời điểm tạo bản ghi thanh toán |

---

#### 3.1.6. Nhóm F — Chatbot & Audit

**17. `chat_conversations/{convId}`** và Subcollection **`messages/{messageId}`**
- **`chat_conversations/{convId}`**: `user_id` (`string`, `== request.auth.uid`, bất biến), `status` (`'active'` khi tạo), `created_at` (`timestamp`).
- **`chat_conversations/{convId}/messages/{messageId}`** (bất biến — `allow update, delete: if false`):
  - `role`: `string` thuộc `['user', 'assistant', 'system']`.
  - `content`: `string`, `1 <= size() <= 4000`.
  - `conversation_id`: `string` (phục vụ index).
  - `created_at`: `timestamp` (`== request.time`).

**18. `audit_logs/{logId}`** (Model: `AuditLogEntry` — `lib/models/audit_log_entry.dart`; **tuyệt đối bất biến**, chỉ Admin đọc, Staff tạo)

| Trường (Field) | Kiểu dữ liệu | Ràng buộc Rules | Mô tả |
| :--- | :--- | :--- | :--- |
| `user_id` | `string` | Bắt buộc `== request.auth.uid` | UID nhân viên/Admin thực hiện hành động |
| `actor_email` | `string?` | Tuỳ chọn | Email người thực hiện (hiển thị nhanh trên UI Audit) |
| `action` | `string` | Bắt buộc `string` (VD: `delivery_zone.create`, `order.break_glass`...) | Mã hành động kiểm toán |
| `target_type` | `string` | Bắt buộc `string` (VD: `user`, `order`, `product`, `store`, `delivery_zone`) | Loại đối tượng bị tác động |
| `target_id` | `string` | Bắt buộc `string` | ID đối tượng bị tác động |
| `reason` | `string?` | Tuỳ chọn (bắt buộc với thao tác Break-Glass) | Lý do nghiệp vụ |
| `details` | `string?` | Tuỳ chọn | Mô tả chi tiết trước/sau thay đổi |
| `created_at` | `timestamp` | Bắt buộc `== request.time` | Dấu thời gian chính xác phía server |

---

### 3.2. Cấu hình Composite Indexes (`firestore.indexes.json`)

Hệ thống khai báo **10 Composite Indexes** (tất cả ở phạm vi `queryScope: "COLLECTION"`) nhằm đảm bảo hiệu năng truy vấn lọc kết hợp sắp xếp trên Firestore:

| STT | Collection Group | Trường 1 (Order) | Trường 2 (Order) | Truy vấn nghiệp vụ phục vụ |
| :---: | :--- | :--- | :--- | :--- |
| 1 | `products` | `is_available` (`ASC`) | `sort_order` (`ASC`) | Lấy danh sách sản phẩm đang bán sắp xếp theo thứ tự hiển thị storefront |
| 2 | `products` | `category_id` (`ASC`) | `is_available` (`ASC`) | Lọc sản phẩm đang kinh doanh theo từng danh mục |
| 3 | `stock_movements` | `product_id` (`ASC`) | `created_at` (`DESC`) | Tra cứu lịch sử nhập/xuất/điều chỉnh tồn kho mới nhất của một sản phẩm |
| 4 | `orders` | `status` (`ASC`) | `created_at` (`DESC`) | Seller/Admin lọc đơn hàng theo trạng thái xử lý, mới nhất lên đầu |
| 5 | `orders` | `user_id` (`ASC`) | `created_at` (`DESC`) | Khách hàng xem danh sách đơn hàng cá nhân (`myOrdersStream`), bắt buộc theo Rules |
| 6 | `orders` | `payment_status` (`ASC`) | `created_at` (`DESC`) | Lọc đơn theo trạng thái thanh toán (`unpaid` / `paid` / `refunded`) để đối soát |
| 7 | `chat_conversations` | `user_id` (`ASC`) | `created_at` (`DESC`) | Tải lịch sử hội thoại Chatbot của từng khách hàng |
| 8 | `messages` | `conversation_id` (`ASC`) | `created_at` (`ASC`) | Tải chuỗi tin nhắn theo thứ tự thời gian tăng dần trong một hội thoại |
| 9 | `audit_logs` | `user_id` (`ASC`) | `created_at` (`DESC`) | Admin lọc nhật ký kiểm toán theo nhân viên thực hiện |
| 10 | `audit_logs` | `action` (`ASC`) | `created_at` (`DESC`) | Admin lọc nhật ký kiểm toán theo loại hành động (VD: Break-Glass, sửa giá, phân quyền) |

---

### 3.3. Kiến trúc Bảo mật & Các Bất biến trong `firestore.rules`

File `firestore.rules` (phiên bản `rules_version = '2'`) sử dụng ngoặc đơn tường minh cho mọi biểu thức logic và thiết lập **từ chối mặc định** ở cuối file (`match /{document=**} { allow read, write: if false; }`).

#### 3.3.1. Hệ thống hàm Helper phân quyền & Bảo vệ Root Admin

- `signedIn()` → `request.auth != null`
- `isSelf(uid)` → `request.auth.uid == uid`
- `now()` → `request.time`
- `role()` → `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role`
- `isCustomer()` → `role() == 'customer'`
- `isAdmin()` → `role() == 'admin'`
- `isStaff()` → `role() in ['seller', 'admin']`
- `validRole(r)` → `r in ['customer', 'seller', 'admin']`
- `isRootAdminDoc(data)` → `('is_super_admin' in data && data.is_super_admin == true) || ('email' in data && data.email == 'admin@demo.com')`
- `isCallerRootAdmin()` → `isAdmin() && isRootAdminDoc(get(.../users/$(request.auth.uid)).data)`

**Quy tắc chống leo thang đặc quyền trên `users/{uid}`:**
1. **Khi đăng ký (`create`):** Chỉ tạo cho chính mình (`isSelf(uid)`), bắt buộc `role == 'customer'`, `email` không rỗng, `is_active == true`, `created_at == now()`. Chặn tuyệt đối hành vi tự tạo tài khoản `seller`/`admin`.
2. **Khi cập nhật (`update`):**
   - Người dùng tự sửa hồ sơ (`isSelf(uid)`): Bắt buộc giữ nguyên `role` và `is_active` (`request.resource.data.role == resource.data.role && request.resource.data.is_active == resource.data.is_active`).
   - Admin sửa tài khoản khác: Phải là `isAdmin()` (cố tình **không** dùng `isStaff()` để ngăn `seller` tự nâng quyền), không được tự sửa chính mình qua nhánh admin (`!isSelf(uid)`), không bao giờ được sửa Root Admin (`!isRootAdminDoc(resource.data)`), và chỉ Root Admin (`isCallerRootAdmin()`) mới được sửa tài khoản `admin` khác hoặc thăng cấp người dùng lên `admin`.
3. **Khi xoá (`delete`):** Chỉ `isAdmin()`, không tự xoá, không xoá Root Admin, và Admin phụ không được xoá Admin khác.

#### 3.3.2. Tách biệt `products` / `inventory` & Bất biến hiệu tồn kho

- **Chặn trộn tồn kho vào sản phẩm:** `validProduct()` kiểm tra `!request.resource.data.keys().hasAny(['stock_on_hand', 'stock_reserved', 'stock_available'])`. Việc tách riêng giúp tách biệt quyền sửa mô tả/giá sản phẩm với quy trình điều chỉnh tồn kho.
- **Kiểm tra định dạng `validStock()` trên `inventory/{productId}`:**
  - `stock_on_hand`, `stock_reserved`, `stock_available` đều là `int >= 0`.
  - `stock_reserved <= stock_on_hand`.
  - `updated_at == now()`.
- **Bất biến khởi tạo (`create`):** `stock_available == stock_on_hand - stock_reserved`.
- **Bất biến hiệu (`availableFollowsDelta()`) khi `update`:**
  $$\Delta\text{available} = \Delta\text{on\_hand} - \Delta\text{reserved}$$
  ```cel
  request.resource.data.stock_available - resource.data.stock_available
    == (request.resource.data.stock_on_hand - resource.data.stock_on_hand)
     - (request.resource.data.stock_reserved - resource.data.stock_reserved)
  ```
  Bất biến này thoả mãn mọi nghiệp vụ hợp lệ:
  - Nhập kho (`+q`): $\Delta\text{on\_hand} = +q,\ \Delta\text{reserved} = 0 \Rightarrow \Delta\text{available} = +q$.
  - Giữ chỗ (`reserve +q`): $\Delta\text{on\_hand} = 0,\ \Delta\text{reserved} = +q \Rightarrow \Delta\text{available} = -q$.
  - Xuất bán (`sale_online / deduct +q`): $\Delta\text{on\_hand} = -q,\ \Delta\text{reserved} = -q \Rightarrow \Delta\text{available} = 0$.
  - Huỷ giữ chỗ (`release +q`): $\Delta\text{on\_hand} = 0,\ \Delta\text{reserved} = -q \Rightarrow \Delta\text{available} = +q$.
  Nhờ đó, mọi nỗ lực bơm ảo `stock_available` để lách chống oversell đều bị chặn ngay tại Firestore.
- **Giới hạn kiến trúc đã ghi nhận & bù trừ:** Vì logic nằm ở client (gói Spark), Security Rules kiểm tra được mối quan hệ toán học giữa 3 trường nhưng không xác minh được số lượng nhập tay của nhân viên có khớp thực tế hay không. Hệ thống bù trừ bằng hai lớp kiểm soát: (1) mọi biến động kho bắt buộc ghi dòng `stock_movements` có `reason` + `actor_id` không thể sửa/xoá, và (2) Admin đối chiếu qua `audit_logs` bất biến.

#### 3.3.3. Các hàm bảo vệ vòng đời Đơn hàng (`orders/{orderId}`)

| Hàm / Quy tắc trong `firestore.rules` | Điều kiện cưỡng chế chính xác | Mục đích chống gian lận |
| :--- | :--- | :--- |
| **`validOrder()`** | `user_id` là string; `status` thuộc 7 giá trị hợp lệ; `payment_method` ∈ `['cod', 'bank_transfer']`; `payment_status` ∈ `['unpaid', 'paid', 'refunded']`; `subtotal >= 0`, `delivery_fee >= 0`, **`total == subtotal + delivery_fee`**; `receiver_name.size() > 0`; `phone`, `address_line`, `district`, `city` là string. | Chặn sửa lệch tổng tiền thanh toán hoặc ghi thiếu thông tin giao hàng. |
| **`cancelHasReason()`** | Nếu `status == 'canceled'` thì bắt buộc `cancel_reason.size() > 0` và `canceled_by == request.auth.uid`. | Cấm huỷ đơn im lặng, đảm bảo truy vết người huỷ. |
| **`validTransition(from, to)`** | `pending -> [confirmed, canceled]`<br>`confirmed -> [packing, canceled]`<br>`packing -> [shipped, canceled]`<br>`shipped -> [delivered, canceled]`<br>`delivered -> completed`<br>hoặc `from == to` (cập nhật trường khác). | Cưỡng chế đúng máy trạng thái 6 bước; không cho nhảy cóc bước hoặc đảo ngược đơn đã hoàn tất/huỷ. |
| **`customerFieldsUntouched()`** | `!diff(resource.data).affectedKeys().hasAny(['payment_status', 'total', 'subtotal', 'delivery_fee'])`. | Khi khách tự huỷ đơn `pending`, cấm sửa đổi mọi trường tài chính và trạng thái thanh toán. |
| **`customerConfirmVietQR()`** | `isCustomer()`, đúng chủ đơn, `payment_method == 'bank_transfer'`, đang `unpaid -> paid`, `status != 'canceled'` và giữ nguyên `status`, **chỉ được sửa** các khóa `['payment_status', 'paid_at', 'updated_at']` (tuyệt đối không chạm `total`, `subtotal`, `delivery_fee`, `payment_method`, `status`, `user_id`, `created_at`), `paid_at` & `updated_at` là timestamp. | Cho phép client chốt trạng thái đã thanh toán khi đối soát SePay thành công mà không mở lỗ hổng sửa tiền hoặc chuyển trạng thái đơn. |
| **`customerRequestReturn()`** | `isCustomer()`, đúng chủ đơn, `status in ['delivered', 'completed']`, `payment_status == 'paid'`, chưa từng gửi yêu cầu (`return_requested == false` hoặc chưa tồn tại), đặt `return_requested == true`, `1 <= return_reason.size() <= 500`, giữ nguyên `status` và `payment_status`, **chỉ được sửa** `['return_requested', 'return_reason', 'return_requested_at', 'updated_at']`, timestamp `== now()`. | Bảo vệ luồng yêu cầu trả hàng/hoàn tiền 7 ngày, ngăn gửi lặp hoặc sửa dữ liệu tài chính. |
| **Chống sửa nguồn gốc & Cấm xoá** | Khi `update`: bắt buộc `created_at == resource.data.created_at` và `user_id == resource.data.user_id`. `allow delete: if false`. | Không thể đổi chủ đơn, sửa ngày đặt đơn hay xoá dấu vết đơn hàng. |
| **Quyền Break-Glass của Admin** | Ở nhánh `allow update`: `isAdmin() \|\| (isStaff() && validTransition(...))`. | `seller` bị ràng buộc chặt bởi `validTransition()`, trong khi `admin` có quyền Break-Glass can thiệp ngoại lệ (vẫn phải thoả mãn `validOrder()`, `cancelHasReason()`, bất biến `created_at`/`user_id` và đi kèm ghi `audit_logs` ở tầng ứng dụng). |
| **Batch tạo đơn với `getAfter()`** | `orders/{orderId}/items/{productId}` và `history/{historyId}` dùng `getAfter(/databases/$(database)/documents/orders/$(orderId))` khi `create`. | Cho phép ghi đồng thời đơn hàng + dòng hàng + lịch sử đầu tiên trong cùng 1 `WriteBatch` khi đơn mới tạo ở trạng thái `pending`. |

#### 3.3.4. Quy tắc Thanh toán (`payments/{orderId}`) & Tính bất biến dữ liệu chứng cứ

1. **Chống thanh toán kép & sai lệch số tiền (`payments/{orderId}`):**
   - `docID == orderId` kết hợp `validPayment()` kiểm tra `amount == orders/{orderId}.total`.
   - **`codHasProof()`:** Với đơn `cod` chuyển sang `paid`, bắt buộc có `cod_collected_amount > 0`, `collected_by == request.auth.uid`, và `collected_at == now()` — đảm bảo không có đơn COD đã giao mà thiếu chứng từ người thu tiền.
   - **Quy tắc hoàn tiền (`update`):** Chỉ được chuyển sang `refunded` khi trạng thái cũ là `paid` (`resource.data.status == 'paid'`) và bắt buộc có `refund_reason.size() > 0`.
   - Chỉ `isAdmin()` mới có quyền `delete` bản ghi payment trong trường hợp bất khả kháng.
2. **Các Collection bất biến hoàn toàn (`allow update, delete: if false`):**
   - `stock_movements/{movementId}` — Nhật ký nhập/xuất/điều chỉnh kho.
   - `orders/{orderId}/items/{productId}` — Snapshot sản phẩm và đơn giá trong đơn.
   - `orders/{orderId}/history/{historyId}` — Lịch sử chuyển trạng thái đơn hàng.
   - `chat_conversations/{convId}/messages/{messageId}` — Nội dung hội thoại AI.
   - `audit_logs/{logId}` — Bằng chứng kiểm toán tối cao (không ai được sửa/xoá, kể cả Root Admin).

#### 3.3.5. Quản lý Bí mật (Secrets Management) & Bảo mật API Key

1. **Hiện trạng & Đánh đổi kiến trúc trên gói Firebase Spark:**
   - Do môi trường production hiện tại vận hành hoàn toàn trên gói **Firebase Spark (miễn phí)** không sử dụng Cloud Functions, việc cấu hình động `sepay_api_key` tại `settings/store` và `api_key` tại `settings/chatbot` (cùng quyền `allow read: if true` trên `settings/{docId}`) giúp quản trị viên thay đổi khóa tích hợp trực tiếp từ Admin Panel mà không cần biên dịch lại ứng dụng.
   - **Rủi ro đã nhận diện:** Việc để `settings/{docId}` cho phép đọc công khai đồng nghĩa mọi người dùng (bao gồm Guest) có thể đọc được giá trị API Key lưu trong tài liệu Firestore, hoặc trích xuất được giá trị truyền qua `--dart-define` trong tệp biên dịch `main.dart.js` / APK.
2. **Biện pháp giảm thiểu rủi ro & Kiểm soát hiện tại:**
   - **Tách lớp Proxy cho SePay (`scripts/sepay_proxy.mjs` & `SepayService`):** Lưu `SEPAY_API_KEY` tại biến môi trường phía máy chủ trung gian Node.js; `SepayService` hỗ trợ gọi qua Proxy (`SEPAY_PROXY_URL` / proxy local) ngay cả khi không cấu hình token ở Client (`hasProxyConfigured`), giúp loại bỏ hoàn toàn Token SePay khỏi trình duyệt/APK khi triển khai Proxy độc lập. Đồng thời giao diện Admin (`admin_settings_screen.dart`) che mờ giá trị token mặc định (`_obscureSepay`).
   - **Giới hạn phạm vi khóa trên Google Cloud Console:** Khóa `GEMINI_API_KEY` được khuyến nghị gắn ràng buộc theo tên miền (`https://hddshop-bea07.web.app/*`) cho bản Web, ràng buộc theo `applicationId` (`com.dhhshop.do_an_tot_nghiem`) + chữ ký SHA-1 cho bản Android, và giới hạn chỉ gọi đúng Generative Language API kèm hạn mức chi tiêu/RPM cứng.
   - **Bảo vệ khóa triển khai CI/CD:** Tuyệt đối không lưu khóa tài khoản dịch vụ (`FIREBASE_SERVICE_ACCOUNT`) trong mã nguồn; tệp khóa chỉ được nạp tạm qua GitHub Secrets trong quá trình CI/CD (`scripts/deploy.sh`) và tự động xóa ngay khi kết thúc (`trap 'rm -f ...' EXIT`).
3. **Lộ trình chuẩn hóa khi chuyển sang môi trường Thương mại (Firebase Blaze):**
   - Tách các trường nhạy cảm (`sepay_api_key`, `gemini_api_key`) sang collection riêng (ví dụ `secrets/integrations`) với quy tắc `allow read, write: if false;` trong `firestore.rules` để chặn 100% truy cập từ SDK phía Client.
   - Chuyển toàn bộ thao tác gọi API SePay và Google Gemini sang **Cloud Functions** (`verifySepayPayment`, `askGeminiRag`) kết hợp **Google Cloud Secret Manager**, bảo đảm API Key không bao giờ rời khỏi hạ tầng máy chủ.

---

## CHƯƠNG 4: PHÂN HỆ XÁC THỰC, TÀI KHOẢN, SỔ ĐỊA CHỈ 63 TỈNH/TP & HẠNG THÀNH VIÊN VIP

Phân hệ Xác thực và Quản lý Tài khoản là cửa ngõ định danh người dùng trong toàn bộ hệ sinh thái **DHHShop**, đảm nhiệm từ luồng đăng ký/đăng nhập/khôi phục mật khẩu qua **Firebase Authentication**, đồng bộ hồ sơ người dùng trên **Cloud Firestore**, quản lý **Sổ địa chỉ nhận hàng chuẩn hóa 63 Tỉnh/Thành phố & 706 Quận/Huyện Việt Nam**, cho đến hệ thống **Hạng thành viên VIP tích lũy tự động** liên thông xuyên suốt từ trang chủ, chi tiết sản phẩm, giỏ hàng đến thanh toán.

---

### 4.1. Kiến trúc Phân hệ Xác thực & Các Dịch vụ Lõi

Toàn bộ nghiệp vụ xác thực được tổ chức tách biệt theo mô hình tầng dịch vụ – trạng thái – giao diện:

| Thành phần | Đường dẫn mã nguồn | Vai trò chính |
| :--- | :--- | :--- |
| Dịch vụ xác thực | `lib/core/auth_service.dart` | Đóng gói toàn bộ thao tác `FirebaseAuth` & ghi hồ sơ `users/{uid}` trên Firestore; ánh xạ mã lỗi sang tiếng Việt. |
| Provider trạng thái Auth UI | `lib/core/auth_providers.dart` | Quản lý trạng thái chuyển tab (`isLoginProvider`, mặc định `true`) và trạng thái đang tải (`authLoadingProvider`, mặc định `false`). |
| Cấu hình Deep Link khôi phục | `lib/core/app_config.dart` | Định nghĩa hằng số biên dịch `resetContinueUrl` (`--dart-define=RESET_CONTINUE_URL`, mặc định `https://hddshop-bea07.web.app/`). |
| Màn hình Xác thực chính | `lib/features/auth/auth_screen.dart` | Bố cục Responsive 2 cột (Desktop `≥ 900px`) / 1 cột (Mobile `< 900px`) với 3 tab phân đoạn: **Đăng Nhập**, **Đăng Ký**, **Khôi Phục**. |
| Form Đăng nhập | `lib/features/auth/login_form.dart` | Xác thực Email/Mật khẩu, lưu ghi nhớ tài khoản qua `SharedPreferences`, tích hợp nút Quên mật khẩu. |
| Form Đăng ký | `lib/features/auth/register_form.dart` | Thu thập thông tin khách hàng, kiểm tra hợp lệ toàn diện, tạo tài khoản + hồ sơ Firestore và tự động đăng xuất để yêu cầu đăng nhập lại. |
| Hộp thoại Quên mật khẩu | `lib/features/auth/forgot_password_dialog.dart` | Hộp thoại `ForgotPasswordDialog` độc lập gửi liên kết đặt lại mật khẩu qua email. |
| Màn hình Đặt lại mật khẩu | `lib/features/auth/reset_password_screen.dart` | Xử lý tham số `oobCode` từ liên kết email, xác thực mã, cập nhật mật khẩu mới và làm sạch phiên cũ. |
| Thành phần UI Auth dùng chung | `lib/features/auth/auth_form_widgets.dart` | Chuẩn hóa giao diện Stitch (`authFieldLabel`, `authInputDecoration`, `authPasswordToggle`, `AuthErrorBox`, `AuthPrimaryButton`, `AuthSwitchLink`). |

#### 4.1.1. Bố cục Màn hình Xác thực (`AuthScreen`)

`AuthScreen` áp dụng phong cách **Stitch Tech Commerce Minimal** với nền `AppColors.bg` và cấu trúc đáp ứng theo ngưỡng chiều rộng màn hình `900px`:

- **Chế độ Desktop (`width >= 900px`)**: Chia 2 cột tỷ lệ `5 : 6`:
  - **Cột trái (`_BrandPanel`)**: Nền gradient Deep Navy (`AppColors.navyPrimary -> AppColors.brand700 -> AppColors.tertiaryContainer`). Nội dung thay đổi động theo trạng thái `isLogin`:
    - *Chế độ Đăng nhập*: Huy hiệu `APPLE AUTHORIZED RESELLER & PREMIUM PARTNER`, tiêu đề `Công Nghệ Đỉnh Cao / Trải Nghiệm Hoàn Hảo`, 4 thẻ chỉ số dạng glassmorphism (`100.000+ Khách hàng tin dùng`, `12 - 24T Bảo hành AASP chính hãng`, `⚡ 2 Giờ Giao hỏa tốc nội thành`, `💎 -3.0% Chiết khấu VIP Kim Cương`).
    - *Chế độ Đăng ký*: Tiêu đề `Tài Khoản Thành Viên / Đặc Quyền Smart Pass`, 4 thẻ quyền lợi (`📋 Đơn hàng`, `📍 Sổ địa chỉ`, `🛡 AASP Care`, `💎 -3.0%`), kèm khung cam kết bảo mật **Dữ liệu của bạn** (khẳng định không yêu cầu CCCD và không bán dữ liệu cho bên thứ ba).
  - **Cột phải**: Thanh tiêu đề `_AuthTopHeader` (Logo chữ `D`, tên `DHHShop / SMART ELECTRONICS`, nút bo tròn `Quay lại Cửa Hàng` khi đăng nhập hoặc `Về Cửa Hàng` khi đăng ký), thẻ form căn giữa (`maxWidth: 490px`) và chân trang bảo mật `_SslSecurityFooter` (`Kết nối mã hóa SSL 256-bit · Bảo vệ bởi Firebase Auth Guard`).
- **Chế độ Mobile (`width < 900px`)**: Cuộn dọc 1 cột (`maxWidth: 480px`), thay `_BrandPanel` bằng `_MobileBrandBanner` gọn với 3 chip cam kết và khung cam kết dữ liệu (khi ở tab Đăng ký).
- **Thanh chuyển đổi 3 tab (`_AuthSegmentedTabs`)**: Gồm `Đăng Nhập` (index `0`), `Đăng Ký` (index `1`), và `Khôi Phục` (index `2`), chuyển đổi nội dung mượt mà qua `AnimatedSwitcher` (`260ms`, `Curves.easeOutCubic`).

---

### 4.2. Chức năng Đăng nhập & Ghi nhớ Tài khoản (`LoginForm`)

#### 4.2.1. Thành phần giao diện & Quy tắc kiểm tra hợp lệ (Validation)

1. **Trường Email** (`TextInputType.emailAddress`, hint `khachhang@dhhshop.vn`):
   - Bắt buộc không rỗng: trả về `'Vui lòng nhập email'`.
   - Phải chứa ký tự `@`: trả về `'Email không hợp lệ'`.
   - Khi email được nạp tự động từ bộ nhớ cục bộ (`_loadedSavedEmail && _rememberAccount`), hiển thị nhãn phụ (suffix badge) màu xanh nhạt **`Đã lưu`** kèm biểu tượng `Icons.bookmark_rounded`.
2. **Trường Mật khẩu** (`obscureText` mặc định `true`, hint `••••••••••••`):
   - Có nút ẩn/hiện mật khẩu (`authPasswordToggle`: chuyển đổi giữa `Icons.visibility_off_outlined` và `Icons.visibility_outlined`).
   - Hỗ trợ nhấn phím `Enter` (`onFieldSubmitted`) để kích hoạt `_handleLogin()`.
   - Bắt buộc không rỗng: trả về `'Vui lòng nhập mật khẩu'`.
3. **Liên kết `Quên mật khẩu?`**: Đặt ngang hàng với nhãn Mật khẩu. Khi nhúng trong `AuthScreen`, bấm nút này sẽ chuyển sang tab `Khôi Phục` (`_selectTab(2)`); nếu `LoginForm` được gọi độc lập không truyền callback `onForgotPassword`, nó sẽ mở `showForgotPasswordDialog(context)`.
4. **Checkbox `Ghi nhớ tài khoản`** (`ValueKey('rememberAccountCheckbox')`): Bật/tắt cơ chế lưu email đăng nhập.
5. **Khung báo lỗi máy chủ (`AuthErrorBox`)**: Hiển thị lỗi tiếng Việt trả về từ `AuthService` trong khung viền đỏ nhạt (`AppColors.crimsonBg`).
6. **Nút submit `Đăng nhập`** (`AuthPrimaryButton`, chiều cao tối thiểu `52px`, icon `Icons.lock_open_rounded`): Tự động vô hiệu hóa và hiển thị `CircularProgressIndicator` trắng khi `authLoadingProvider == true`.

#### 4.2.2. Cơ chế Ghi nhớ Tài khoản (`SharedPreferences`)

- Sử dụng hai khóa lưu trữ cục bộ:
  - `_kRememberKey = 'remember_account'` (`bool`).
  - `_kSavedEmailKey = 'saved_login_email'` (`String`).
- **Khi khởi tạo (`initState` → `_loadSavedAccount`)**: Đọc `SharedPreferences`. Nếu `remember == true` và `savedEmail.isNotEmpty`, hệ thống tự điền email vào `_emailController`, bật `_rememberAccount = true` và `_loadedSavedEmail = true`.
- **Khi đăng nhập thành công (`AuthService.signIn`)**:
  - Ghi giá trị `_rememberAccount` vào `_kRememberKey`.
  - Nếu người dùng chọn ghi nhớ: lưu `_emailController.text.trim()` vào `_kSavedEmailKey`.
  - Nếu người dùng bỏ chọn: xóa khóa `_kSavedEmailKey` (`prefs.remove`).
  - **Bảo mật**: Tuyệt đối không lưu mật khẩu dưới dạng plaintext vào `SharedPreferences`; chỉ lưu địa chỉ email để hỗ trợ điền nhanh.
  - Hiển thị `SnackBar('Đăng nhập thành công.')` và điều hướng về trang chủ (`context.go('/')`).

---

### 4.3. Chức năng Đăng ký Tài khoản (`RegisterForm` & `AuthService.register`)

#### 4.3.1. Các trường dữ liệu & Quy tắc Validation

Form đăng ký gồm 6 trường nhập liệu và 1 checkbox điều khoản:

| Trường | Kiểu nhập / Widget | Giá trị mặc định / Hint | Quy tắc Validation |
| :--- | :--- | :--- | :--- |
| **Họ và tên** | `TextFormField` (tỷ lệ `flex: 3`) | Hint: `Nguyễn Văn A` | Rỗng → `'Vui lòng nhập họ tên'` |
| **Giới tính** | `DropdownButtonFormField<String>` (`flex: 2`) | Mặc định: `'Nam'` (`['Nam', 'Nữ', 'Khác']`) | Luôn có giá trị hợp lệ |
| **Email** | `TextFormField` (`emailAddress`) | Hint: `email@dhhshop.vn` | Rỗng → `'Vui lòng nhập email'`; thiếu `@` → `'Email không hợp lệ'` |
| **Số điện thoại** | `TextFormField` (`phone`) | Hint: `0901 234 567` | Rỗng → `'Vui lòng nhập số điện thoại'` |
| **Mật khẩu** | `TextFormField` (ẩn/hiện đồng bộ) | Hint: `Tối thiểu 8 ký tự` | Rỗng → `'Vui lòng nhập mật khẩu'`; `< 8` ký tự → `'Mật khẩu tối thiểu 8 ký tự'` |
| **Xác nhận mật khẩu** | `TextFormField` (ẩn/hiện đồng bộ) | Hint: `Nhập lại mật khẩu` | Khác `_passwordController.text` → `'Hai mật khẩu không khớp.'` |
| **Điều khoản dịch vụ** | `Checkbox` | Mặc định: `true` | Nếu `false` → hiển thị `AuthErrorBox('Bạn cần đồng ý với điều khoản dịch vụ.')` và chặn gửi |

> **Lưu ý UX**: Hai ô **Mật khẩu** và **Xác nhận mật khẩu** chia sẻ chung một biến trạng thái `_obscurePwd` và một nút `pwdToggle`, giúp người dùng bật/tắt hiển thị đồng thời cả hai ô để đối chiếu dễ dàng.

#### 4.3.2. Quy trình 4 bước tạo tài khoản (`AuthService.register`)

1. **Bước 1 – Tạo tài khoản Firebase Auth**: Gọi `_auth.createUserWithEmailAndPassword(email: email.trim(), password: password)` để nhận `uid`.
2. **Bước 2 – Cập nhật hồ sơ Auth**: Gọi `credential.user!.updateDisplayName(displayName.trim())`.
3. **Bước 3 – Khởi tạo tài liệu Firestore `users/{uid}`**: Ghi nguyên tử bằng `.set(...)` ngay khi tạo tài khoản (tránh lỗi vòng lặp phân quyền khi dùng `.update()` trên document chưa tồn tại theo `firestore.rules`):
   - `display_name`: `displayName.trim()`
   - `phone`: `phone.trim()`
   - `email`: `email.trim().toLowerCase()`
   - `gender`: `gender` (mặc định `'Khác'` ở tầng service, UI truyền `'Nam'`/`'Nữ'`/`'Khác'`)
   - `role`: `'customer'` (cố định vai trò khách hàng, ngăn leo thang đặc quyền)
   - `is_active`: `true`
   - `created_at` & `updated_at`: `FieldValue.serverTimestamp()`
4. **Bước 4 – Đăng xuất ngay sau đăng ký (`_auth.signOut()`)**: Chủ động đăng xuất phiên vừa tạo để buộc người dùng quay lại đăng nhập tường minh. Trên UI, `RegisterForm` chuyển `isLoginProvider` về `true` và hiện thông báo xanh ngọc: `'Đăng ký thành công! Vui lòng đăng nhập.'`.

---

### 4.4. Luồng Quên mật khẩu & Đặt lại mật khẩu

#### 4.4.1. Gửi liên kết khôi phục (`_RecoverPasswordTab` & `ForgotPasswordDialog`)

Hệ thống cung cấp hai điểm truy cập nhất quán cùng gọi `AuthService.sendPasswordResetEmail`:

- **Tab `Khôi Phục` tích hợp trong `AuthScreen`** (`_RecoverPasswordTab`) và **Hộp thoại `ForgotPasswordDialog`** (`showForgotPasswordDialog`, `maxWidth: 420px`):
  - Ô nhập email chặn ký tự khoảng trắng bằng `FilteringTextInputFormatter.deny(RegExp(r'\s'))`.
  - Validation chặt hơn form đăng nhập: bắt buộc không rỗng và phải chứa **cả `@` lẫn `.`** (`!text.contains('@') || !text.contains('.')`).
  - Gọi Firebase với `ActionCodeSettings(url: resetContinueUrl, handleCodeInApp: true)` (không thiết lập `dynamicLinkDomain` vì Firebase Dynamic Links đã ngừng hoạt động).
  - **Chống dò quét tài khoản (Anti-User Enumeration)**: Trả về `AuthResult.ok()` ngay cả khi email chưa từng đăng ký trên hệ thống, tránh làm lộ danh sách người dùng; chỉ báo lỗi khi email sai định dạng, lỗi mạng hoặc cấu hình Firebase (`unauthorized-domain`, `operation-not-allowed`).
  - Sau khi gửi thành công, giao diện chuyển sang màn xác nhận `_SentView` hiển thị địa chỉ email vừa gửi và nhắc kiểm tra hộp thư (kể cả thư mục Spam).

#### 4.4.2. Màn hình Đặt lại mật khẩu (`ResetPasswordScreen`)

Khi người dùng bấm vào liên kết từ email (`https://.../?oobCode=...`), router bắt tham số `oobCode` và mở `ResetPasswordScreen(oobCode: ...)`. Màn hình vận hành theo 4 trạng thái rõ ràng:

1. **Trạng thái kiểm tra (`_checking == true`)**: Hiển thị spinner kèm chữ `'Đang xác thực liên kết khôi phục...'`. Trong `addPostFrameCallback`, kiểm tra nếu `oobCode` rỗng hoặc `null` thì chuyển ngay sang trạng thái lỗi; ngược lại gọi `AuthService.checkResetCode(code)` (bọc `FirebaseAuth.checkActionCode`).
2. **Trạng thái liên kết hỏng / hết hạn (`_deadLink != null` → `_problemView`)**:
   - Phân tách kết quả qua lớp `ResetCodeCheck` (`isValid`, `email`, `problem`).
   - Ánh xạ lỗi cụ thể: `expired-action-code` → *'Link đặt lại mật khẩu đã hết hạn (hiện 1 giờ). Hãy gửi lại link mới.'*; `invalid-action-code` → *'Link không hợp lệ hoặc đã dùng một lần. Hãy gửi lại link mới.'*.
   - Nút hành động chính `Đăng nhập lại và gửi link mới` và nút phụ `← Về trang đăng nhập` gọi `_leaveResetScreen()` (nếu đang đăng nhập thì về `/`, nếu pop được thì `pop()`, ngược lại về `/login`).
3. **Trạng thái nhập mật khẩu mới (`_formView`)**:
   - Hiển thị tiêu đề `Đặt mật khẩu mới` và email tài khoản (nếu payload trả về có `email`).
   - Hai ô `Mật khẩu mới` và `Xác nhận mật khẩu` áp dụng `LengthLimitingTextInputFormatter(72)` (giới hạn tối đa 72 ký tự theo chuẩn an toàn băm mật khẩu), yêu cầu tối thiểu 8 ký tự và phải trùng khớp nhau.
   - Khi nhấn `Lưu mật khẩu mới` (`_submit()`): gọi `AuthService.confirmResetPassword(oobCode, newPassword)`.
   - **Xử lý Edge Case Refresh Token**: Sau khi đổi mật khẩu thành công (`error == null`), hệ thống **bắt buộc gọi `await authService.signOut()` trước khi bật `_done = true`** nhằm xóa refresh token cũ còn lưu trên trình duyệt, tránh xung đột với Route Guard khi bấm `Đi đăng nhập`.
4. **Trạng thái hoàn tất (`_done == true` → `_doneView`)**: Hiển thị biểu tượng tick xanh ngọc, tiêu đề `Đổi mật khẩu xong`, nhắc đăng nhập lại bằng mật khẩu mới và nút `Đi đăng nhập` (`context.go('/login')`).

#### 4.4.3. Bảng ánh xạ mã lỗi Firebase Auth sang Tiếng Việt (`_authErrorMessage`)

| Mã lỗi Firebase (`e.code`) | Thông báo tiếng Việt hiển thị |
| :--- | :--- |
| `user-not-found` | Email này chưa được đăng ký. |
| `wrong-password` / `invalid-credential` | Email hoặc mật khẩu không đúng. |
| `email-already-in-use` | Email này đã được sử dụng. |
| `invalid-email` | Địa chỉ email không hợp lệ. |
| `weak-password` | Mật khẩu quá yếu. Tối thiểu 8 ký tự. |
| `too-many-requests` | Quá nhiều lần thử. Vui lòng thử lại sau. |
| `network-request-failed` | Không có kết nối mạng. |
| `operation-not-allowed` | Chưa bật gửi email đặt lại mật khẩu trên Firebase Console. |
| `missing-android-pkg-name` | Cấu hình Android package name trên Firebase Console. |
| `unauthorized-domain` | Địa chỉ trong link chưa được Firebase cho phép. Thêm domain vào Authentication → Settings → Authorized domains trên Firebase Console. |
| `expired-action-code` | Link đặt lại mật khẩu đã hết hạn (hiện 1 giờ). Hãy gửi lại link mới. |
| `invalid-action-code` | Link không hợp lệ hoặc đã dùng một lần. Hãy gửi lại link mới. |
| Các mã khác (`default`) | Lỗi xác thực (`$code`). Vui lòng thử lại. |

---

### 4.5. Trung tâm Tài khoản Khách hàng (`AccountScreen`)

Màn hình `/account` (`lib/features/account/account_screen.dart`) tổng hợp toàn bộ hồ sơ cá nhân, hạng thành viên VIP, sổ địa chỉ và liên kết nhanh.

#### 4.5.1. Bố cục Responsive & Thanh điều hướng

- **Desktop (`width >= 900px`)**: Không hiện AppBar mobile (dùng `WebHeader` chung); nội dung căn giữa (`maxWidth: 1200px`), gồm Breadcrumb (`Trang chủ › Tài khoản của tôi › Hồ Sơ Cá Nhân & Hạng VIP`), chia 2 cột: **Sidebar trái (`310px`)** và **Nội dung chính bên phải (`Expanded`)**, dưới cùng là `WebFooter`.
- **Mobile/Tablet (`width < 900px`)**: Hiện `AppBar('Tài khoản của tôi')`, xếp chồng Sidebar lên trên và 4 thẻ nội dung chính xuống dưới.

#### 4.5.2. Cột Sidebar Trái

1. **Thẻ Hồ sơ nhanh (`_SidebarProfileCard`)**:
   - Ảnh bìa gradient Navy (`height: 82px`) kết hợp Avatar tròn (`78×78px`, viền trắng `3.5px`) hiển thị chữ cái đầu viết hoa của `displayName` (fallback lấy phần trước `@` của email hoặc `'U'`).
   - Tên hiển thị, Email, khung pill chứa **Mã định danh ngắn (`UID: XXXXXXXX` – 8 ký tự đầu viết hoa)** và số điện thoại.
   - Hộp hiển thị **Hạng thành viên hiện tại** (màu nền/viền/icon theo `CustomerTier`), nhãn vai trò (`Quản trị viên hệ thống`, `Quản lý cửa hàng`, hoặc `Thành viên DHHShop`), và huy hiệu vàng nâu **`Cao Nhất`** nếu đang đạt hạng `VIP Kim Cương`.
   - Nếu khách chưa đăng nhập (`!isSignedIn`): hiện nút `Đăng nhập tài khoản` điều hướng tới `/login`.
2. **Thẻ Menu Điều hướng (`_SidebarNavCard`)**:
   - `Hồ Sơ Cá Nhân & Hạng VIP` (đang active).
   - `Đơn Hàng Của Tôi` → `/orders` (badge màu cam hiển thị `$ordersCount đơn` nếu `> 0`).
   - `Sổ Địa Chỉ Nhận Hàng` → Cuộn mượt (`Scrollable.ensureVisible`, `350ms`) tới đúng vị trí `_addressSectionKey` (badge xanh hiển thị `$addressesCount địa chỉ`).
   - `Giỏ Hàng & Voucher` → `/cart` (badge hổ phách hiển thị `$cartCount món`).
   - `Kênh Quản Trị & Seller` (`/admin/dashboard`) hoặc `Kênh Người Bán` (`/seller/dashboard`) — chỉ hiển thị khi `role` là `admin` hoặc `seller`.
   - `Cửa Hàng DHHShop` → `/`.
   - `Đăng Xuất` (màu đỏ `AppColors.crimson`, chỉ hiện khi đã đăng nhập): mở hộp thoại xác nhận `AppFeedback.confirmDialog` (`isDestructive: true`) trước khi gọi `signOut()` và điều hướng `/login`.

#### 4.5.3. Bốn Thẻ Nội dung Chính (Main Content)

1. **Card 1 – Đặc Quyền Hạng Thành Viên (`_MembershipProgressCard`)**: Trình bày chi tiết tại Mục 4.7.
2. **Card 2 – Thông Tin Cá Nhân (`_ProfileEditCard`)**:
   - Trường `Email đăng nhập`: ở chế độ chỉ đọc (`enabled: false`), đồng bộ theo `ValueKey('profile-email-$email')`.
   - Trường `Họ và tên hiển thị *` (bắt buộc không rỗng) và `Số điện thoại liên hệ` (xếp 2 cột khi chiều rộng `>= 520px`, 1 cột khi nhỏ hơn).
   - Khi nhấn `Lưu thay đổi hồ sơ`: kiểm tra document `users/{uid}` có tồn tại không; nếu có thì gọi `.update({display_name, phone, updated_at})`, nếu chưa có (trường hợp tài khoản cũ chưa có doc) thì gọi `.set(...)` khởi tạo đầy đủ với `role: 'customer'`, `is_active: true`. Sau đó gọi `ref.invalidate(userProfileProvider(uid))` và hiện `SnackBar` xanh ngọc.
3. **Card 3 – Sổ Địa Chỉ Nhận Hàng (`_SavedAddressesCard`)**: Trình bày chi tiết tại Mục 4.6.
4. **Card 4 – Hỗ Trợ & Liên Kết Nhanh (`_SupportInfoCard`)**: Hiển thị `Hotline Hỗ Trợ VIP` và `Thời gian phục vụ` đồng bộ realtime từ `storeSettingsProvider` (mặc định `1900 6868` và `08:00 - 21:30 (Tất cả các ngày)`), kèm 2 nút nhanh: `Chính sách bảo hành` (`/info/warranty`) và `Lịch sử đơn hàng` (`/orders`).

---

### 4.6. Quản lý Sổ Địa chỉ (CRUD) & Bộ chọn 63 Tỉnh/TP – 706 Quận/Huyện

#### 4.6.1. Mô hình Dữ liệu & Thao tác CRUD (`SavedAddress` & `AddressFormDialog`)

- **Đường dẫn Firestore**: Subcollection `users/{uid}/addresses/{addrId}`.
- **Trường dữ liệu**: `label` (mặc định `'Nhà riêng'`), `receiver_name`, `phone`, `address_line`, `district`, `city`, `is_default`, `updated_at`.
- **Thuộc tính ghép địa chỉ**: `fullAddress` tự động nối các thành phần không rỗng theo thứ tự `[addressLine, district, city].join(', ')`.
- **Sắp xếp hiển thị (`userAddressesProvider`)**: Địa chỉ mặc định (`isDefault == true`) luôn đứng đầu danh sách, các địa chỉ còn lại sắp xếp theo bảng chữ cái của `label`.
- **Giao diện từng dòng (`_AddressItemRow`)**: Địa chỉ mặc định được làm nổi bật bằng nền `AppColors.surfaceLow`, viền Navy dày `1.3px` và huy hiệu **`MẶC ĐỊNH`**. Mỗi dòng có nút `Sửa địa chỉ` (mở `showAddressFormDialog` với dữ liệu sẵn có) và nút `Xoá địa chỉ` (gọi `.delete()` trực tiếp trên Firestore).
- **Quy tắc Validation trong `AddressFormFields`** (dùng chung cho cả Account và Checkout):
  - `Họ và tên người nhận *`: bắt buộc không rỗng.
  - `Số điện thoại *`: độ dài sau `trim()` phải `>= 9` ký tự (ngược lại báo `'Số điện thoại không hợp lệ'`).
  - `Tỉnh / Thành phố *` và `Quận / Huyện *`: dạng `readOnly: true`, bấm vào để mở Dialog chọn; bắt buộc không rỗng.
  - `Số nhà, tên đường, phường/xã *`: bắt buộc không rỗng.
- **Đảm bảo duy nhất 1 địa chỉ mặc định (Atomic WriteBatch)**: Khi lưu địa chỉ mới hoặc cập nhật địa chỉ cũ với `_isDefault == true`, `_AddressFormDialogState._save()` khởi tạo `firestore.batch()`, quét toàn bộ subcollection `addresses` để đặt `is_default: false` cho mọi document khác có `is_default == true`, sau đó `batch.set(docRef, saved.toFirestore())` và `batch.commit()`.

#### 4.6.2. Cơ sở Dữ liệu Hành chính 63 Tỉnh/TP & 706 Quận/Huyện (`VnLocations`)

Tệp `lib/core/vn_locations.dart` nhúng sẵn danh mục hành chính đầy đủ của Việt Nam (không phụ thuộc API bên ngoài, đảm bảo tốc độ phản hồi tức thì và hoạt động ổn định offline/sandbox):

- **63 Tỉnh / Thành phố**: Ưu tiên sắp xếp **5 Thành phố trực thuộc Trung ương** lên đầu danh sách (`Hà Nội` – 30 đơn vị, `TP. Hồ Chí Minh` – 22 đơn vị, `Đà Nẵng` – 8 đơn vị, `Hải Phòng` – 15 đơn vị, `Cần Thơ` – 9 đơn vị), theo sau là **58 tỉnh** còn lại theo thứ tự A–Z (`An Giang` đến `Yên Bái`), tổng cộng **706 Quận/Huyện/Thị xã/Thành phố thuộc tỉnh**.
- **Chuẩn hóa tên viết tắt (`canonicalProvinceName`)**: Hỗ trợ nhận diện các cách gõ phổ biến như `HN`, `Ha Noi`, `TP Ha Noi` → `'Hà Nội'`; `HCM`, `TPHCM`, `TP HCM`, `Sai Gon`, `Saigon` → `'TP. Hồ Chí Minh'`; `DN` → `'Đà Nẵng'`; `HP` → `'Hải Phòng'`; `CT` → `'Cần Thơ'`, đồng thời hỗ trợ khớp chuỗi không dấu hai chiều với 63 tên chuẩn.
- **Phân loại Nội thành / Ngoại thành (`isInnerCityDistrict`)**:
  - Với **5 TP trực thuộc TW**: đối chiếu theo bảng chuẩn `_majorInnerDistricts` (Hà Nội: 12 quận; TP. Hồ Chí Minh: 16 quận + TP. Thủ Đức; Đà Nẵng: 6 quận; Hải Phòng: 7 quận; Cần Thơ: 5 quận). Các huyện/thị xã còn lại là `Ngoại thành`.
  - Với **58 tỉnh còn lại**: Các đơn vị bắt đầu bằng tiền tố `TP.` hoặc `Thành phố` (Thành phố trực thuộc tỉnh) được phân loại là **`Nội thành`**, các thị xã và huyện còn lại là **`Ngoại thành`**.
  - **Nhóm thành phố miễn phí giao nội thành (`majorFreeShipCities`)**: `{'Hà Nội', 'TP. Hồ Chí Minh', 'Đà Nẵng'}`.

#### 4.6.3. Bộ chọn Cascading 2 cấp (`showVnProvincePicker` & `showVnDistrictPicker`)

- **Dialog chọn Tỉnh/TP (`showVnProvincePicker`)**:
  - Hiển thị 63 Tỉnh/TP trong `_VnLocationPickerDialog` (`maxWidth: 440px`, `maxHeight: 540px`).
  - Tự động gắn badge xanh ngọc **`Free ship nội thành`** cho 3 thành phố lớn (Hà Nội, TP. Hồ Chí Minh, Đà Nẵng).
- **Dialog chọn Quận/Huyện (`showVnDistrictPicker`)**:
  - Phụ thuộc trực tiếp vào `province` đã chọn. Nếu người dùng bấm vào ô Quận/Huyện khi chưa chọn Tỉnh/TP, `AddressFormFields._pickDistrict()` chặn mở dialog và hiện `SnackBar` lỗi: `'Vui lòng chọn Tỉnh / Thành phố trước'`.
  - Mỗi quận/huyện hiển thị kèm badge **`Nội thành`** (nền `AppColors.emeraldBg`, chữ xanh ngọc) hoặc **`Ngoại thành`** (nền xám `AppColors.surfaceLow`). Hỗ trợ tham số `extraOptions` để màn Admin/Settings chèn thêm tùy chọn đặc biệt.
- **Tìm kiếm tiếng Việt không dấu**: Ô `TextField` (`autofocus: true`) lọc danh sách tức thì bằng `normalizeSearch(_query)` trên **cả tên địa danh (`o.label`) lẫn nhãn badge (`o.badge`)** — nghĩa là người dùng có thể gõ `"noi thanh"`, `"free ship"`, `"cau giay"` hay `"thu duc"` đều ra kết quả chính xác.
- **Tự động xóa Quận/Huyện khi đổi Tỉnh/TP (Cascading Auto-Reset)**: Trong `_AddressFormFieldsState._pickProvince()`, sau khi chọn tỉnh mới `picked`, hệ thống so sánh với `prevCanonical`. Nếu khác tỉnh cũ, hệ thống kiểm tra xem giá trị quận/huyện hiện tại có nằm trong danh sách quận/huyện của tỉnh mới hay không; nếu không hợp lệ thì lập tức gọi `widget.districtController.clear()` và kích hoạt callback `onLocationChanged` (giúp màn Checkout tự động tính lại phí vận chuyển theo vùng mới).

---

### 4.7. Hệ thống Hạng Thành viên VIP & Tiến độ Thăng hạng (`CustomerTier`)

Hệ thống Loyalty (`lib/core/customer_tier.dart`) định nghĩa **5 bậc trạng thái** (gồm bậc khởi điểm `Khách mới` chưa có đơn hàng và **4 hạng thành viên chính thức có ưu đãi chiết khấu**):

#### 4.7.1. Bảng Quyền lợi & Ngưỡng Thăng hạng Chính xác

| Hạng (`CustomerTier`) | Tên hiển thị | Điều kiện đạt hạng (`minSpent` / đơn) | Chiết khấu đơn (`discountPercent`) | Trần giảm tối đa (`maxDiscountAmount`) | Ngưỡng Freeship (`freeShipThreshold`) | Màu nhận diện chính |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| `newbie` | **Khách mới** | Tài khoản mới (0 đơn hàng) | `0%` | `0₫` | Đơn từ `5.000.000₫` | Xám đá `#64748B` |
| `member` | **Thành viên** | Có từ `1` đơn hàng trở lên (`totalOrders > 0`) | `0.5%` | `50.000₫` | Đơn từ `3.000.000₫` | Xanh dương `#0369A1` |
| `silver` | **Hạng Bạc** | Chi tiêu hợp lệ `≥ 5.000.000₫` | `1.0%` | `150.000₫` | Đơn từ `2.000.000₫` | Xám đậm `#334155` |
| `gold` | **Hạng Vàng** | Chi tiêu hợp lệ `≥ 20.000.000₫` | `2.0%` | `400.000₫` | **`0₫` (Miễn phí mọi đơn)** | Vàng hổ phách `#B45309` |
| `vip` | **VIP Kim Cương** | Chi tiêu hợp lệ `≥ 50.000.000₫` | `3.0%` | `1.000.000₫` | **`0₫` (Miễn phí mọi đơn & Ưu tiên xử lý)** | Tím hoàng gia `#7C3AED` |

#### 4.7.2. Công thức Tính toán Nghiệp vụ

1. **Tính tổng chi tiêu hợp lệ (`CustomerLoyaltyProgress.fromOrders`)**:
   - Duyệt toàn bộ danh sách đơn hàng của người dùng (`myOrdersProvider`):
     - Nếu `order.status == OrderStatus.canceled`: tăng `canceledOrders`, **không cộng vào chi tiêu**.
     - Nếu không bị hủy: tăng `completedOrders` nếu trạng thái là `completed` hoặc `delivered`; và nếu `order.paymentStatus != PaymentStatus.refunded`, cộng `order.total` vào `validSpent` và tăng `validOrders`.
   - **Cơ chế Ghi đè hạng từ Admin (`tierOverride`)**: Nếu hồ sơ người dùng có `tierOverride` hợp lệ (khác rỗng và khác `'auto'`), hạng hiện tại lấy theo giá trị ghi đè (`isOverridden = true`); ngược lại tính tự động qua `CustomerTier.fromStats`.
2. **Công thức Chiết khấu hạng (`calculateTierDiscount`)**:
   $$\text{discount} = \begin{cases} 0 & \text{nếu } \text{subtotal} \le 0 \text{ hoặc } \text{discountPercent} \le 0 \\ \min\Big(\text{round}\big(\text{subtotal} \times \frac{\text{discountPercent}}{100}\big),\ \text{maxDiscountAmount}\Big) & \text{ngược lại} \end{cases}$$
3. **Công thức Miễn phí vận chuyển (`isFreeShipping`)**:
   - Trả về `true` khi `subtotal > 0 && subtotal >= freeShipThreshold`.
4. **Công thức Thanh tiến độ theo chặng (`bracketProgress`)**:
   - Xác định chặng hiện tại (`currentBracketFloor`: `0`, `5.000.000`, `20.000.000`, `50.000.000`) và hạng mục tiêu tiếp theo (`nextSpendTier`: `silver` → `gold` → `vip` → `null`).
   - Số tiền còn thiếu: $\text{remainingToNextTier} = \max(\text{next.minSpent} - \text{validSpent},\ 0)$.
   - Tỷ lệ phần trăm hoàn thành trong chặng hiện tại:
     $$\text{bracketProgress} = \text{clamp}\left(\frac{\text{validSpent} - \text{floor}}{\text{ceiling} - \text{floor}},\ 0.0,\ 1.0\right)$$
   - Tỷ lệ tổng lộ trình 50 triệu: $\text{overallVipProgress} = \text{clamp}(\text{validSpent} / 50.000.000,\ 0.0,\ 1.0)$.

#### 4.7.3. Giao diện Thẻ VIP & Lộ trình trên `AccountScreen`

- **Thẻ VIP điện tử** (`_MembershipProgressCard`): Nền gradient Navy đậm (`#001453 → #00288E → #1E40AF`), hiển thị mã thẻ điện tử định dạng **`DHH-${tier.name.toUpperCase()}-2026`**, 3 chỉ số nổi bật (`Tổng chi tiêu hợp lệ`, `Đơn hợp lệ`, `Chiết khấu hạng`).
- **Thanh tiến độ & 5 Mốc Milestone**: `LinearProgressIndicator` (`minHeight: 10px`, `ValueKey('account-tier-progress-bar')`) hiển thị `$progressPct% lên ${nextTier.label}` (hoặc `Đã đạt mức tối đa 100%`), bên dưới là 5 huy hiệu tròn (`Khách Mới 0₫`, `Thành Viên 1 đơn`, `Hạng Bạc 5.000.000₫`, `Hạng Vàng 20.000.000₫`, `VIP Kim Cương 50.000.000₫`), khung gọi hành động `progressCalloutText`, 2 ô đặc quyền đang kích hoạt (`_PerkTile`), và nút `Quyền lợi` mở hộp thoại `_TierBenefitsDialog` đối chiếu đầy đủ cả 5 hạng (highlight hạng hiện tại bằng badge `Hạng hiện tại`).

---

## CHƯƠNG 5: TRANG CHỦ, DANH MỤC, CHI TIẾT SẢN PHẨM, ĐỊNH GIÁ THU CŨ ĐỔI MỚI & TRANG THÔNG TIN

Chương này trình bày chi tiết toàn bộ trải nghiệm mua sắm phía khách hàng (Storefront), bao gồm thanh điều hướng, động cơ tìm kiếm chuẩn hóa tiếng Việt, trang chủ Flash Sale, trang danh mục lọc đa chiều, trang chi tiết sản phẩm kèm bộ nhớ đệm ảnh Base64, công cụ Định giá Thu Cũ Đổi Mới 3 bước và Cổng Thông tin / Chân trang.

---

### 5.1. Hệ thống Header, Top Bar & Điều hướng 11 Danh mục

#### 5.1.1. Dải Tiện ích Trên cùng (`WebTopBar` – `lib/features/shell/web_top_bar.dart`)

- Nền `AppColors.surfaceLow` (`#F2F3FF`), viền đáy `AppColors.line`.
- **Bên trái**: Hiển thị `Hotline hỗ trợ: <số điện thoại>` (đọc realtime từ `storeSettingsProvider`, mặc định `1900 6868`, tô màu cam `AppColors.flame`) ngăn cách bằng `|` với thông điệp `Miễn phí giao hàng đơn từ 500k`.
- **Bên phải**: 6 liên kết tiện ích có icon (`_TopIconLink`):
  1. `Tra cứu đơn hàng` → `/info/track`
  2. `Chính sách bảo hành` → `/info/warranty`
  3. `Hệ thống cửa hàng` → `/info/contact`
  4. `Kênh Người Bán` *(chỉ hiển thị khi `role` là `seller` hoặc `admin`)* → `/admin/dashboard` hoặc `/seller/dashboard`
  5. `Tài khoản` → `/account`
  6. `Đăng xuất` (màu đỏ, có hộp thoại xác nhận) nếu đã đăng nhập, hoặc `Đăng nhập / Đăng ký` → `/login` nếu chưa đăng nhập.
- **Responsive**: Xếp 1 hàng ngang khi chiều rộng `>= 1200px`; tự động xuống 2 dòng (`Column` + `Wrap`) khi hẹp hơn.

#### 5.1.2. Header Chính & Thanh 11 Danh mục (`app_header.dart` & `category_drawer.dart`)

- **Desktop Header (`WebHeader`)**:
  - **Cụm thương hiệu (`_BrandLockup`)**: Huy hiệu gradient Navy (`DHHSHOP / TECH & ELECTRONICS`) kết hợp chữ `DHHShop / SMART ELECTRONICS`, bấm vào điều hướng về `/`.
  - **Thanh tìm kiếm (`_SearchBar`, chiều cao `46px`)**: Ô nhập với hint `'Bạn cần tìm gì hôm nay? (MacBook, iPhone 16 Pro, Tai nghe...)'` và nút `Tìm kiếm` màu Navy. Tự động đồng bộ giá trị từ khóa `q` và danh mục `cat` từ URL `/category` trong `didChangeDependencies` (chỉ ghi đè khi ô không đang focus để tránh giật con trỏ).
  - **Cụm hành động phải**:
    - `_HotlineBlock`: Vòng tròn cam nhạt + `Tư vấn mua hàng` + số hotline động.
    - `_CartButton`: Nút giỏ hàng hiển thị tổng số sản phẩm (`$count món` từ `cartCountProvider`) kèm badge tròn màu đỏ cam `AppColors.flameBright` nổi ở góc icon khi `count > 0`.
    - `_AccountPill`: Avatar Navy + Tên người dùng (hoặc `Đăng nhập`) + dòng phụ hiển thị vai trò (`Admin System`, `Seller Hub`) hoặc tên **Hạng thành viên VIP** kèm icon ngôi sao `Icons.stars_rounded` màu cam; bấm mở `/account` hoặc `/login`.
  - **Thanh điều hướng Danh mục (`WebCategoryNav`)**: Đọc realtime từ `activeCategoriesProvider` (lọc các danh mục có `isActive == true`, sắp xếp theo `sort_order` tăng dần — gồm 11 danh mục chuẩn: Điện thoại, Laptop, Máy tính bảng, Linh kiện PC, PC nguyên bộ, Màn hình, Gaming Gear, Tai nghe & Loa, Máy ảnh & Camera, Đồng hồ thông minh, Phụ kiện). Tên danh mục in hoa toàn bộ; danh mục đang xem trên URL (`/category?cat=...`) được highlight bằng nền `AppColors.navyPrimary` và chữ trắng.
- **Mobile Header (`MobileAppHeader`) & Ngăn kéo (`CategoryDrawer`)**:
  - Header nền Navy `#00288E`, chiều cao `AppTokens.minTapTarget`: bên trái là nút 3 gạch mở `CategoryDrawer`, chính giữa là logo `DHHShop`, bên phải là 3 nút nhanh (Tìm kiếm `/category`, Tài khoản/Đăng nhập, Giỏ hàng kèm badge số lượng).
  - `CategoryDrawer`: Phần đầu nền gradient Navy hiện nút `Đăng nhập / Đăng ký` (khách) hoặc `Tài khoản của tôi` (đã đăng nhập); bên dưới liệt kê toàn bộ danh mục đang bật từ `activeCategoriesProvider`, tiếp nối bằng 2 lối tắt `Đơn hàng của tôi` (`/orders`) và `Trợ lý mua sắm AI` (`/chat`).

---

### 5.2. Chuẩn hóa Tìm kiếm Tiếng Việt & Nhận diện Ý định Danh mục

#### 5.2.1. Hàm `normalizeSearch` (`lib/core/format.dart`)

Để hỗ trợ tìm kiếm không phân biệt hoa/thường và bỏ dấu tiếng Việt hoàn toàn phía client mà không cần đánh chỉ mục Firestore phức tạp, `normalizeSearch(String input)` thực hiện:
1. Chuyển toàn bộ chuỗi sang chữ thường (`toLowerCase()`, tự động biến `'Đ'` thành `'đ'`).
2. Tra bảng ánh xạ `_vietnameseChars` gồm **67 ký tự nguyên âm có dấu và chữ `đ`** (`à..ạ`, `ă..ặ`, `â..ậ`, `è..ẹ`, `ê..ệ`, `ì..ị`, `ò..ọ`, `ô..ộ`, `ơ..ợ`, `ù..ụ`, `ư..ự`, `ỳ..ỵ`, `đ`) sang ký tự Latin không dấu tương ứng.
3. Cắt bỏ khoảng trắng đầu/cuối (`trim()`).

#### 5.2.2. Kiến trúc Cache & Thuật toán Xếp hạng Tìm kiếm (`CatalogRepository.searchProducts`)

- **In-Memory Cache chống vượt trần 10 MiB Firestore**: Do mỗi tài liệu sản phẩm có thể chứa ảnh Base64 (~54 KB), việc mở listener realtime toàn bộ 500 sản phẩm sẽ vượt giới hạn 10 MiB/response của Firestore. Do đó:
  - Dải trang chủ chỉ đọc tối đa `10` sản phẩm/danh mục (`categoryShowcaseStream`).
  - Tìm kiếm toàn cục dùng `fetchAllProducts(limit: 200)` kết hợp bộ nhớ đệm trên RAM có thời gian sống **`TTL = 5 phút`** (`_searchCacheTtl`), chỉ giữ sản phẩm có `isAvailable == true`. Khi Seller cập nhật sản phẩm hoặc người dùng bấm Thử lại, gọi `invalidateProductCache()`.
- **Nhận diện Ý định Danh mục (`_matchCategoryIntent`)**:
  - Đối chiếu từ khóa đã chuẩn hóa với từ điển `_categoryIntentKeywords` gồm **25 từ khóa/cụm từ** ánh xạ về 11 `categoryId` (VD: `'man hinh' -> 'man-hinh'`, `'dien thoai'/'smartphone' -> 'dien-thoai'`, `'tai nghe'/'loa'/'am thanh' -> 'am-thanh'`, `'linh kien pc' -> 'linh-kien-pc'`, v.v.), ưu tiên khớp cụm từ dài nhất trước.
  - **Xử lý đặc biệt cho ý định Màn hình (`isMonitorIntent`)**: Khi tìm `"màn hình"` hoặc `"màn hình ..."`, hệ thống chỉ giữ các sản phẩm thuộc `categoryId == 'man-hinh'` hoặc tên bắt đầu bằng `'man hinh'` — loại bỏ tình trạng laptop/điện thoại có chứa chữ "màn hình" trong tên bị lẫn vào kết quả.
  - Nếu truy vấn có phần dư (`remainder`, VD: `"laptop gaming rtx"` → `keyword = 'laptop'`, `remainder = 'gaming rtx'`), hệ thống kiểm tra toàn bộ các token trong `remainder` phải cùng xuất hiện trong tên hoặc SKU đã chuẩn hóa.
- **Xếp hạng độ liên quan 5 bậc (`rankOf`)**:
  - **Hạng 0**: Đúng danh mục ý định **và** tên bắt đầu bằng `normQuery`.
  - **Hạng 1**: Tên hoặc SKU bắt đầu bằng `normQuery`.
  - **Hạng 2**: Thuộc đúng danh mục ý định.
  - **Hạng 3**: Khớp ranh giới từ đầy đủ (`(^|\s)normQuery(\s|$)`).
  - **Hạng 4**: Khớp chuỗi con bất kỳ còn lại.
  - Các sản phẩm cùng hạng được sắp xếp phụ theo tên từ A–Z (`a.name.compareTo(b.name)`).

---

### 5.3. Trang chủ Storefront (`HomeScreen` – `lib/features/catalog/home_screen.dart`)

Trang chủ có chiều rộng tối đa `1280px` trên nền `AppColors.canvas`, gồm 6 khối chức năng chính:

1. **Khối Hero Mosaic (`_HeroMosaic`)**:
   - Bố cục: Desktop chia tỷ lệ `8 : 4` (Banner chính bên trái, 2 thẻ khuyến mãi xếp dọc bên phải); Tablet xếp 2 thẻ phụ thành 1 hàng ngang dưới banner; Mobile xếp dọc gọn (`compact: true`).
   - **Banner chính Flash Sale (`_MainFlashHero`)**:
     - Nền gradient Navy → Indigo (`#4338CA`), huy hiệu `FLASH SALE 12 GIỜ` và `CÔNG NGHỆ ĐỈNH CAO 2026`.
     - Tiêu đề `LỄ HỘI CÔNG NGHỆ 2026`, phụ đề `'Giảm đến 40% linh kiện chính hãng · Hàng trăm siêu phẩm Flagship sẵn kho'`.
     - **Đồng hồ đếm ngược cuối ngày**: Tính khoảng cách thời gian từ `DateTime.now()` đến `23:59:59` cùng ngày, hiển thị 3 ô trắng `_TimeTile` dạng `HH : MM : SS`.
     - Nút CTA `Khám phá ưu đãi ngay` (màu cam `AppColors.flame`) điều hướng `/category`.
     - Trên Desktop hiển thị thêm 3 ô gợi ý nhanh `_HeroMiniTile` (`Galaxy S25 Ultra`, `MacBook Pro M4`, `Sony WH-1000XM5`) trỏ trực tiếp tới tìm kiếm tương ứng (`/category?q=...`).
   - **Thẻ khuyến mãi phụ 1 – Thu cũ đổi mới**:
     - Theo dõi realtime `activeTradeInQuoteProvider`:
       - *Chưa định giá*: Badge `DỊCH VỤ ĐẶC QUYỀN`, nổi bật `Trợ giá đến 2.500.000₫`, nút `Định giá máy ngay`, dòng meta `Hơn 12.000 khách tham gia`.
       - *Đã có phiếu*: Viền đổi sang xanh ngọc `AppColors.emerald`, badge `PHIẾU THU CŨ TI-xxxxxx`, tiêu đề `Thu cũ: <Tên máy>`, nổi bật `Tổng thu & trợ giá: <Số tiền>`, nút `Xem / Đổi máy cũ`.
     - Bấm thẻ mở hộp thoại `showTradeInEstimatorDialog(context, ref)`.
   - **Thẻ khuyến mãi phụ 2 – VietQR EMVCo (`VQR2026`)**:
     - Nền `AppColors.surfaceContainer`, badge `VIETQR EMVCO`, nổi bật `Giảm ngay 100.000₫`, nút `Áp dụng ở giỏ hàng` (`/cart`).
     - Có chip **`CODE: VQR2026`**: bấm vào chip sẽ sao chép mã `'VQR2026'` vào `Clipboard` và hiện `SnackBar('Đã sao chép mã VQR2026')` mà không rời khỏi trang chủ.
2. **Dải 4 Cam kết Tin cậy (`_TrustRow`)**: `Chính hãng 100%` (hoàn tiền 200%), `Giao trong 24h` (miễn phí hội viên VIP), `COD` (thanh toán khi nhận hàng), `Đổi trả 7 ngày` (1 đổi 1 tận nơi).
3. **Banner Hành động Tài khoản / VIP (`_AccountCallToAction`)**:
   - *Chưa đăng nhập*: Thẻ nền nhạt mời `Đăng nhập` hoặc `Đăng ký miễn phí` (`/login`).
   - *Đã đăng nhập*: Thẻ gradient Dark Navy chào `Xin chào, <displayName>`, hiển thị badge **Hạng thành viên**, tổng số đơn, tổng chi tiêu tích lũy, tóm tắt đặc quyền và nút trắng `Đặc quyền VIP` (`/account`).
4. **Các Dải Sản phẩm theo Danh mục (`_CategoryRow`)**:
   - Tự động sinh một khối cho mỗi danh mục đang bật (`activeCategoriesProvider`), mỗi khối hiển thị tối đa 10 sản phẩm kèm tồn kho realtime (`categoryShowcaseProvider`).
   - Thanh tiêu đề có vạch nhấn cam, icon + tên danh mục, nút `XEM TẤT CẢ →` (`/category?cat=...`).
   - Danh sách cuộn ngang (`height: 312px` trên Desktop, `286px` trên Mobile) hỗ trợ kéo chuột/trackpad/chạm (`PointerDeviceKind`), kèm 2 nút mũi tên tròn trái/phải (`_CarouselNavButton`) trượt mượt `2` thẻ mỗi lần bấm (`320ms`).
5. **Thẻ Sản phẩm (`ProductCard` & `StockChip` – `widgets/product_card.dart`)**:
   - Bọc `RepaintBoundary` để tối ưu hiệu năng cuộn; có hiệu ứng hover viền xanh Navy và đổ bóng nổi (`180ms`).
   - Vùng ảnh nền `#F2F3FF` dùng `ProductImage(cacheWidth: 360)`, góc trên gắn badge SKU (hoặc `badgeLabel`, nền cam nếu `isFeatured`, nền Navy mặc định).
   - **`StockChip` tồn kho 3 mức**: `<= 0` → **`Hết hàng`** (chữ đỏ `#DC2626`, nền `#FEE2E2`); `1..5` → **`Sắp hết`** (hổ phách); `> 5` → **`Còn hàng`** (xanh ngọc).
   - Nút `_AddToCartButton` (`height: 32px`): đổi nền sang Navy chữ trắng khi hover; tự vô hiệu hóa và đổi nhãn thành `Hết hàng` khi `!item.inStock`.
6. **Banner Cam kết Cửa hàng (`_StoreCommitmentBanner`) & `WebFooter`**: Khẳng định `'Hoàn tiền 100% nếu sai cam kết — Đền bằng tiền thật trong 24 giờ, không cần trả lại sản phẩm trước.'`.

---

### 5.4. Trang Danh mục, Tìm kiếm & Bộ lọc Đa chiều (`CategoryScreen`)

Tệp `lib/features/catalog/category_screen.dart` xử lý đồng thời cả 3 chế độ truy vấn dựa trên URL query parameters: chỉ lọc theo `cat`, chỉ tìm theo `q`, hoặc kết hợp đồng thời `cat` + `q`.

#### 5.4.1. Khối Hero Danh mục & Thanh Công cụ (`_CategoryHeroCard`)

- **Breadcrumb**: `Trang chủ › Danh mục › <Tên danh mục> [› Kết quả “<q>”]` kèm pill `UC-06 Catalog Engine · Đồng bộ tồn kho realtime` (khi `width >= 760px`).
- **Bộ đếm kết quả (`skuCountBox`)**: Cập nhật tức thì số lượng sản phẩm thỏa mãn toàn bộ bộ lọc (`$filteredCount sản phẩm`).
- **Ô tìm kiếm nội bộ với Debounce `350ms`**: Tự động cập nhật URL sau `350ms` ngừng gõ (`_onSearchChanged`) hoặc ngay khi nhấn Enter / nút `Tìm kiếm`; có nút `X` xóa nhanh từ khóa.
- **5 Từ khóa gợi ý nhanh**: `MacBook`, `iPhone`, `SSD`, `RAM DDR5`, `Màn hình` — bấm vào sẽ điền từ khóa và thực thi tìm kiếm ngay.
- **Thanh Lọc nhanh (Active Filter Tags)**: Hiển thị từng bộ lọc đang bật dưới dạng `_RemovableFilterTag` có nút `×` để gỡ riêng lẻ (`Từ khóa`, `Danh mục`, `Kho`, `Giá`) kèm nút `Xóa tất cả`.
- **Sắp xếp 4 chế độ (`_CategorySort`)**:
  1. `Nổi bật nhất` (`featured`): Giữ thứ tự xếp hạng tìm kiếm (và ưu tiên sản phẩm màn hình nếu đang là `isMonitorIntent`).
  2. `Giá thấp → cao` (`priceAsc`).
  3. `Giá cao → thấp` (`priceDesc`).
  4. `Tồn kho nhiều nhất` (`stockDesc`).
- **Chuyển đổi kiểu hiển thị**: Nút toggle giữa **Dạng lưới** (`GridView`, tự động tính `crossAxisCount = (width / 205).floor().clamp(2, 4)`, `1` cột nếu `< 340px`, `mainAxisExtent: 312px`) và **Dạng danh sách** (`_ProductListTileCard`, ảnh vuông `88×88px`, SKU monospace, `StockChip`, giá và nút `Thêm vào giỏ`).

#### 5.4.2. Bộ lọc Đa chiều (`_FilterSidebarCard`)

Trên Desktop hiển thị cố định bên trái (`width: 276px`); trên Mobile thu gọn trong nút `Bộ lọc` có thể mở rộng (`_MobileFilterHeader`).

1. **Danh mục sản phẩm (`_CategoryChips`)**: Hiển thị chip từng danh mục kèm icon đặc trưng (`_kCategoryIcons`) và chip `Tất cả`. Bấm lại vào danh mục đang chọn sẽ bỏ chọn danh mục đó.
2. **Tình trạng kho (Realtime kèm bộ đếm số lượng)**:
   - `Còn hàng giao ngay` (`_onlyInStock`, lọc `s > 0`).
   - `Sắp hết (≤ 5 máy)` (`_onlyLowStock`, lọc `s > 0 && s <= 5`).
   - `Xem cả hàng tạm hết` (`_includeOutOfStock`, mặc định `true`; khi tắt sẽ ẩn sản phẩm `s <= 0`).
3. **5 Khoảng giá (`_PriceRange`)**:
   - `Tất cả mức giá`
   - `Dưới 5 triệu` (`price < 5.000.000`)
   - `5 – 15 triệu` (`5.000.000 <= price < 15.000.000`)
   - `15 – 30 triệu` (`15.000.000 <= price <= 30.000.000`)
   - `Trên 30 triệu` (`price > 30.000.000`)
4. **Trạng thái rỗng thông minh**:
   - Nếu tìm có từ khóa trong 1 danh mục cụ thể mà không có kết quả, hiển thị 2 nút gợi ý thoát nhanh: `Tìm "<q>" trên tất cả danh mục` và `Xem tất cả trong danh mục này`.
   - Nếu không có sản phẩm nào khớp bộ lọc phụ, hiển thị nút `Xóa bộ lọc` để đặt lại toàn bộ bộ lọc cục bộ.

---

### 5.5. Trang Chi tiết Sản phẩm (`ProductDetailScreen`)

Tệp `lib/features/catalog/product_detail_screen.dart` chia bố cục Desktop (`>= 900px`) thành 2 tầng hai cột: Tầng trên gồm **Gallery ảnh (`flex: 100`)** và **Khối Cấu hình & Mua hàng (`flex: 112`)**; Tầng dưới gồm **Thông số / Mô tả / Chính sách (`flex: 12`)** và **Bảng So sánh nhanh (`flex: 8`)**; tiếp nối là **Sản phẩm cùng nhóm** và `WebFooter`.

#### 5.5.1. Hệ thống Hiển thị & Bộ nhớ đệm Ảnh Base64 (`AppProductImage` & `Base64ImageCache`)

Do hệ thống chạy trên gói Firebase Spark (không có Cloud Storage), ảnh sản phẩm hỗ trợ đồng thời URL mạng (`http`/`https`), đường dẫn `assets/`, Data URI và chuỗi **Base64** lưu trực tiếp trong Firestore:

- **Chuẩn hóa đầu vào (`Base64ImageCache.normalizeImageInput`)**: Tự động bóc tách nguồn ảnh sạch khi quản trị viên dán cả thẻ HTML `<img src="...">`, cú pháp Markdown `![alt](url)`, chuỗi bọc ngoặc kép/đơn, URL thiếu scheme (`//...`, `www....`), hoặc link chuyển hướng Google Images (`/imgres?imgurl=...`, `/url?url=...`).
- **LRU Cache 250 ảnh (`Base64ImageCache.decode`)**:
  - Dùng `LinkedHashMap<String, Uint8List>` giới hạn **`maxEntries = 250`** để giải mã Base64 đúng 1 lần, giữ nguyên tham chiếu `Uint8List` giúp `Image.memory` tận dụng `ImageCache` của Flutter mà không gây giật khung hình khi rebuild.
  - Lưu tập `_invalidHashes` (tự làm sạch khi `> 500` phần tử) để bỏ qua ngay các chuỗi lỗi mà không lặp lại `try/catch`.
  - Tự động chuẩn hóa URL-safe Base64 (`-` → `+`, `_` → `/`), xóa khoảng trắng/xuống dòng và bù dấu padding `=` bị thiếu.
- **Kiểm tra toàn vẹn định dạng ảnh (`isValidImageBytes` & `diagnoseBase64Error`)**:
  - Kiểm tra **Magic Bytes** của 6 định dạng: PNG (`89 50 4E 47`), JPEG (`FF D8 FF`), GIF (`GIF8`), WebP (`RIFF...WEBP`), BMP (`BM`), ICO (`00 00 01 00`).
  - Với **JPEG**: quét cấu trúc marker toàn vẹn (bảng Huffman `0xC4`, bắt đầu luồng ảnh `SOS 0xDA` và kết thúc `EOI 0xD9`) để phát hiện chuỗi bị cắt cụt giữa chừng.
  - Với **PNG**: bắt buộc có chunk kết thúc `IEND` (`0x49 0x45 0x4E 0x44`).
- **Tối ưu hiển thị (`AppProductImage`)**: Bật `gaplessPlayback: true`, truyền `cacheWidth` (360px cho thẻ sản phẩm, 800px cho ảnh chính chi tiết, 200px cho thumbnail; bỏ qua `cacheWidth` với ảnh test `< 256 bytes`), và hiển thị biểu tượng hộp 📦 dự phòng khi không có ảnh.

#### 5.5.2. Gallery, Biến thể (Variant Options), Giá động & Tồn kho Realtime

- **Breadcrumb**: `🏠 Trang chủ › <Tên danh mục> › <Tên sản phẩm>`.
- **Gallery tương tác (`_Gallery`)**:
  - Tự động ưu tiên đưa `variant.variantImage` (ảnh riêng của biến thể đang chọn, nếu có) lên vị trí đầu tiên của danh sách ảnh, theo sau là `product.images` / `product.imageData`.
  - Có nút chuyển ảnh trước/sau (`_DetailCarouselButton`), dải tối đa **4 ảnh thumbnail** phía dưới (viền Navy `2px` cho ảnh đang chọn), huy hiệu `Chính hãng`, và nút thêm nhanh vào giỏ (`🛒`) ở góc dưới phải ảnh.
- **Hệ thống Biến thể đa nhóm (`_selectedOptionsProvider` & `_resolveVariantAdjustments`)**:
  - Mỗi sản phẩm có thể chứa nhiều nhóm `ProductOption` (VD: Màu sắc, RAM, SSD), mỗi nhóm gồm nhiều `ProductOptionChoice(label, priceDiff, imageData)`.
  - Nếu người dùng chưa chọn, `_resolveSelectedOptions` tự động mặc định chọn `opt.choices.first.label`.
  - **Cập nhật giá & ảnh tức thì**:
    $$\text{effectivePrice} = \text{product.price} + \sum_{i} \text{choice}_i.\text{priceDiff}$$
    Các lựa chọn có `priceDiff > 0` hiển thị thêm nhãn `+formatPrice(priceDiff)` màu cam; nếu `priceDiff < 0` vẫn được cộng đại số chính xác vào `effectivePrice`. Đồng thời ảnh gallery lập tức cập nhật nếu lựa chọn có `imageData`.
  - Khi thêm vào giỏ, khóa giỏ hàng được tạo bởi `buildCartKey(product.id, resolvedOptions)` giúp các cấu hình khác nhau của cùng 1 sản phẩm tồn tại độc lập trong giỏ hàng.
- **Tồn kho Realtime & Khối Giá**:
  - Nghe trực tiếp `productStockProvider(productId)` (stream 1 document `inventory/{productId}`), hiển thị đồng thời `StockChip` và số lượng chính xác (`$stockAvailable sản phẩm`) bên cạnh điểm đánh giá `4.9 / 5.0`.
  - Hộp giá hiển thị `effectivePrice` cỡ lớn (`32px` Desktop / `28px` Mobile), banner **Ưu đãi Hạng thành viên** (hiển thị chính xác `%` giảm giá của hạng hiện tại nếu đã đăng nhập), và **Banner Thu Cũ Đổi Mới** tương tác:
    - Chưa có phiếu: mời định giá `Trợ giá đến 2.500.000₫ →`.
    - Đã có phiếu: nền xanh ngọc hiển thị tên máy cũ, tổng mức trừ `-formatPrice(quote.totalCredit)`, **số tiền dự kiến chỉ cần bù thêm** (`quote.netPayableFor(effectivePrice)`), nút `Đổi máy` và nút `×` xóa phiếu.
- **Chọn số lượng, Mua ngay & Voucher**:
  - `_QuantityPicker`: nút `−` / `+` chặn chặt trong đoạn `[1, stockAvailable]`.
  - Nút `🛒 Thêm giỏ`: cộng dồn số lượng vào giỏ nhưng tự động chặn trần không vượt quá `stockAvailable`.
  - Nút `Mua ngay`: gọi `_buyNow` — thêm sản phẩm vào giỏ, đặt `cartSelectionProvider.selectAll([cartKey])` để chỉ thanh toán riêng sản phẩm này, rồi chuyển thẳng sang `/checkout`.
  - Trên Mobile (`< 900px`): cố định thanh `_MobileBuyBar` ở đáy màn hình (`🛒 Giỏ` + `Mua ngay`).
  - `_VoucherStrip`: hiển thị tối đa 3 mã giảm giá đang bật từ `voucherSettingsProvider` (fallback `kAvailableShopVouchers`); bấm vào chip sẽ sao chép mã vào `Clipboard` kèm `SnackBar`.

#### 5.5.3. Thông số Kỹ thuật, Mô tả Markdown An toàn, So sánh nhanh & Sản phẩm cùng nhóm

- **Bảng Thông số kỹ thuật (`productSpecsProvider`)**: Đọc từ subcollection `products/{id}/specs`, ánh xạ khóa tiếng Anh sang nhãn tiếng Việt qua `specKeyLabels` (`ram` → `RAM`, `rom` → `Bộ nhớ trong`, `screen` → `Màn hình`, `battery` → `Pin`, `os` → `Hệ điều hành`, `chip` → `Vi xử lý`), hiển thị dạng bảng xen kẽ màu nền (zebra striping `surfaceLow` / `white`).
- **Mô tả Markdown có Sanitize chống XSS (`lib/core/markdown.dart`)**:
  - Render bằng `MarkdownBody` (`softLineBreak: true`, `selectable: true`) sau khi đi qua hàm `sanitizeMarkdown()` theo chiến lược **Allowlist**:
    1. Xóa hoàn toàn các khối HTML nguy hiểm kèm nội dung bên trong: `<script>`, `<iframe>`, `<object>`, `<embed>`, `<style>`.
    2. Xóa các thuộc tính sự kiện `on*=` (như `onclick=`, `onerror=`).
    3. Xóa mọi thẻ HTML còn lại (nhưng bảo toàn autolink GFM dạng `<https://...>`).
    4. Kiểm tra đích của mọi liên kết `[text](dest)` và ảnh `![alt](dest)`: chuẩn hóa bỏ khoảng trắng và giải mã HTML entities (`&#58;`, `&#x3a;`, `&colon;`) để chặn kỹ thuật lách như `java script:`, chỉ cho phép 4 scheme an toàn `_allowedSchemes = {'http', 'https', 'mailto', 'tel'}` (hoặc đường dẫn tương đối); các scheme khác bị xóa trắng đích.
- **Chính sách cửa hàng (`_StorePolicy`)**: Đồng bộ từ `storeSettingsProvider` (`Kho`, `Phí giao`, `Cập nhật`).
- **Bảng So sánh nhanh (`_QuickCompare`)**: So sánh sản phẩm đang xem (nền highlight `surfaceLow`) với tối đa **3 sản phẩm cùng danh mục** qua 5 cột: `Sản phẩm`, `Giá`, `RAM`, `Bộ nhớ trong`, `Tồn kho`.
- **Sản phẩm cùng nhóm (`_RelatedProducts`)**: Tối đa 6 sản phẩm (`relatedProductsProvider`), cuộn ngang kèm 2 nút điều hướng.

---

### 5.6. Công cụ Định giá Thu Cũ Đổi Mới 3 Bước (`trade_in_estimator.dart`)

Bộ công cụ `TradeInEstimator` (`lib/features/catalog/trade_in_estimator.dart`) là hộp thoại tương tác 3 bước (`maxWidth: 620px`, `maxHeight: 680px`) chia sẻ trạng thái toàn cục qua **`activeTradeInQuoteProvider`** (`NotifierProvider<TradeInQuoteNotifier, TradeInQuote?>`).

#### 5.6.1. Danh mục 24 Dòng máy thuộc 4 Nhóm thiết bị (`TradeInCatalog`)

| Nhóm thiết bị (`TradeInCategory`) | Số lượng | Danh sách dòng máy (Giá thu cơ bản / Trợ giá tối đa) | Tùy chọn dung lượng / cấu hình (`priceBonus`) |
| :--- | :---: | :--- | :--- |
| **Điện thoại** (`phone`) | **9** | iPhone 15 Pro Max (`21,5tr` / `2,5tr`), iPhone 15 Pro (`18tr` / `2,2tr`), iPhone 14 Pro Max (`15,5tr` / `2tr`), iPhone 14 Pro (`13,2tr` / `1,8tr`), iPhone 13 Pro Max (`11,8tr` / `1,5tr`), iPhone 13 (`8,8tr` / `1,2tr`), Samsung Galaxy S24 Ultra (`17,5tr` / `2,5tr`), Samsung Galaxy S23 Ultra (`12,8tr` / `2tr`), Samsung Galaxy Z Fold5 (`15tr` / `2,5tr`) | • `128GB`: `+0₫`<br>• `256GB`: `+1.200.000₫`<br>• `512GB / 1TB`: `+2.400.000₫` |
| **Laptop & MacBook** (`laptop`) | **7** | MacBook Pro 14" M3 (`26tr` / `2,5tr`), MacBook Pro 14" M2 (`22tr` / `2,5tr`), MacBook Air M2 13" (`14,5tr` / `2tr`), MacBook Air M1 13" (`10,5tr` / `1,5tr`), ASUS ROG Strix G16/G15 (`15,5tr` / `2tr`), Lenovo Legion 5/Slim 5 (`13,5tr` / `1,8tr`), Dell XPS 13/15 (`14tr` / `1,8tr`) | • `8GB / 256GB SSD`: `+0₫`<br>• `16GB / 512GB SSD`: `+1.800.000₫`<br>• `32GB / 1TB SSD`: `+3.200.000₫` |
| **Máy tính bảng** (`tablet`) | **3** | iPad Pro 11"/12.9" M2 (`15,5tr` / `1,8tr`), iPad Air 5 M1 (`9,2tr` / `1,2tr`), Samsung Galaxy Tab S9 (`10,8tr` / `1,5tr`) | • `64GB / 128GB Wi-Fi`: `+0₫`<br>• `256GB Wi-Fi / 5G`: `+1.200.000₫`<br>• `512GB+ Cellular`: `+2.200.000₫` |
| **Linh kiện PC & Màn hình** (`pcComponent`) | **5** | VGA NVIDIA RTX 4070/Super (`11,5tr` / `1,5tr`), VGA NVIDIA RTX 3080 10GB (`8,2tr` / `1,2tr`), VGA NVIDIA RTX 3060 12GB (`4,6tr` / `800k`), CPU Intel Core i7-13700K / Ryzen 7 7800X3D (`6,5tr` / `1tr`), Màn hình LG UltraGear / Dell UltraSharp 27" 2K (`4,2tr` / `700k`) | • `Bản Tiêu chuẩn`: `+0₫`<br>• `Bản OC / Custom Fan`: `+600.000₫`<br>• `Bản Flagship / Fullbox`: `+1.200.000₫` |

#### 5.6.2. Hệ số Tình trạng, Phụ kiện Cộng thêm & Công thức Định giá

- **3 Phân hạng tình trạng (`TradeInConditionGrade`)**:
  - **Loại A — Đẹp như mới (99%)**: Màn không trầy/ám, pin `≥ 85%` → `priceMultiplier = 1.00`, `subsidyMultiplier = 1.00`.
  - **Loại B — Trầy xước nhẹ (95%)**: Xước dăm nhẹ viền/vỏ, pin `78%–84%` → `priceMultiplier = 0.85`, `subsidyMultiplier = 0.80`.
  - **Loại C — Trầy cấn rõ / Pin dưới 78%**: Cấn móp hoặc pin bảo trì, máy vẫn lên nguồn bình thường → `priceMultiplier = 0.68`, `subsidyMultiplier = 0.50`.
- **3 Khoản cộng phụ kiện & bảo hành** *(mặc định khi mở lần đầu: chọn sẵn Hộp và Sạc zin, bỏ chọn Bảo hành)*:
  - Còn hộp chính hãng (`boxBonus`): **`+200.000₫`**.
  - Còn bộ sạc / cáp zin theo máy (`chargerBonus`): **`+300.000₫`**.
  - Còn hạn bảo hành chính hãng `≥ 1 tháng` (`warrantyBonus`): **`+500.000₫`**.
- **Công thức tính phiếu báo giá (`TradeInCatalog.calculateQuote`)**:
  - Hàm làm tròn bội số `50.000₫`: $\text{round50k}(x) = \text{round}(x / 50.000) \times 50.000$.
  - Giá thu mua dự kiến:
    $$\text{estimatedTradeInValue} = \text{round50k}\big((\text{baseTradeInPrice} + \text{storage.priceBonus}) \times \text{condition.priceMultiplier}\big) + \text{accessoryBonus}$$
  - Trợ giá lên đời (áp trần **`maxSubsidyCap = 2.500.000₫`**):
    $$\text{subsidyAmount} = \min\Big(\text{round50k}\big(\text{device.maxSubsidy} \times \text{condition.subsidyMultiplier}\big),\ 2.500.000\Big)$$
  - Tổng giá trị thu cũ & trợ giá:
    $$\text{totalCredit} = \text{estimatedTradeInValue} + \text{subsidyAmount}$$
  - Số tiền dự kiến chỉ cần bù thêm khi lên đời máy mới (`netPayableFor`):
    $$\text{netPayableFor}(\text{newProductPrice}) = \max(\text{newProductPrice} - \text{totalCredit},\ 0)$$
  - Sinh mã phiếu duy nhất dạng **`TI-xxxxxx`** (6 chữ số cuối của `millisecondsSinceEpoch`).

#### 5.6.3. Quy trình Tương tác 3 Bước & Liên thông Checkout

1. **Bước 1 (`1. Chọn máy cũ`)**: Chọn nhóm thiết bị (`ChoiceChip`), ô tìm nhanh dòng máy không dấu (`normalizeSearch`), chọn dòng máy cụ thể và chọn dung lượng/cấu hình. Chân hộp thoại luôn hiển thị `Dự kiến thu + trợ giá` cập nhật tức thì.
2. **Bước 2 (`2. Tình trạng`)**: Chọn 1 trong 3 thẻ Radio Loại A/B/C (hiển thị badge `% giá thu`) và tick chọn 3 checkbox phụ kiện/bảo hành.
3. **Bước 3 (`3. Báo giá`)**: Hiển thị hộp kết quả nổi bật màu xanh ngọc tổng giá trị `totalCredit`, bảng chi tiết (`Giá thu mua máy cũ dự kiến`, `Trợ giá đặc quyền DHHShop`, `Tổng trừ trực tiếp khi lên đời`; nếu mở từ trang Chi tiết sản phẩm còn hiển thị thêm `Giá sản phẩm mới` và `Số tiền dự kiến chỉ cần bù thêm`).
   - Nhấn nút cam **`Áp dụng phiếu thu cũ`** (khi có `targetProduct`) hoặc **`Lưu phiếu & Chọn máy lên đời`** (tự điều hướng `/category/all` khi mở từ Trang chủ): lưu vào `activeTradeInQuoteProvider`, hiện SnackBar xác nhận.
   - Phương thức `quote.toOrderNoteSummary()` xuất chuỗi tóm tắt chuẩn (`[THU CŨ ĐỔI MỚI TI-xxxxxx] ...`) để tự động đính kèm vào ghi chú đơn hàng tại bước Thanh toán.

---

### 5.7. Cổng Thông tin, Bảo hành, Cửa hàng, Tuyển dụng & Chân trang

#### 5.7.1. Cổng Thông tin 7 Chủ đề (`InfoScreen` & `kInfoTopics`)

Màn hình `/info/:topicId` (`lib/features/info/info_screen.dart` & `lib/models/info_topic.dart`) phục vụ **7 chủ đề chính thức** theo thứ tự `kInfoTopicOrder` (chủ đề `history` đã được loại bỏ khỏi thiết kế):

| `topicId` | Tiêu đề & Nhãn Pill | Nội dung & Cơ chế đồng bộ dữ liệu | Nút CTA & Hành động |
| :--- | :--- | :--- | :--- |
| `about` | **Giới thiệu** (`Về DHHShop`) | Đồng bộ động đoạn mở đầu (`aboutIntro`) và danh sách cam kết (`commitments`) từ Firestore `storeSettingsProvider` (fallback dữ liệu tĩnh). | `Xem danh mục sản phẩm` → `/category` |
| `careers` | **Tuyển dụng** (`Tuyển Dụng`) | Huy hiệu `ĐỒNG BỘ UC-25`; dải 4 phúc lợi; danh sách vị trí tuyển dụng đồng bộ realtime từ Firestore `careersStreamProvider` (hiển thị badge `Đang nhận hồ sơ` / `Tạm dừng nhận hồ sơ`, phân tách yêu cầu tích cực `✓` / tiêu cực `✗` qua `CareerRequirement.parse`, fallback 2 vị trí mẫu nếu Firestore trống); quy trình ứng tuyển 3 bước; 3 câu hỏi FAQ dạng `ExpansionTile`. | `Ứng tuyển ngay` / `Ứng tuyển vị trí này` → Mở `_showApplyDialog` (Email CV, Hotline, địa chỉ phỏng vấn) |
| `contact` | **Liên hệ** (`Hệ Thống Cửa Hàng`) | Bảng 5 dòng thông tin liên hệ (Hotline `088 697 6868`, Email `cuaHangDHH@gmail.com`, Địa chỉ `83–85 Thái Hà, Đống Đa, Hà Nội`, Giờ mở cửa `08:00 – 20:00 · cả 7 ngày`, Phản hồi chat `< 5 phút`) + **Danh bạ Hệ thống cửa hàng & chi nhánh** đồng bộ realtime từ `_infoStoresStreamProvider` (lọc `!isDeleted && isActive`, hiện mã chi nhánh, badge `Đang mở cửa`, địa chỉ, SĐT, giờ mở cửa). | `Nhắn tin hỗ trợ` → `/chat` |
| `warranty` | **Chính sách bảo hành** | Bảng `DataTable` thời hạn bảo hành cho 5 nhóm hàng (Điện thoại/Tablet/Laptop/Tai nghe-Loa: `12 tháng`; Sạc/Cáp/Phụ kiện: `3 tháng` đổi tại cửa hàng; Ổ cứng/SSD/RAM: `24 tháng`) + Quy trình 3 bước + Lưu ý không cần hóa đơn giấy (chỉ cần tem bảo hành). | `Gọi hotline bảo hành` → Mở `_showCallDialog` (có nút sao chép nhanh số `0886976868`) |
| `return7` | **Đổi trả 7 ngày** | Hai thẻ đối chiếu `✅ Được đổi trả khi` (3 điều kiện) và `⛔ Không áp dụng khi` (3 ngoại lệ) + Quy trình 3 bước hoàn tiền (1–3 ngày làm việc với chuyển khoản, tiền mặt tại quầy với COD). | `Liên hệ đổi trả` → `_showCallDialog` |
| `payguide` | **Hướng dẫn thanh toán** | Giải thích 2 phương thức **COD** và **QR ngân hàng**, bảng thông tin tài khoản thụ hưởng (`MBBank`, STK `0123456789`, Chủ TK `ĐẶNG HUY HOÀNG`, nội dung chuyển khoản là mã đơn) + Quy trình 4 bước. | `Khám phá sản phẩm` → `/category` |
| `track` | **Tra cứu đơn hàng** | Thẻ nhập mã đơn (ví dụ `DH2405`) bấm `Tra cứu` hoặc Enter chuyển thẳng tới `/orders?q=<mã đơn>` + Bảng giải thích đầy đủ **6 giai đoạn trạng thái đơn hàng** (`pending`, `confirmed`, `packing`, `shipped`, `delivered`, `completed`). | `Xem đơn của tôi` → `/orders` |

- **Bố cục & Sidebar**: Trên Desktop (`>= 900px`) chia 2 cột (`Expanded` nội dung chính + Sidebar `320px`). Sidebar chứa danh sách 6 chủ đề còn lại (`NỘI DUNG KHÁC`), nút CTA chính của chủ đề hiện tại, hộp `Note` lưu ý (nếu có), và thẻ quảng bá **Trợ lý AI 24/7** nền gradient Navy kèm nút `Mở AI Assistant` (`/chat`). Khi chuyển đổi giữa các chủ đề, màn hình tự động cuộn mượt về đầu trang (`_scrollToTop()`).

#### 5.7.2. Chân trang Storefront (`WebFooter` – `lib/features/shell/web_footer.dart`)

`WebFooter` xuất hiện thống nhất ở đáy mọi trang khách hàng với 3 tầng cấu trúc đáp ứng (`1 cột` khi `< 560px`, `2 cột` khi `560–999px`, `4 cột` khi `>= 1000px`):

1. **Dải Cam kết (`_TrustStrip`, nền `#F2F3FF`)**: 4 mục có icon nổi bật (`100% Chính Hãng`, `Đổi Mới 7 Ngày`, `Giao Hàng Miễn Phí`, `VietQR EMVCo & COD`).
2. **Thân 4 Cột (nền trắng, tỷ lệ `1.35 : 1.0 : 1.0 : 1.25` trên Desktop)**:
   - **Cột 1 (`_AboutColumn`)**: Logo badge `DHHSHOP`, tên cửa hàng và mô tả chân trang đồng bộ từ `storeSettingsProvider`.
   - **Cột 2 (`Về DHHShop`)**: 3 liên kết `Giới thiệu` (`/info/about`), `Tuyển dụng` (`/info/careers`), `Liên hệ` (`/info/contact`).
   - **Cột 3 (`Hỗ trợ khách hàng`)**: 4 liên kết `Chính sách bảo hành` (`/info/warranty`), `Đổi trả 7 ngày` (`/info/return7`), `Hướng dẫn thanh toán` (`/info/payguide`), `Tra cứu đơn hàng` (`/info/track`).
   - **Cột 4 (`StoreInfoColumn`)**: Địa chỉ, SĐT, giờ mở cửa, huy hiệu chân trang (`footerBadge`) đọc động từ `settings/store`, khung `_StoreMapPlaceholder` (`📍 Vị trí cửa hàng`, ẩn/hiện theo `store.showMap`), và 4 chip phương thức thanh toán (`VietQR`, `EMVCo`, `COD`, `Visa/Mastercard`).
3. **Thanh Bản quyền Đáy trang**: Nền `#F2F3FF`, hiển thị chuỗi `store.copyright` (mặc định `© 2026 DHHShop. Bản quyền thuộc DHHShop.`) bên trái và dòng mô tả tiêu chuẩn thiết kế bên phải trên màn hình rộng.

---

## CHƯƠNG 6: GIỎ HÀNG REALTIME, KHUYẾN MÃI VOUCHER & QUY TRÌNH ĐẶT HÀNG CHECKOUT

Chương này trình bày chi tiết kiến trúc kỹ thuật, luồng dữ liệu thời gian thực (realtime), thuật toán tính giá – khuyến mãi – phí vận chuyển và quy trình khởi tạo đơn hàng nguyên tử (atomic batch) của hệ thống **DHHShop** thông qua các tệp nguồn: `lib/features/cart/cart_controller.dart`, `lib/features/cart/cart_screen.dart`, `lib/features/cart/checkout_screen.dart`, `lib/repositories/cart_repository.dart`, `lib/repositories/order_repository.dart` và `lib/models/voucher_settings.dart`.

---

### 6.1. Kiến trúc Giỏ hàng Realtime, Đồng bộ Firestore & Khoá Biến thể (`cartKey`)

#### 6.1.1. Mô hình trạng thái lai (Hybrid Local + Firestore Sync)
Hệ thống giỏ hàng được xây dựng bằng Riverpod 3 (`NotifierProvider`) nhằm đảm bảo **khách vãng lai (Guest)** vẫn có thể thêm/sửa/xoá sản phẩm mượt mà mà không bắt buộc đăng nhập trước, đồng thời **người dùng đã đăng nhập** được đồng bộ dữ liệu bền vững lên Cloud Firestore:

- **Nguồn dữ liệu cục bộ (`cartProvider`)**: `CartNotifier` quản lý `Map<String, int>` ánh xạ `cartKey -> quantity`. Mọi thao tác thêm (`add`), cập nhật số lượng (`setQuantity`), xoá đơn (`remove`), xoá nhiều (`removeMultiple`), xoá toàn bộ hàng hết kho (`removeAllOutOfStock`) và xoá sạch (`clear`) đều cập nhật trạng thái cục bộ ngay lập tức (optimistic UI), sau đó gọi `_sync(...)` theo cơ chế *fire-and-forget* lên `CartRepository` (bỏ qua lỗi nếu là Guest hoặc mất kết nối tạm thời).
- **Nguồn dữ liệu Firestore (`CartRepository`)**: Lưu trữ tại đường dẫn `users/{uid}/carts/active/items/{cartKey}` với hai trường `quantity` (`int > 0`) và `created_at` (`FieldValue.serverTimestamp()`). Khi `uid == null` (Guest), các phương thức ghi (`upsertEntry`, `removeEntry`, `clear`) tự động trở thành *no-op*.
- **Tự động nạp giỏ khi đổi phiên đăng nhập (`cartHydratorProvider`)**: Lắng nghe `authStateProvider` xuyên suốt vòng đời ứng dụng:
  - Khi người dùng **đăng nhập** (`uid != null`): đọc một lần từ `cartRepositoryProvider.entriesStream().first`; nếu Firestore có dữ liệu, gọi `notifier.replaceAll(entries)` để nạp vào `cartProvider` và **tự động chọn (tick) toàn bộ** các dòng sản phẩm vừa nạp.
  - Khi người dùng **đăng xuất** (`uid == null`): gọi `notifier.clear()` để làm sạch giỏ hàng cục bộ và xoá vùng chọn.
- **Bộ đếm badge trên thanh điều hướng (`cartCountProvider`)**: Tính tổng số lượng đơn vị sản phẩm đang có trong giỏ: $\sum \text{cart.values}$.

#### 6.1.2. Cơ chế Khoá Biến thể (`cartKey`) & Phân giải Dòng giỏ hàng (`CartLine`)
Để cho phép cùng một sản phẩm (ví dụ *MacBook Pro M3*) tồn tại nhiều phân loại độc lập trong giỏ hàng (ví dụ *RAM 16GB / Màu Bạc* và *RAM 32GB / Màu Đen*), hệ thống chuẩn hoá khoá định danh bằng hàm `buildCartKey(String productId, [Map<String, String>? options])`:

1. Nếu `options` rỗng hoặc `null` $\rightarrow$ trả về chính `productId`.
2. Nếu có `options`: sắp xếp tên thuộc tính (`keys`) theo thứ tự bảng chữ cái (đảm bảo tính tất định bất kể thứ tự người dùng bấm chọn), lọc bỏ giá trị rỗng, mã hoá URL (`Uri.encodeComponent`) từng cặp `key=value`, nối với nhau bằng `&`, sau đó ghép vào sau dấu phân cách `::`:
   ```text
   <productId>::<encodedKey1>=<encodedVal1>&<encodedKey2>=<encodedVal2>
   ```
3. Khi cần truy xuất ngược:
   - `getBaseProductId(cartKey)`: cắt phần trước `::` để lấy `productId` gốc truy vấn Firestore.
   - `getCartKeyOptions(cartKey)`: tách phần sau `::` theo `&` và `=`, giải mã `Uri.decodeComponent` thành `Map<String, String>`.

Provider `cartLinesProvider` kết hợp `cartProvider` với `productProvider(productId)` và `productStockProvider(productId)` để tạo danh sách `CartLine`:
- Duyệt qua các tuỳ chọn sản phẩm (`product.options`), cộng dồn chênh lệch giá (`priceDiff += choice.priceDiff`) và trích xuất ảnh riêng của biến thể (`customImageData`) nếu có.
- Các thuộc tính tính toán chuẩn trên `CartLine`:
  - `inStock = stockAvailable > 0`
  - `effectiveQuantity = (inStock && quantity > stockAvailable) ? stockAvailable : quantity` (tự động giới hạn theo tồn kho khả dụng).
  - `unitPrice = (product?.price ?? 0) + priceDiff`
  - `lineTotal = unitPrice * effectiveQuantity`

#### 6.1.3. Gom nhóm Sản phẩm Cha – Biến thể Con (`CartProductGroup`)
Hàm `groupCartLinesByProduct(List<CartLine> lines)` gom các `CartLine` có cùng `productId` theo đúng thứ tự xuất hiện:
- **Từ 2 phân loại trở lên (`group.lines.length >= 2`)**: Hiển thị trong thẻ nhóm `_CartProductGroupCard` (`cart-group-<productId>`) gồm:
  - Header nhóm: Checkbox chọn/bỏ chọn cả nhóm (`cart-group-checkbox-<productId>`), ảnh thu nhỏ sản phẩm cha, badge `<N> phân loại`, tên sản phẩm cha, dòng tổng kết `Tổng nhóm (<totalEffectiveQuantity> sp): <groupSubtotal>` và nút thùng rác (`cart-group-delete-<productId>`) mở hộp thoại xác nhận *"Xoá toàn bộ phân loại của sản phẩm này?"* (*"Xoá nhóm sản phẩm"* / *"Giữ lại"*).
  - Thân thẻ: liệt kê từng `_CartItemCard(isGroupedChild: true)` ngăn cách bằng đường kẻ mảnh.
- **Chỉ 1 phân loại**: Hiển thị thẻ `_CartItemCard` độc lập kèm thanh tiêu đề hiển thị danh mục (`Danh mục: <categoryId>` hoặc `Sản phẩm công nghệ chính hãng`) và badge `Bảo hành chính hãng`.

---

### 6.2. Cơ chế Chọn sản phẩm 2 chiều (`cartSelectionProvider`) & Kiểm soát Tồn kho

#### 6.2.1. Lưu bền vững trạng thái chọn (`cartSelectionProvider`)
Khác với giỏ hàng chỉ chọn mua toàn bộ, DHHShop cho phép khách hàng tick chọn linh hoạt từng biến thể để thanh toán từng phần thông qua `CartSelectionNotifier` (`AsyncNotifierProvider<CartSelectionNotifier, Set<String>>`):

- **Lưu trữ bền vững**: Ghi danh sách `cartKey` đã chọn vào `SharedPreferences` dưới khoá `'cart_selection'` (tự động ánh xạ sang `localStorage` trên trình duyệt Web) để không bị mất dấu tick khi nhấn F5/tải lại trang.
- **Quy tắc đồng bộ 2 chiều**:
  - Thêm sản phẩm mới (`CartNotifier.add`) $\rightarrow$ gọi `selectAll(state.keys.toList())` để tự động tick toàn bộ giỏ hàng.
  - Đặt số lượng cho mục mới (`setQuantity` khi chưa có trong `state`) $\rightarrow$ tự động tick mục đó qua `toggleGroup([productId], select: true)`.
  - Xoá sản phẩm (`remove`, `removeMultiple`, `removeAllOutOfStock`) $\rightarrow$ gọi `prune(removedIds)` để loại bỏ các khoá đã xoá khỏi tập chọn.
  - Bỏ chọn 1 biến thể $\rightarrow$ checkbox nhóm cha và checkbox `Chọn tất cả (<N> món)` tự động bỏ dấu tick; tick lại toàn bộ các biến thể còn hàng $\rightarrow$ checkbox nhóm cha và `Chọn tất cả` tự động sáng trở lại.
  - **Khoá chọn hàng hết kho**: Mọi `CartLine` có `!inStock` đều bị vô hiệu hoá checkbox (`onChanged: null`) và bị loại hoàn toàn khỏi `selectedCartLinesProvider`, `cartSelectedSubtotalProvider` và `cartSelectedCountProvider`.
- **Xoá hàng loạt**: Khi `selection.isNotEmpty`, thanh tiêu đề hiện nút `Xoá đã chọn` (Desktop) / `Xoá (<N>)` (Mobile) (`cart-bulk-delete-button`), mở hộp thoại xác nhận *"Xoá sản phẩm đã chọn?"* (*"Bạn có chắc muốn xoá N sản phẩm đã chọn khỏi giỏ hàng không?"*).

#### 6.2.2. Kiểm soát Tồn kho (Stock Cap Validation) & Stepper Số lượng
Màn hình giỏ hàng (`CartScreen`) áp dụng kiểm tra tồn kho nghiêm ngặt ở 4 điểm chạm:

1. **Banner cảnh báo hết hàng toàn cục**: Nếu giỏ có ít nhất 1 sản phẩm `stockAvailable <= 0`, hiển thị `CustomerBanner` nền đỏ (`crimsonBg`) với tiêu đề *"Sản phẩm đã hết hàng, không thể thanh toán"*, liệt kê tối đa 2 tên sản phẩm (`…` nếu nhiều hơn) kèm nút **`Xoá hết sản phẩm hết hàng`** (`removeAllOutOfStock`).
2. **Badge tồn kho trên từng dòng (`_buildStockBadge`)**:
   - `stockAvailable <= 0`: Badge đỏ **`Hết hàng`**.
   - `1 <= stockAvailable <= 5`: Badge cam **`Còn hàng (Tồn: X)`**.
   - `stockAvailable > 5`: Badge xanh navy **`Còn X sản phẩm`**.
3. **Banner cảnh báo vượt tồn kho (`exceedsStock`)**: Khi `inStock && quantity > stockAvailable` (ví dụ tồn kho vừa giảm do người khác mua trước), hiển thị banner vàng: *"Kho chỉ còn X sp (đang tính Y sp)"* kèm liên kết **`Đồng bộ`** để cập nhật ngay số lượng trong giỏ về `stockAvailable`.
4. **Bộ điều khiển số lượng (`_Stepper` & `_QuantityInputDialog`)**:
   - **Nút giảm (`-`)**: Nếu `effectiveQuantity > 1`, giảm đi 1. Nếu `effectiveQuantity == 1`, mở hộp thoại xác nhận *"Xoá sản phẩm khỏi giỏ hàng?"* (*"Số lượng tối thiểu là 1. Bạn có muốn xoá \"...\" khỏi giỏ hàng không?"* — nút `Xoá sản phẩm` / `Giữ lại`).
   - **Nút tăng (`+`)**: Nếu `effectiveQuantity >= stockAvailable`, chặn tăng, hiện SnackBar vàng **`Mua tối đa <stockAvailable> sản phẩm`** (đồng thời tự đồng bộ nếu `quantity > stockAvailable`).
   - **Nhập tay trực tiếp**: Chạm vào ô số ở giữa (`cart-qty-display-<cartKey>`) mở hộp thoại `_QuantityInputDialog` (*"Nhập số lượng mua"*, chỉ nhận ký tự số `FilteringTextInputFormatter.digitsOnly`, nhãn `Số lượng (1 - <stockAvailable>)`):
     - Nhập `< 1` $\rightarrow$ ép về `1` và hiện SnackBar **`Mua tối thiểu 1 sản phẩm`**.
     - Nhập `> stockAvailable` $\rightarrow$ ép về `stockAvailable` và hiện SnackBar **`Mua tối đa <stockAvailable> sản phẩm`**.

#### 6.2.3. Bố cục Responsive & Thanh tiến độ Freeship theo Hạng Thành viên
- **Banner tiêu đề**: Hiển thị *"Giỏ hàng của bạn"*, số lượng *"Bạn đang có `<totalUnits>` sản phẩm (`<totalItems>` phân loại)"* và chip tin cậy *"Thanh toán bảo mật chuẩn PCI-DSS & VietQR EMVCo"*.
- **Thẻ Tiến độ Freeship (`_buildShippingProgressCard`)**: Tiêu đề `ƯU ĐÃI VẬN CHUYỂN TOÀN QUỐC`, pill trạng thái `Đã Đạt` hoặc `<XX>%` cùng `LinearProgressIndicator`, thay đổi linh hoạt theo `CustomerTier`:
  - Hạng `Vàng` / `VIP Kim Cương` (`freeShipThreshold == 0`): *"Đặc quyền `<tier.label>`: MIỄN PHÍ VẬN CHUYỂN toàn quốc cho mọi đơn hàng!"*
  - Đã đạt mốc (`selectedSubtotal >= freeShipThreshold`): *"Đơn hàng của bạn đã đạt điều kiện MIỄN PHÍ VẬN CHUYỂN toàn quốc (áp dụng từ `<targetThreshold>`)!"*
  - Chưa đạt mốc: *"Mua thêm `<remaining>` để nhận MIỄN PHÍ VẬN CHUYỂN (mốc `<targetThreshold>` • VAT `<vatRatePercent>`%)"*
- **Responsive**: Desktop (`width >= 960`) chia 2 cột gồm danh sách sản phẩm bên trái và sidebar bên phải (`420px` khi `width >= 1120`, `350px` khi `960–1119`). Dưới `960px`, giao diện xếp dọc và ghim thanh `_MobileCartBottomBar` ở cạnh dưới (gồm Checkbox `Tất cả`, `Tổng thanh toán`, nhãn `Tiết kiệm ...` và nút `Mua hàng (<selectedCount>)`).

---

### 6.3. Hệ thống Mã Khuyến mãi (Voucher) & Giới hạn 1 Lần / Tài khoản

#### 6.3.1. Mô hình cấu hình động (`settings/vouchers`)
Danh sách mã giảm giá được đọc realtime từ Firestore document `settings/vouchers` (`VoucherSettings` & `VoucherItemConfig`). Nếu chưa có cấu hình trên server, hệ thống sử dụng bộ 4 mã mặc định (`VoucherSettings.defaults()`):

| Mã Voucher | Tiêu đề ưu đãi | Mức giảm (`discountAmount`) | Đơn tối thiểu (`minOrderAmount`) | Nhãn (`badge`) | Ghi chú |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **`DHHFLASH2026`** | Giảm 100.000₫ | `100.000₫` | `0₫` | `Flash Sale` | Mã mặc định trong `SelectedVoucherNotifier` |
| **`DHHTECH250K`** | Giảm 250.000₫ | `250.000₫` | `10.000.000₫` | `Đơn từ 10Tr` | Dành cho đơn linh kiện/thiết bị tầm trung |
| **`DHHPRO500K`** | Giảm 500.000₫ | `500.000₫` | `25.000.000₫` | `Đơn từ 25Tr` | Dành cho đơn Laptop / PC cấu hình cao |
| **`DHHVIP1TR`** | Giảm 1.000.000₫ | `1.000.000₫` | `50.000.000₫` | `Siêu ưu đãi` | Dành cho đơn Workstation / Flagship |

Hàm kiểm tra điều kiện và tính tiền giảm trên `VoucherItemConfig`:
- `isEligible(subtotal) = enabled && subtotal > 0 && subtotal >= minOrderAmount`
- `remainingToUnlock(subtotal) = max(0, minOrderAmount - subtotal)`
- `calculateDiscount(subtotal) = isEligible(subtotal) ? min(discountAmount, subtotal) : 0` (đảm bảo tiền giảm không bao giờ vượt quá tạm tính).

#### 6.3.2. Cơ chế theo dõi 1 lần / tài khoản (`usedVoucherCodesProvider`)
Trong `lib/features/orders/order_providers.dart`, `usedVoucherCodesProvider` theo dõi realtime luồng đơn hàng của người dùng (`myOrdersProvider`):
```dart
orders
  .where((o) => o.status != OrderStatus.canceled && o.voucherCode != null && o.voucherCode!.trim().isNotEmpty)
  .map((o) => o.voucherCode!.trim().toUpperCase())
  .toSet()
```
- **Chặn tái sử dụng**: Mọi mã đã gắn với một đơn hàng không bị huỷ đều bị đưa vào tập `usedCodes`. Cả `_findVoucherConfig` (tại Giỏ hàng) lẫn vòng lặp đối chiếu tại Checkout đều tự động bỏ qua các mã thuộc `usedCodes`.
- **Hoàn mã khi huỷ đơn**: Vì điều kiện lọc loại trừ `OrderStatus.canceled`, nếu khách hàng huỷ một đơn `pending` có áp dụng voucher (hoặc đơn VietQR tự động huỷ quá hạn 15 phút), mã khuyến mãi đó lập tức được giải phóng để tài khoản sử dụng lại.

#### 6.3.3. Trải nghiệm tương tác trên thẻ Voucher (`_buildVoucherCard`)
Thẻ `Mã Khuyến Mãi Shop` (`cart-voucher-card`) chỉ hiển thị khi `voucherSettings.enabled == true`, bao gồm:
1. **Header**: Tiêu đề `Mã Khuyến Mãi Shop` và badge `<usableCount> mã khả dụng` (đếm các mã đang bật chưa nằm trong `usedVouchers`).
2. **Ô nhập mã thủ công (`_applyTypedVoucher`)**: Ô `TextField` (`NHẬP MÃ ƯU ĐÃI...`, tự viết hoa) + nút **`Áp dụng`**. Kiểm tra tuần tự 3 kịch bản lỗi:
   - Đã sử dụng: SnackBar đỏ *"Bạn đã sử dụng mã \"`<CODE>`\" rồi (mỗi tài khoản chỉ dùng 1 lần)."*
   - Không tồn tại / bị tắt: SnackBar đỏ *"Không tìm thấy mã ưu đãi \"`<CODE>`\" khả dụng."*
   - Chưa chọn sản phẩm hoặc chưa đủ giá trị tối thiểu: SnackBar vàng *"Vui lòng chọn ít nhất 1 sản phẩm trong giỏ hàng để dùng mã `<CODE>`."* hoặc *"Đơn hàng cần mua thêm `<needed>` để áp dụng mã `<CODE>` (Tối thiểu `<minOrderAmount>`)."*
   - Hợp lệ: chọn mã và hiện SnackBar xanh *"Đã chọn mã \"`<CODE>`\" — `<title>` thành công!"*
3. **Lưới thẻ chọn nhanh (`_buildSelectableVoucherTile`)**: Tự động xếp 2 cột khi chiều rộng thẻ $\ge 360\text{px}$, hiển thị trực quan 4 trạng thái:
   - **Đang dùng (`active`)**: Viền cam `flame`, nền `#FFF7ED`, icon tích tròn, badge **`Đang dùng`**. Chạm lại sẽ bỏ chọn.
   - **Khả dụng (`eligible`)**: Nền `surfaceLow`, icon vòng tròn mở, chú thích `Mọi đơn hàng` hoặc `Đơn từ <minOrderAmount>`.
   - **Chưa đủ điều kiện**: Icon ổ khoá, chú thích `Chọn SP để dùng` hoặc `Thiếu <remaining>`.
   - **Đã sử dụng (`isUsed`)**: Khoá bấm (`onTap: null`), icon ổ khoá, chú thích **`Đã sử dụng (1 lần/TK)`**.
4. **Banner phản hồi & nút `Bỏ chọn mã`** (`cart-voucher-clear-btn`):
   - Khi đang áp dụng giảm giá: banner xanh lá *"Đã áp dụng \"`<CODE>`\" — Giảm `<appliedDiscount>`"* + nút `Bỏ chọn mã`.
   - Khi mã đang chọn nhưng giỏ bị bỏ bớt sản phẩm dẫn tới không đủ điều kiện: banner vàng *"Mã \"`<CODE>`\" cần tối thiểu `<minOrderAmount>`"* + nút `Bỏ chọn mã`.

#### 6.3.4. Cộng hưởng Ưu đãi Hạng Thành viên (`CustomerTier`)
Bên cạnh Voucher, hệ thống tự động tính chiết khấu theo hạng khách hàng (`currentCustomerLoyaltyProvider`), được cộng dồn trực tiếp tại cả Giỏ hàng và Checkout:

| Hạng Thành viên | Chi tiêu tích luỹ hợp lệ | Giảm thêm (%) | Mức giảm tối đa | Mốc Miễn phí vận chuyển |
| :--- | :---: | :---: | :---: | :---: |
| **Khách mới** (`newbie`) | `0₫` (0 đơn) | `0%` | `0₫` | Đơn từ `5.000.000₫` |
| **Thành viên** (`member`) | Có $\ge 1$ đơn | `0.5%` | `50.000₫` | Đơn từ `3.000.000₫` |
| **Hạng Bạc** (`silver`) | Từ `5.000.000₫` | `1%` | `150.000₫` | Đơn từ `2.000.000₫` |
| **Hạng Vàng** (`gold`) | Từ `20.000.000₫` | `2%` | `400.000₫` | **Miễn phí mọi đơn (`0₫`)** |
| **VIP Kim Cương** (`vip`) | Từ `50.000.000₫` | `3%` | `1.000.000₫` | **Miễn phí mọi đơn (`0₫`)** |

---

### 6.4. Quy trình Đặt hàng Checkout (`/checkout`)

#### 6.4.1. Thanh tiến trình 3 bước & Bố cục Split 7:5
- **Kiểm tra đầu vào**: Nếu `selectedCartLinesProvider` rỗng (khi đã tải xong), hiển thị `AppEmptyState` *"Không có sản phẩm nào được chọn"* cùng nút **`Quay lại Giỏ hàng`** (`/cart`).
- **Thanh tiến trình 3 bước (`CheckoutFlowStepper`)**: Thành phần dùng chung cho `/checkout` (`activeStep: 2`), `/qr` (`activeStep: 2, isQrPayment: true`) và `/order-success` (`activeStep: 3`):
  1. `1. Giỏ hàng` — phụ đề `Đã xác nhận <N> món`.
  2. `2. Giao hàng & Thanh toán` — phụ đề `• Đang xử lý` (Checkout) hoặc `• Chờ quét mã VietQR` (QR).
  3. `3. Hoàn tất đơn hàng` — phụ đề `Biên nhận & Bảo hành` (chờ) / `Đã hoàn tất` (xong, màu xanh `emerald`).
- **Bố cục Split 7:5**: Trên Desktop (`width >= 920`, `maxWidth: 1200`), cột trái (`flex: 7`) chứa 3 thẻ biểu mẫu và cột phải (`flex: 5`) chứa thẻ `StitchAccentCard` (thẻ trắng có vạch accent gradient trên cùng `#00288E -> #A73A00`) tóm tắt giỏ hàng, công thức tiền và nút xác nhận đặt hàng. Trên Mobile/Tablet (`width < 920`), giao diện xếp dọc và ghim thanh `_buildMobileBottomBar` ở cạnh dưới.

#### 6.4.2. Sổ địa chỉ Radio Cards & Form Địa chỉ Thủ công (Card 1)
- **Tự động điền hồ sơ**: Khi mở màn hình, `initState` đọc `userProfileProvider(uid)` để tự điền sẵn `displayName`, `phone` và `invoiceEmail` nếu ô nhập đang trống.
- **Khách đã có Sổ địa chỉ (`userAddressesProvider(uid)` không rỗng)**:
  - Tự động áp dụng địa chỉ đầu tiên (`addresses.first`) làm địa chỉ nhận hàng mặc định.
  - Hiển thị tối đa 2 thẻ radio `_buildSavedAddressRadioCard` trực tiếp trên màn hình (gồm tên người nhận, `• SĐT`, badge hạng thành viên, badge **`MẶC ĐỊNH`** nếu `isDefault == true`, và địa chỉ đầy đủ).
  - Cung cấp 3 điểm thao tác nhanh: nút **`Sổ địa chỉ lưu sẵn (<N>)`** ở góc phải thẻ, nút **`Thay đổi địa chỉ nhận hàng`** (mở BottomSheet danh sách toàn bộ địa chỉ đã lưu) và nút **`Thêm địa chỉ mới`** (mở `showAddressFormDialog` lưu thẳng lên Firestore và tự chọn ngay).
- **Khách chưa có Sổ địa chỉ**: Hiển thị `_buildManualAddressInputs()` sử dụng `AddressFormFields` với danh mục chuẩn **63 Tỉnh/Thành phố & Quận/Huyện Việt Nam** (`VnLocations`), kèm checkbox **`Lưu địa chỉ này vào Sổ địa chỉ để dùng cho các đơn hàng sau`** (`_saveNewAddressToBook`). Mọi thay đổi ở ô Tỉnh/TP hoặc Quận/Huyện đều kích hoạt `_onAddressTextChanged` để tính lại phí vận chuyển ngay lập tức.

#### 6.4.3. Hệ thống Tính phí Vận chuyển 4 Cấp độ (`DeliveryZone.matchAddress`)
Trước khi khớp vùng, hệ thống chuẩn hoá tên Tỉnh/TP bằng `VnLocations.canonicalProvinceName` (hỗ trợ các cách viết tắt phổ biến như `HN`, `HCM`, `TP.HCM`, `Sài Gòn`, `ĐN`, `HP`, `CT`) và xác định tính chất nội/ngoại thành bằng `VnLocations.isInnerCityDistrict` (dựa trên danh sách quận nội thành chuẩn của 5 TP trực thuộc Trung ương; với 58 tỉnh còn lại, các đơn vị bắt đầu bằng `TP.` / `Thành phố` là `Nội thành`, còn lại là `Ngoại thành`).

Hàm `DeliveryZone.matchAddress(city, district, zones)` duyệt các vùng đang hoạt động (`isActive && deleted_at == null`) và chọn kết quả theo **4 cấp độ ưu tiên giảm dần**:

1. **Ưu tiên 1 — Khớp Quận/Huyện cụ thể (`exactDistrictMatch`)**: Trùng Tỉnh/TP và trùng chính xác (hoặc chứa chuỗi con) tên Quận/Huyện cụ thể. Khi khớp cấp 1, vòng lặp lập tức dừng (`break`).
2. **Ưu tiên 2 — Khớp phạm vi Nội thành / Ngoại thành (`scopeMatch`)**: Trùng Tỉnh/TP và `z.district` khớp với `Nội thành` hoặc `Ngoại thành` tương ứng của Quận/Huyện khách chọn.
3. **Ưu tiên 3 — Khớp toàn Tỉnh/Thành phố (`wholeCityMatch`)**: Trùng Tỉnh/TP và vùng cấu hình có `z.district` rỗng (áp dụng đồng giá cho cả tỉnh).
4. **Ưu tiên 4 — Phí giao hàng liên tỉnh (`null` $\rightarrow$ `outsideFee`)**: Không khớp bất kỳ vùng nào trong `delivery_zones` $\rightarrow$ sử dụng `settings/store.delivery_fee_flat` (mặc định **`35.000₫`**).

**Bảng phí vận chuyển 4 tầng chuẩn (`AdminRepository.defaultDeliveryZonePresets`)**:

| Tầng phí | Khu vực áp dụng | Mức phí chuẩn | Cơ chế khớp |
| :---: | :--- | :---: | :--- |
| **Tầng 1** | **Nội thành 3 TP lớn**: Hà Nội (12 quận), TP. Hồ Chí Minh (17 quận/TP. Thủ Đức), Đà Nẵng (6 quận) | **`0₫` (Miễn phí)** | Cấp 2 (`Nội thành`) |
| **Tầng 2** | **Ngoại thành 3 TP lớn** (Hà Nội, TP. HCM, Đà Nẵng) & **Nội thành** Hải Phòng (7 quận), Cần Thơ (5 quận) | **`15.000₫`** | Cấp 2 (`Ngoại thành` / `Nội thành`) |
| **Tầng 3** | **Tỉnh vệ tinh toàn tỉnh**: Bắc Ninh, Hưng Yên, Bình Dương, Đồng Nai (`20.000₫`)<br>**Ngoại thành** Hải Phòng, Cần Thơ (`25.000₫`) | **`20.000₫` – `25.000₫`** | Cấp 3 (Toàn tỉnh) / Cấp 2 (`Ngoại thành`) |
| **Tầng 4** | **Liên tỉnh / Ngoại tỉnh**: Toàn bộ các Tỉnh/TP còn lại không có cấu hình riêng trong `delivery_zones` | **`35.000₫`** | Cấp 4 (Fallback `outsideFee`) |

> **Lưu ý đặc quyền Hạng thành viên**: Nếu `tier.isFreeShipping(subtotal) == true` (đạt mốc chi tiêu của hạng hoặc là hạng Vàng / VIP Kim Cương), `deliveryFee` cuối cùng luôn được ưu tiên gán bằng **`0₫`** bất kể vùng giao hàng.

**Thông điệp Banner Vùng Giao Hàng trên Checkout**:
- Khớp vùng miễn phí (`areaFee <= 0`, nền xanh `emeraldBg`):
  - `Nội thành <TP> (<Quận>) — Miễn phí vận chuyển (0₫)` (hoặc `Giao nội thành <TP> (<Quận>) — Miễn phí vận chuyển (0₫)`).
- Khớp vùng có phí (nền `surfaceLow`):
  - `Ngoại thành <TP> (<Quận>) — Phí vận chuyển: <areaFee>`
  - `Nội thành <TP> (<Quận>) — Phí vận chuyển: <areaFee>`
  - `Khu vực <TP> (<Quận>) — Phí vận chuyển: <areaFee>`
- Giao hàng liên tỉnh (`matched == null`, nền `surfaceLow`):
  - `Giao hàng liên tỉnh (<TP>) — Phí vận chuyển ngoại tỉnh: 35.000₫`

#### 6.4.4. Thẻ Đính kèm Phiếu Thu Cũ Đổi Mới (Trade-In Quote)
Nếu khách hàng đã hoàn tất định giá máy cũ qua công cụ 3 bước (`showTradeInEstimatorDialog`), phiếu báo giá được lưu trong `activeTradeInQuoteProvider` và tự động hiển thị trên Checkout dưới dạng thẻ xanh lá (`emeraldBg`):
- **Tiêu đề**: `Đính kèm Phiếu Thu Cũ <quoteCode> (<device.name>)` kèm nút đóng (`X` — tooltip `Gỡ phiếu thu cũ`) gọi `clearQuote()`.
- **Nội dung**: *"Dự kiến thu cũ + trợ giá: `<totalCredit>` (`<storage>` · `<condition>`). Kỹ thuật viên sẽ kiểm tra & thu máy tại nhà khi giao đơn hàng này."*
- **Ghi vào ghi chú đơn hàng (`combinedNote`)**: Khi bấm đặt hàng, hệ thống tự động gọi `activeTradeIn.toOrderNoteSummary()` sinh chuỗi tóm tắt chuẩn:
  ```text
  [THU CŨ ĐỔI MỚI TI-xxxxxx] <Tên máy> (<Dung lượng>, <Tình trạng>, <Phụ kiện>) — Dự kiến thu+trợ giá: <totalCredit>. KTV kiểm tra & thu máy tại nhà.
  ```
  Nếu khách có nhập thêm ghi chú cho shipper (`_noteController`, tối đa 250 ký tự), hai phần được nối bằng dấu phân cách ` | ` và lưu vào `shipping.note`.

#### 6.4.5. Hoá đơn GTGT Điện tử (VAT — Card 2)
Hiển thị khi Admin bật `operationsSettings.enableVatInvoice == true`, điều khiển bằng công tắc `Switch.adaptive` (`_requireInvoice`), nêu rõ thuế suất `opsSettings.vatRatePercent`. Khi bật, 4 trường bắt buộc được kiểm tra chặt bởi `FormState.validate()`:
1. **`Mã số thuế (MST) *`**: Bàn phím số, bắt buộc không rỗng và độ dài $\ge 10$ ký tự (*"Mã số thuế không hợp lệ"*).
2. **`Tên công ty / Đơn vị mua hàng *`**: Bắt buộc không rỗng.
3. **`Địa chỉ công ty (theo ĐKKD) *`**: Bắt buộc không rỗng.
4. **`Email nhận hoá đơn điện tử *`**: Bàn phím email, bắt buộc chứa ký tự `@` (*"Email nhận hoá đơn không hợp lệ"*).

Dữ liệu được đóng gói thành `InvoiceInfo` (`invoice_required: true`, `tax_code`, `company_name`, `company_address`, `invoice_email`, `invoice_issued: false`).

#### 6.4.6. Phương thức Thanh toán (VietQR vs COD) & Công thức Tổng Thanh toán
Card Phương thức thanh toán tự động đồng bộ theo hai cờ cấu hình `opsSettings.allowBankTransfer` và `opsSettings.allowCod` (nếu phương thức đang chọn bị tắt, hệ thống tự động chuyển sang phương thức còn lại):
- **Chuyển khoản VietQR EMVCo** (mặc định, gắn badge cam **`KHUYÊN DÙNG`**): Khi chọn, bung thẻ xem trước `_buildVietQrInlinePreviewCard` gồm badge `MIỄN PHÍ GD`, ảnh QR Napas 247 xem trước (`content: 'DHHTHANHTOAN'`), số tiền, tên chủ tài khoản, số tài khoản kèm nút `Copy` nhanh, và lưu ý mã chính thức kèm mã đơn hàng sẽ được kích hoạt ngay sau khi bấm đặt hàng. Nút CTA chính hiển thị: **`Xác nhận & Thanh toán VietQR →`**.
- **Thanh toán tiền mặt khi nhận hàng (COD)**: *"Kiểm tra hàng và thanh toán trực tiếp cho nhân viên giao hàng"*. Nút CTA chính hiển thị: **`Xác nhận đặt hàng (COD) →`**.
- **Khối Cam kết & Điều khoản**: Liệt kê 3 cam kết (`100% Linh kiện & Thiết bị điện tử chính hãng`, `Đồng kiểm khi nhận hàng — Được mở kiểm tra cùng shipper`, `Bảo hành đổi mới 30 ngày nếu có lỗi kỹ thuật từ nhà sản xuất`) và checkbox bắt buộc **`Tôi đồng ý với Quy chế hoạt động và Chính sách bảo hành của DHHShop`** (`_agreeTerms`, mặc định `true`; nếu bỏ tick, nút đặt hàng bị vô hiệu hoá và hiện SnackBar lỗi nếu gửi).

**Công thức tính Tổng Thanh toán chính xác (Grand Total Formula)**:
$$\text{subtotal} = \sum_{i=1}^{n} \Big(\big(\text{price}_i + \text{priceDiff}_i\big) \times \text{effectiveQuantity}_i\Big)$$
$$\text{tierDiscount} = \min\left(\text{round}\!\left(\text{subtotal} \times \frac{\text{tier.discountPercent}}{100}\right),\ \text{tier.maxDiscountAmount}\right)$$
$$\text{voucherDiscount} = \begin{cases} \min(\text{voucher.discountAmount},\ \text{subtotal}) & \text{nếu voucher hợp lệ \& chưa sử dụng} \\ 0 & \text{ngược lại} \end{cases}$$
$$\text{totalDiscount} = \min(\text{tierDiscount} + \text{voucherDiscount},\ \text{subtotal})$$
$$\text{netSubtotal} = \max(\text{subtotal} - \text{totalDiscount},\ 0)$$
$$\text{deliveryFee} = \begin{cases} 0 & \text{nếu } \text{tier.isFreeShipping}(\text{subtotal}) \\ \text{matchedAddressZone.fee} & \text{nếu khớp vùng trong } \texttt{delivery\_zones} \\ \text{outsideFee (mặc định } 35.000\text{₫)} & \text{nếu giao liên tỉnh} \end{cases}$$
$$\text{total} = \text{netSubtotal} + \text{deliveryFee}$$

#### 6.4.7. Idempotency Key & Khởi tạo Đơn hàng Nguyên tử (`WriteBatch`)
Khi người dùng xác nhận đặt hàng (`_handlePlaceOrder`):
1. Kiểm tra đăng nhập (`authStateProvider`); nếu chưa đăng nhập, chuyển sang `/login`.
2. Sinh khoá định danh đơn `orderId = orderRepo.newOrderId()` làm **Idempotency Key** — đảm bảo dù xảy ra sự cố mạng hoặc thao tác gửi lặp, dữ liệu chỉ ghi vào duy nhất một tài liệu `orders/{orderId}`.
3. Gọi `OrderRepository.placeOrder(...)` thực thi **một `FirebaseFirestore.batch()` nguyên tử** gồm 4 thao tác đồng thời (được Firestore Security Rules kiểm chứng chéo qua `getAfter()`):
   - **Ghi đơn gốc `orders/{orderId}`**: lưu `user_id`, `status: 'pending'`, `payment_method`, `payment_status: 'unpaid'`, `subtotal` (= `netSubtotal`), `delivery_fee`, `total`, thông tin giao nhận, `item_count`, `first_item_name`, `voucher_code` (nếu có), `created_at: serverTimestamp()`, và các trường `InvoiceInfo` (nếu yêu cầu VAT).
   - **Ghi snapshot sản phẩm `orders/{orderId}/items/{effectiveKey}`**: lưu cố định `product_id`, `product_name` (đã ghép hậu tố biến thể `(Màu, Dung lượng)`), `unit_price`, `quantity` để việc đổi giá/tên sản phẩm về sau không ảnh hưởng lịch sử đơn hàng.
   - **Ghi nhật ký trạng thái đầu tiên `orders/{orderId}/history/{autoId}`**: `from_status: ''`, `to_status: 'pending'`, `actor_id: uid`, `created_at: serverTimestamp()`.
   - **Xoá các dòng đã mua khỏi giỏ Firestore**: `batch.delete(users/{uid}/carts/active/items/{effectiveKey})` (giữ nguyên các sản phẩm không được chọn mua).
   - *(Nguyên tắc phân quyền kho)*: Khách hàng không ghi trực tiếp vào collection `inventory`; tồn kho chỉ được Seller giữ/trừ khi duyệt xác nhận đơn.
4. Hậu xử lý sau khi `batch.commit()` thành công:
   - Nếu khách tích `_saveNewAddressToBook` (khi nhập tay), lưu địa chỉ mới vào `users/{uid}/addresses`.
   - Xoá các `cartKey` đã mua khỏi `cartProvider` cục bộ và đặt lại `selectedVoucherCodeProvider` về `null`.
   - Điều hướng tức thì:
     - Nếu `PaymentMethod.bankTransfer` $\rightarrow$ `context.go('/qr?orderId=$orderId')`.
     - Nếu `PaymentMethod.cod` $\rightarrow$ `context.go('/order-success?orderId=$orderId&method=cod')`.

---

## CHƯƠNG 7: CỔNG THANH TOÁN VIETQR EMVCO, ĐỐI SOÁT SEPAY 4 KỊCH BẢN & VÒNG ĐỜI ĐƠN HÀNG

Chương này phân tích chuyên sâu cơ chế sinh mã thanh toán VietQR chuẩn EMVCo, giới hạn thời gian thanh toán 15 phút kèm cơ chế tự động huỷ đơn đa màn hình, quy trình đối soát ngân hàng tự động SePay với đầy đủ 4 kịch bản thực tế, và toàn bộ vòng đời theo dõi – huỷ đơn – đổi trả/hoàn tiền 7 ngày (`lib/core/vietqr.dart`, `lib/core/sepay_service.dart`, `lib/features/cart/qr_payment_screen.dart`, `lib/features/cart/order_success_screen.dart`, `lib/features/orders/orders_screen.dart`, `lib/features/orders/order_detail_screen.dart`, `lib/features/orders/order_providers.dart`, `lib/models/order.dart`).

---

### 7.1. Chuẩn mã hoá VietQR EMVCo & Cổng ảnh Napas 247

Lớp tiện ích `VietQrHelper` (`lib/core/vietqr.dart`) cung cấp hai cơ chế sinh mã VietQR chuẩn Napas 247:

1. **Quick Link ảnh PNG trực tiếp (`VietQrHelper.buildQuickLink`)**:
   ```text
   https://qr.sepay.vn/img?acc=<STK>&bank=<BIN>&amount=<VND>&des=<shortCode>&template=compact
   ```
   - Sử dụng cổng ảnh PNG của SePay trả về trực tiếp `image/png` kèm header `CORS *`, khắc phục triệt để lỗi `img.vietqr.io` chuyển hướng HTTP 301 sang `.svg` khiến widget `Image.network` trên Flutter Web không thể hiển thị.
   - Thông tin ngân hàng thụ hưởng lấy động từ Firestore `settings/store` (`bankBin`, `bankAccountNo`, `bankAccountName`), có giá trị dự phòng (`970436` — Vietcombank) khi chưa cấu hình.
2. **Sinh chuỗi Payload EMVCo phía Client (`VietQrHelper.generateEmvCoPayload`)**:
   - Đóng gói dữ liệu theo cấu trúc **TLV (Tag – Length – Value)** chuẩn Napas QRIBFTTA:
     - `Tag 00`: Payload Format Indicator = `01`.
     - `Tag 01`: Point of Initiation = `12` (QR động — tự điền sẵn số tiền & nội dung).
     - `Tag 38`: Merchant Account Information gồm GUID Napas (`00` = `A000000727`), thông tin thụ hưởng (`01` = BIN + STK), và mã dịch vụ (`02` = `QRIBFTTA`).
     - `Tag 53`: Currency Code = `704` (VND); `Tag 54`: Số tiền làm tròn; `Tag 58`: Country Code = `VN`.
     - `Tag 62`: Additional Data Field với Subtag `08` chứa nội dung chuyển khoản (`order.shortCode`, dạng `DHH` + 8 ký tự đầu viết hoa của `order.id`).
     - `Tag 6304` + **CRC16-CCITT**: Tính toán mã kiểm tra 4 ký tự hex bằng đa thức `0x1021`, giá trị khởi tạo `0xFFFF`.
3. **Giao diện Màn hình Cổng Thanh toán (`/qr?orderId=...` — `QrPaymentScreen`)**:
   - Hiển thị `CheckoutFlowStepper(activeStep: 2, isQrPayment: true)`, chia 2 cột **5:6** trên Desktop (`width >= 900`):
     - **Cột trái (`_buildQrCard`)**: Tiêu đề `NAPAS 247 | VietQR`, badge `EMVCO STANDARD`, ảnh QR kích thước `280×330` (Desktop) / `240×290` (Mobile), hiển thị số tiền nổi bật, ghi chú *"Hỗ trợ hơn 40 ngân hàng & Ví điện tử (Napas 247)"*, và nút tải ảnh 1-click **`Lưu / Tải ảnh mã QR về máy`** (`triggerUrlDownload` lưu thành tệp `VietQR_<shortCode>.png`).
     - **Cột phải (`_buildDetailsCard` — `StitchAccentCard`)**: 4 dòng thông tin chạm 1-click để sao chép vào clipboard (`Ngân hàng thụ hưởng`, `Số tài khoản`, `Tên chủ tài khoản`, `Số tiền cần chuyển`), hộp nổi bật nền đào (`AppColors.flameSoft`) chứa **`NỘI DUNG CHUYỂN KHOẢN (BẮT BUỘC): DHHxxxxxxxx`** kèm nút `Sao chép`, nút chính **`Tôi đã chuyển khoản thành công`**, nút **`Xem chi tiết đơn hàng`** và nút **`Huỷ đơn hàng`** (nếu đơn đang `pending` và `awaitingTransfer`).

---

### 7.2. Cửa sổ Thanh toán 15 Phút Thời gian thực & Tự động Huỷ Đơn (Auto-Cancel)

Để tránh tình trạng đơn hàng chuyển khoản bị treo vô thời hạn gây giữ tồn kho ảo, hệ thống thiết lập quy tắc cửa sổ thanh toán nghiêm ngặt theo đồng hồ thực tế:

- **Định nghĩa tại mô hình `Order` (`lib/models/order.dart`)**:
  - `Order.vietQrPaymentWindow = Duration(minutes: 15)`.
  - `vietQrDeadline = createdAt?.add(Duration(minutes: 15))`.
  - `remainingVietQrDuration()`: tính khoảng thời gian còn lại theo `vietQrDeadline - DateTime.now()` (không bị đặt lại khi người dùng tải lại trang F5).
  - `isVietQrExpired()`: trả về `true` khi và chỉ khi thoả đồng thời 5 điều kiện:
    1. `status == OrderStatus.pending`
    2. `paymentMethod == PaymentMethod.bankTransfer`
    3. `paymentStatus == PaymentStatus.unpaid`
    4. `vietQrDeadline != null`
    5. `DateTime.now().isAfter(vietQrDeadline!)`
- **Banner đếm ngược trên `/qr` (`_buildCountdownBanner`)**:
  - Bình thường: nền đào `flameSoft`, tiêu đề `THỜI GIAN GIỮ MÃ QR`, phụ đề *"Đơn hàng `<shortCode>` tự động huỷ nếu quá hạn"*, hiển thị đồng hồ `MM:SS`.
  - Khẩn cấp ($\le 120$ giây hoặc hết hạn): chuyển sang nền đỏ `crimsonBg`, chữ đỏ `crimson`.
  - **Bảo vệ giao dịch chuyển thiếu**: Khi đồng hồ về `00:00`:
    - Nếu **chưa nhận bất kỳ đồng nào** (`totalReceived == 0`): hệ thống tự động gọi `_triggerAutoCancelIfNeeded(order)` $\rightarrow$ `OrderRepository.autoCancelIfVietQrExpired`, huỷ đơn với lý do chuẩn **`Tự động huỷ đơn hàng do quá thời hạn thanh toán VietQR 15 phút`**, dừng toàn bộ timer và hiển thị màn hình thông báo *"Đơn hàng `<shortCode>` đã bị huỷ"*.
    - Nếu **đã nhận một phần tiền (`isUnderpaid`)**: **KHÔNG tự động huỷ** để bảo toàn khoản tiền khách đã chuyển; hiển thị lớp phủ `Mã QR đã hết hạn` cùng nút **`Gia hạn thêm 15 phút`** (`_resetTimer` đặt `_deadlineOverride = now + 15m` để khách kịp chuyển bù phần còn thiếu).
- **Cơ chế Quét & Tự động Huỷ đồng bộ trên 4 Màn hình**:
  Không cần phụ thuộc Cloud Functions trả phí, hệ thống tích hợp bộ quét tự động huỷ tại 4 điểm truy cập chính của cả Khách hàng và Người bán:
  1. **`/qr` (`QrPaymentScreen`)**: `_triggerAutoCancelIfNeeded(order)` gọi `autoCancelIfVietQrExpired`.
  2. **`/orders` (`OrdersScreen`)**: `_scheduleAutoCancelExpired(allOrders, uid)` gọi `autoCancelExpiredVietQrOrders` (dùng `Set<String> _autoCancelAttempted` chống lặp).
  3. **`/order/:id` (`OrderDetailScreen`)**: `_scheduleAutoCancelIfExpired(order)` gọi `autoCancelIfVietQrExpired`.
  4. **`/seller/orders` (`SellerOrdersScreen`)**: `_scheduleAutoCancelExpired(orders)` gọi `autoCancelExpiredVietQrOrders` (mọi lỗi tranh chấp khi nhiều thiết bị cùng huỷ một đơn đều được `try/catch` bỏ qua an toàn).

---

### 7.3. Dịch vụ Đối soát SePay & 4 Kịch bản Thanh toán Chi tiết

#### 7.3.1. Kiến trúc gọi API & Thuật toán đối soát thuần (`SepayService`)
- **Phân giải API Token (`SepayService.resolveApiKey`)**: Ưu tiên đọc từ Firestore `settings/store.sepay_api_key`; nếu rỗng sẽ lấy từ biến biên dịch `--dart-define=SEPAY_API_KEY`.
- **Cơ chế Fallback Endpoint đa tầng** (timeout `10 giây` mỗi endpoint, `Authorization: Bearer <token>`):
  1. Biến môi trường `SEPAY_PROXY_URL` (nếu có).
  2. `http://localhost:8787/transactions?limit=50` và `http://127.0.0.1:8787/transactions?limit=50` (chỉ kích hoạt khi chạy Flutter Web trên `localhost`/`127.0.0.1` để vượt chính sách CORS trình duyệt qua local proxy).
  3. `https://userapi.sepay.vn/v2/transactions?limit=50`
  4. `https://my.sepay.vn/userapi/transactions/list?limit=50`
  - Nếu toàn bộ endpoint đều không truy cập được, trả về `SepayPaymentCheckResult(status: SepayMatchStatus.none, apiReachable: false)`.
- **Thuật toán đối soát cộng dồn (`SepayService.evaluateTransactions`)**:
  1. Chuẩn hoá mã tra cứu: `searchCode = order.shortCode.toUpperCase()` (`DHHxxxxxxxx`) và `orderIdPrefix = order.id.substring(0, 8).toUpperCase()`.
  2. Duyệt từng giao dịch `SepayTransaction` trong danh sách trả về:
     - Bỏ qua giao dịch tiền ra (`amountIn <= 0`).
     - Chống đếm trùng bằng tập `seenIds` (dựa trên `t.id`).
     - Nếu có cấu hình `targetAccountNumber`, bỏ qua giao dịch không khớp số tài khoản nhận.
     - Nếu `transactionContent.toUpperCase()` chứa `searchCode` hoặc `orderIdPrefix` $\rightarrow$ thêm vào `matched` và **cộng dồn `totalReceived += t.amountIn`**.
  3. Phân loại trạng thái (`SepayMatchStatus`):
     - `totalReceived <= 0` $\rightarrow$ `SepayMatchStatus.none`
     - `0 < totalReceived < expectedTotal` $\rightarrow$ `SepayMatchStatus.underpaid` (`remainingAmount = expectedTotal - totalReceived`)
     - `totalReceived >= expectedTotal` $\rightarrow$ `SepayMatchStatus.paid` (`overpaidAmount = max(0, totalReceived - expectedTotal)`)
- **Polling Realtime**: Trên `/qr`, `_setupSepayPolling` chạy `Timer.periodic(Duration(seconds: 4))` liên tục đối soát ngầm; tự động huỷ timer khi đơn đã `paid`, `canceled` hoặc hết giờ. Ngoài ra, trên `/order/:id`, nút `_CheckSepayOrderButton` (*"Tôi đã CK — Kiểm tra SePAY ngay"*) cũng tự động đối soát ngầm 1 lần ngay khi khách mở chi tiết đơn.

#### 7.3.2. Đặc tả chi tiết 4 Kịch bản Đối soát

| Kịch bản | Điều kiện (`SepayPaymentCheckResult`) | Hành vi hệ thống, Giao diện & Hộp thoại xử lý |
| :--- | :--- | :--- |
| **Kịch bản 1: Chưa thanh toán (Unpaid + Chống bấm giả)** | `status == none`<br>(`totalReceived == 0`) | - Khi khách bấm **`Tôi đã chuyển khoản thành công`**, hệ thống **không** tin tưởng client mà gọi ngay `SepayService.verifyOrderPayment`.<br>- Nếu chưa có tiền: mở hộp thoại **`Chưa tìm thấy giao dịch`**:<br>&nbsp;&nbsp;• `apiReachable == true`: thông báo chưa ghi nhận giao dịch mang nội dung `<shortCode>`, nhắc chờ 10–30 giây xử lý liên ngân hàng và hiển thị thời gian còn lại trước khi tự huỷ.<br>&nbsp;&nbsp;• `apiReachable == false`: thông báo mất kết nối cổng SePay, gợi ý gửi yêu cầu đối soát thủ công.<br>- Hai lựa chọn: **`Kiểm tra lại ngay`** (gọi lại `_verifyPaymentNow`) hoặc **`Chờ Shop đối soát thủ công`** (chuyển sang `/order-success?orderId=...&method=vietqr&verify=pending`, giữ nguyên `payment_status: unpaid`, hiện biểu tượng đồng hồ cát vàng *"Đang chờ đối soát thanh toán VietQR"* và nút cam **`Quay lại mã QR để thanh toán / kiểm tra lại`**). |
| **Kịch bản 2: Thanh toán thiếu (Underpaid — Cộng dồn nhiều lần chuyển)** | `status == underpaid`<br>(`0 < totalReceived < expectedTotal`) | - **Cộng dồn tự động**: Hỗ trợ khách chuyển nhiều đợt miễn giữ nguyên nội dung `<shortCode>`.<br>- **Cảnh báo tức thì**: Khi polling phát hiện số tiền nhận mới nhưng chưa đủ, hiện SnackBar vàng: *"⚠️ Đã nhận `<totalReceived>`, còn thiếu `<remainingAmount>`. Mã QR đã đổi sang số tiền còn thiếu!"*<br>- **Underpaid Alert Banner (`_buildUnderpaidBanner`)**: Hiện biểu ngữ màu hổ phách **`PHÁT HIỆN THANH TOÁN THIẾU — CẦN CHUYỂN BÙ <remainingAmount>`**, tách bạch 3 số liệu: `Tổng đơn`, `Đã nhận qua SePay` (xanh lá), `Còn thiếu` (đỏ).<br>- **Tự động đổi Mã QR động**: `amountToTransfer` tự động cập nhật sang `result.remainingAmount`; nhãn đổi thành `Số tiền cần chuyển bù`, nút xác nhận đổi thành **`Tôi đã chuyển bù phần còn thiếu`**.<br>- Nếu khách bấm xác nhận khi vẫn thiếu: hiện hộp thoại **`Thanh toán chưa đủ số tiền`** kèm bảng 3 dòng và nút **`Quét mã QR chuyển bù`**. |
| **Kịch bản 3: Thanh toán đủ (Exact Paid)** | `status == paid`<br>(`totalReceived == expectedTotal`) | - Hủy toàn bộ timer (`_sepayTimer`, `_countdownTimer`).<br>- Gọi `OrderRepository.markVietQrOrderPaid(order.id)` ghi `payment_status: 'paid'`, `paid_at: serverTimestamp()`, `updated_at: serverTimestamp()` lên Firestore.<br>- Hiện SnackBar xanh lá: *"🎉 SePAY đã xác nhận nhận tiền `<paidInt>`! Đang hoàn tất đơn hàng..."*<br>- Sau `1.4 giây`, tự động điều hướng sang `/order-success?orderId=<id>&method=vietqr&paidAmount=<paidInt>`. |
| **Kịch bản 4: Thanh toán thừa (Overpaid)** | `status == paid` &<br>`overpaidAmount > 0`<br>(`totalReceived > expectedTotal`) | - Vẫn xác nhận **`paid` ngay lập tức** để đơn hàng được đóng gói không chậm trễ.<br>- Hiện SnackBar xanh lá: *"🎉 SePAY đã nhận `<paidInt>` (Chuyển dư +`<overpaidInt>`). Shop sẽ liên hệ hoàn lại phần tiền thừa!"*<br>- Điều hướng sang `/order-success?orderId=<id>&method=vietqr&paidAmount=<paidInt>&overpaid=<overpaidInt>`.<br>- Trên `/order-success`, hiển thị **Banner Hoàn tiền thừa** màu vàng: **`Ghi nhận chuyển khoản dư +<overpaidParam>`** — *"Hệ thống SePay đã nhận `<paidAmountParam>` (dư `<overpaidParam>` so với tổng đơn). Bộ phận Kế toán DHHShop sẽ liên hệ qua SĐT nhận hàng để hoàn trả khoản tiền thừa này về tài khoản ngân hàng của bạn."* |

#### 7.3.3. Sơ đồ Luồng Đối soát VietQR 4 Kịch bản & Tự động Huỷ 15 Phút

```mermaid
flowchart TD
    A["Khách đặt đơn VietQR<br/>status: pending, payment: unpaid<br/>deadline = created_at + 15 phút"] --> B["Mở màn hình /qr?orderId=...<br/>Khởi chạy Countdown 15m & Polling SePay 4s"]

    B --> C{"Đếm ngược về 00:00<br/>(isVietQrExpired)?"}
    C -- "Có & totalReceived == 0" --> D["Auto-Cancel đơn hàng<br/>status: canceled<br/>(Quá hạn VietQR 15 phút)"]
    C -- "Có & isUnderpaid" --> E["Giữ đơn, hiện lớp phủ hết hạn<br/>Cho phép bấm Gia hạn thêm 15 phút"]
    E --> B

    C -- "Chưa hết hạn" --> F["Gọi SepayService.verifyOrderPayment<br/>(Polling 4s hoặc bấm Tôi đã chuyển khoản)"]
    F --> G["evaluateTransactions:<br/>Lọc STK, khớp shortCode, chống trùng ID,<br/>cộng dồn totalReceived"]

    G --> H{"So sánh totalReceived<br/>với expectedTotal"}

    H -- "Kịch bản 1:<br/>totalReceived == 0" --> K1{"Khách bấm xác nhận<br/>thủ công?"}
    K1 -- "Không (Polling)" --> B
    K1 -- "Có" --> K1D["Dialog: Chưa tìm thấy giao dịch<br/>(Chống xác nhận giả)"]
    K1D -- "Kiểm tra lại ngay" --> F
    K1D -- "Chờ Shop đối soát thủ công" --> K1M["/order-success?verify=pending<br/>Giữ unpaid, hiện nút Quay lại mã QR"]

    H -- "Kịch bản 2:<br/>0 < totalReceived < expectedTotal" --> K2["Hiện Underpaid Alert Banner<br/>Tự động đổi QR động sang remainingAmount<br/>(Chuyển bù giữ nguyên shortCode)"]
    K2 --> B

    H -- "Kịch bản 3:<br/>totalReceived == expectedTotal" --> K3["markVietQrOrderPaid()<br/>payment_status = paid"]
    K3 --> S3["Điều hướng /order-success<br/>Đã thanh toán VietQR thành công!"]

    H -- "Kịch bản 4:<br/>totalReceived > expectedTotal" --> K4["markVietQrOrderPaid()<br/>payment_status = paid<br/>overpaid = totalReceived - expectedTotal"]
    K4 --> S4["Điều hướng /order-success?overpaid=...<br/>Hiện Banner Kế toán liên hệ hoàn tiền thừa"]
```

---

### 7.4. Màn hình Hoàn tất (`/order-success`) & Vòng đời Theo dõi Đơn hàng (`/orders`, `/order/:id`)

#### 7.4.1. Màn hình Hoàn tất Đơn hàng (`/order-success` — `OrderSuccessScreen`)
- Hiển thị `CheckoutFlowStepper(activeStep: 3)` và thẻ `StitchAccentCard` trung tâm (`maxWidth: 680`), tự thích ứng theo 3 ngữ cảnh:
  1. **COD thành công**: Icon tích xanh lá, tiêu đề *"Đặt hàng thành công!"*, thông báo nhân viên sẽ gọi xác nhận.
  2. **VietQR đã xác nhận thanh toán**: Icon tích xanh lá, tiêu đề *"Đã thanh toán VietQR thành công!"*, kèm Banner hoàn tiền thừa nếu `overpaid > 0`.
  3. **VietQR chờ đối soát thủ công (`verify=pending` và `paymentStatus != paid`)**: Icon đồng hồ cát vàng (`amberWarn`), tiêu đề *"Đang chờ đối soát thanh toán VietQR"*, cảnh báo đơn vẫn tự động huỷ sau 15 phút nếu chưa nhận đủ tiền, kèm nút cam **`Quay lại mã QR để thanh toán / kiểm tra lại`**.
- **Hộp tóm tắt (`_SummaryBox`)**: Mã đơn hàng dạng `SelectableText` kèm nút sao chép nhanh, Tổng giá trị đơn hàng, Hình thức thanh toán và Trạng thái đơn hàng realtime.
- **Ba nút điều hướng**: **`Xem chi tiết đơn hàng này`** (`/order/:id`), **`Quản lý danh sách đơn hàng của tôi`** (`/orders`), và **`Tiếp tục xem các sản phẩm khác`** (`/`).

#### 7.4.2. Danh sách Đơn hàng của tôi (`/orders` — `OrdersScreen`)
- **Banner đầu trang**: Hiển thị tiêu đề *"Theo Dõi & Quản Lý Đơn Hàng"* kèm thẻ Hạng thành viên (`CustomerTier`) và tóm tắt đặc quyền hiện tại.
- **Tìm kiếm & 6 Tab Trạng thái dạng Pill**:
  - Ô tìm kiếm không dấu (`normalizeSearch`) khớp đồng thời theo **mã đơn (`shortCode`)**, **ID gốc**, **tên sản phẩm đầu tiên (`firstItemName`)** và **tên người nhận (`receiverName`)**.
  - **6 Tab trạng thái** kèm bộ đếm số lượng realtime trên từng tab:
    1. `Tất cả` (`null`)
    2. `Chờ xác nhận` (`{pending}`) — nhấn mạnh màu cam `flameBright` khi chọn.
    3. `Đang chuẩn bị` (`{confirmed, packing}`) — nhấn mạnh màu cam `flameBright` khi chọn.
    4. `Đang giao` (`{shipped}`)
    5. `Đã giao` (`{delivered, completed}`)
    6. `Đã huỷ` (`{canceled}`)
- **Thẻ Đơn hàng (`_OrderCard`)**:
  - Dải tiêu đề: `Đơn Hàng #<shortCode>`, `StitchOrderStatusBadge`, thời điểm đặt (`Đặt lúc: ...`), badge phương thức thanh toán (`VietQR (Napas 24/7)` / `Thanh toán COD`).
  - Thân thẻ: Nếu đơn chưa huỷ, nhúng `OrderFulfillmentStepper(compact: true)`; nếu đã huỷ, hiển thị banner đỏ `Lý do huỷ: ...`. Bên dưới là thông tin sản phẩm đại diện, tổng số lượng sản phẩm và nhãn trạng thái thanh toán thông minh `Order.displayPaymentStatusLabel` gồm 7 trạng thái phân biệt rõ ràng:
    - `Đã hoàn tiền` (`refunded`)
    - `Trả hàng • Chờ hoàn tiền` (`returnRequested && paid`)
    - `Chờ hoàn tiền` (`canceled && paid`)
    - `Huỷ khi chưa TT` (`canceled && unpaid`)
    - `Chưa thanh toán (Chờ CK)` (`awaitingTransfer`)
    - `Chưa thanh toán (Thu hộ COD)` (`cod && unpaid`)
    - `Đã thanh toán` (`paid`)
  - Chân thẻ: Tổng thanh toán màu cam, nút **`Mã QR`** (chỉ hiện khi `awaitingTransfer`, mở `/qr?orderId=...`) và nút **`Xem chi tiết`**.

#### 7.4.3. Chi tiết Đơn hàng (`/order/:id` — `OrderDetailScreen`)
- **Thanh tiến trình xử lý 5 bước (`OrderFulfillmentStepper`)**: Hiển thị trực quan 5 mốc nối tiếp nhau (`1. Đặt hàng` $\rightarrow$ `2. Xác nhận` $\rightarrow$ `3. Đóng gói` $\rightarrow$ `4. Đang giao` $\rightarrow$ `5. Giao thành công`) với phụ đề động theo trạng thái hiện tại, gắn nhãn `Đồng bộ realtime` (hoặc `Hoàn tất 100%` khi đã giao/hoàn tất), tự động cuộn ngang trên màn hình hẹp. Khi đơn bị huỷ, thay thế bằng banner đỏ hiển thị lý do huỷ.
- **Bố cục Split 7:5**:
  - **Cột trái (`flex: 7`)**:
    - `Kiện Hàng Đóng Gói`: Danh sách sản phẩm snapshot (`orderItemsProvider`) gồm tên sản phẩm (kèm biến thể), `Đơn giá × Số lượng`, thành tiền.
    - `Địa chỉ nhận hàng`: Tên người nhận, SĐT, địa chỉ đầy đủ và khung ghi chú (bao gồm thông tin Phiếu Thu Cũ Đổi Mới nếu có).
    - `Hoá đơn GTGT (VAT)` *(hiển thị song song 2 cột khi có yêu cầu VAT và `maxWidth >= 620`)*: Công ty, MST, Địa chỉ, Email kèm badge trạng thái **`Chờ xuất HĐ`** (vàng) hoặc **`Đã xuất • Số <invoiceNumber>`** (xanh lá).
  - **Cột phải (`flex: 5` — `StitchAccentCard`)**: `TÓM TẮT THANH TOÁN` kèm badge `displayPaymentStatusLabel`, thông tin phương thức thanh toán, tiền hàng, phí giao hàng, tổng thanh toán, các banner ngữ cảnh (chờ chuyển khoản, chờ hoàn tiền 1–3 ngày làm việc, đã hoàn tiền, khung đổi trả 7 ngày, hoặc thông báo hết hạn đổi trả 7 ngày) và cụm nút hành động:
    - Khi `awaitingTransfer`: nút **`Xem mã QR thanh toán`** và nút **`Tôi đã CK — Kiểm tra SePAY ngay`** (`_CheckSepayOrderButton`).
    - Khi `canCustomerCancel`: nút **`Huỷ đơn hàng này`**.
    - Nút **`Danh sách đơn hàng`** quay về `/orders`.

#### 7.4.4. Luồng Khách hàng Huỷ Đơn `pending` (Kèm Thông tin Hoàn tiền nếu Đã Thanh toán)
Khách hàng chỉ được phép huỷ đơn khi `order.canCustomerCancel == true` (`status == OrderStatus.pending`). Khi bấm **`Huỷ đơn hàng này`** (tại `/order/:id`) hoặc **`Huỷ đơn hàng`** (tại `/qr`):
1. Mở hộp thoại **`Huỷ đơn hàng`** với 3 chip chọn nhanh lý do (`Đổi ý không mua nữa`, `Muốn đổi phương thức thanh toán`, `Đặt nhầm sản phẩm`) và ô nhập **`Lý do huỷ đơn *`** bắt buộc.
2. **Trường hợp đơn đã thanh toán (`order.paymentStatus == PaymentStatus.paid`)**:
   - Hiển thị banner cảnh báo vàng: *"Bạn đã thanh toán đơn hàng này. Vui lòng cung cấp tài khoản ngân hàng để cửa hàng hoàn lại 100% số tiền."*
   - Bắt buộc người dùng điền thêm 3 trường trong mục `Thông tin tài khoản nhận hoàn tiền`: **`Tên ngân hàng *`**, **`Số tài khoản *`** và **`Tên chủ tài khoản *`** (viết hoa).
   - Hệ thống ghép thành chuỗi chuẩn lưu trong `cancel_reason`:
     ```text
     <Lý do> | TK nhận hoàn tiền: <Tên ngân hàng> - <Số tài khoản> - <Tên chủ TK>
     ```
3. Thực thi `OrderRepository.cancelOrder` bằng một `WriteBatch` nguyên tử: cập nhật `status: 'canceled'`, `cancel_reason`, `canceled_by: uid` và ghi dòng nhật ký `from_status: 'pending' -> to_status: 'canceled'` vào subcollection `history`. Đơn hàng tự động chuyển sang trạng thái chờ hoàn tiền (`needsRefund == true`) để Seller/Kế toán xử lý.

#### 7.4.5. Luồng Yêu cầu Trả hàng / Hoàn tiền trong 7 Ngày
- **Điều kiện kích hoạt (`Order.canCustomerRequestReturn`)**:
  1. `status == OrderStatus.delivered || status == OrderStatus.completed`
  2. `paymentStatus == PaymentStatus.paid`
  3. `!returnRequested` (chưa gửi yêu cầu trước đó)
  4. `!isReturnWindowExpired`: `DateTime.now().difference(effectiveDeliveredAt) <= Duration(days: 7)` (với `effectiveDeliveredAt = deliveredAt ?? createdAt`).
- **Giao diện trên `/order/:id`**:
  - Trong hạn 7 ngày: Hiển thị khung màu xanh dương thông báo **`Còn <remainingReturnDays> ngày trong hạn đổi trả / hoàn tiền 7 ngày`** kèm nút **`Yêu cầu trả hàng / Hoàn tiền`**.
  - Khi bấm mở hộp thoại **`Yêu cầu trả hàng / Hoàn tiền`**: hiển thị số tiền dự kiến hoàn trả (`order.total`) và bắt buộc nhập 4 trường: **`Lý do trả hàng / tình trạng sản phẩm *`**, **`Tên ngân hàng *`**, **`Số tài khoản *`**, **`Tên chủ tài khoản *`**.
  - Khi xác nhận, gọi `OrderRepository.requestOrderReturn`: kiểm tra lại điều kiện 7 ngày ở tầng repository (ném `StateError` nếu đã quá hạn), sau đó thực thi `WriteBatch` cập nhật `return_requested: true`, `return_reason` (kèm thông tin TK hoàn tiền), `return_requested_at: serverTimestamp()`, `updated_at: serverTimestamp()` và ghi nhật ký `Yêu cầu trả hàng / hoàn tiền (7 ngày): ...` vào `history`.
  - Sau khi gửi thành công: trạng thái thanh toán hiển thị **`Trả hàng • Chờ hoàn tiền`** kèm banner vàng hiển thị lại thông tin tài khoản hoàn tiền đã gửi.
  - Khi đã quá 7 ngày (`isReturnWindowExpired && !returnRequested && paid`): ẩn nút yêu cầu và hiển thị banner khoá: *"Đã quá thời hạn 7 ngày đổi trả / hoàn tiền kể từ ngày nhận hàng. Đơn hàng chỉ áp dụng chính sách bảo hành chính hãng."*

---

## CHƯƠNG 8: PHÂN HỆ NGƯỜI BÁN (SELLER MODULE)

Phân hệ Người bán (**Seller Hub**) là trung tâm vận hành nghiệp vụ thương mại điện tử của hệ thống DHHShop, phục vụ cho hai nhóm vai trò là **Người bán (`seller`)** và **Quản trị viên (`admin`)**. Phân hệ được tổ chức theo kiến trúc phản ứng thời gian thực (Realtime Reactive) sử dụng **Flutter**, **Riverpod** (`lib/features/seller/seller_providers.dart`), **GoRouter ShellRoute** (`lib/core/router.dart`) và **Cloud Firestore** thông qua lớp truy cập dữ liệu tập trung `SellerRepository` (`lib/repositories/seller_repository.dart`).

Toàn bộ phân hệ bao gồm 5 nhóm chức năng cốt lõi:
1. **Khung điều hướng & Bảo vệ phân quyền** (`SellerShell`).
2. **Quản lý Sản phẩm, Danh mục, Biến thể & Nhập/Xuất hàng loạt** (`/seller/products`).
3. **Quản lý Tồn kho & Nhật ký phiếu nhập/xuất kho** (`/seller/inventory`).
4. **Xử lý Đơn hàng, Đối soát VietQR/SePAY & Hoàn tiền** (`/seller/orders`).
5. **Thống kê Doanh thu, Đối soát Kế toán & Xuất báo cáo CSV** (`/seller/revenue`).

---

### 8.1. Kiến trúc Khung điều hướng (Seller Shell) & Quản lý Trạng thái

#### 8.1.1. Định tuyến & Bảo vệ phân quyền (Role Guard)

Trong `lib/core/router.dart`, toàn bộ các tuyến đường nghiệp vụ của Người bán (và Quản trị viên) được bọc bên trong một `ShellRoute` sử dụng widget `SellerShell` (`lib/features/seller/seller_shell.dart`):

| Đường dẫn (Route) | Màn hình đích | Chức năng |
| :--- | :--- | :--- |
| `/seller` | Chuyển hướng (Redirect) → `/seller/dashboard` | Điểm vào mặc định của Kênh Người bán |
| `/seller/dashboard` | `AdminDashboardScreen` | Tổng quan bán hàng & KPI vận hành |
| `/seller/orders` | `SellerOrdersScreen` | Quản lý đơn hàng, duyệt đơn, đối soát & hoàn tiền |
| `/seller/products` | `SellerProductsScreen` | Quản lý sản phẩm, SKU, biến thể & danh mục |
| `/seller/inventory` | `SellerInventoryScreen` | Quản lý tồn kho 3 thành phần & lịch sử phiếu kho |
| `/seller/revenue` | `SellerRevenueScreen` | Thống kê doanh thu ròng, biểu đồ kênh & xuất CSV |

Bên cạnh bộ lọc tuyến đường ở mức Router (`RouteGuardPolicy`), `SellerShell` thực thi lớp bảo vệ **Role Guard trực tiếp trên UI** bằng cách lắng nghe `userProfileProvider(currentUid)`:
- **Trạng thái đang tải (`profileAsync.isLoading`)**: Hiển thị màn hình chờ `CircularProgressIndicator` trên nền `AppColors.canvas` để tránh lộ giao diện trước khi xác thực vai trò.
- **Chặn Khách hàng (`profile == null || profile.role == UserRole.customer`)**: Trả về màn hình từ chối truy cập `_AccessDeniedView` (tương đương phản hồi **403 Forbidden**) với biểu tượng `Icons.block_rounded` màu đỏ (`AppColors.crimson`), thông báo *"Tài khoản của bạn là Khách hàng (Customer). Phân hệ này chỉ dành cho Người bán (Seller) hoặc Quản trị viên (Admin)"* và nút điều hướng *"Về trang chủ Cửa hàng"* (`/`).
- **Chặn Người bán truy cập khu vực Admin (`currentPath.startsWith('/admin') && !isAdmin`)**: Trả về `_AccessDeniedView` với biểu tượng `Icons.admin_panel_settings_rounded` màu hổ phách (`AppColors.amberWarn`) và nút *"Về Kênh Người bán"* (`/seller/dashboard`).

#### 8.1.2. Giao diện đáp ứng (Desktop Sidebar vs Mobile Drawer & Bottom Nav)

`SellerShell` sử dụng ngưỡng bề rộng màn hình **`900px`** (`isNarrow = MediaQuery.of(context).size.width < 900`) để chuyển đổi linh hoạt giữa hai bố cục:

- **Chế độ Desktop (`>= 900px`)**:
  - **Sidebar cố định bên trái (rộng `280px`)**:
    - *Header thương hiệu*: Logo DHHShop, nhãn ngữ cảnh `KÊNH NGƯỜI BÁN (SELLER)` (hoặc `QUẢN TRỊ HỆ THỐNG` kèm huy hiệu `Root` nếu là Admin).
    - *Thẻ ngữ cảnh chi nhánh (Workspace Context Card)*: Hiển thị tên chi nhánh kho đọc từ `storeSettingsProvider` (mặc định `'Hub DHHShop Trung Tâm'`).
    - *Danh sách điều hướng (`sellerNavItems`)*: Gồm 5 mục chính với huy hiệu (badge) cập nhật thời gian thực từ Firestore:
      - `Tổng Quan Bán Hàng` (`/seller/dashboard`)
      - `Đơn Hàng & Xử Lý` (`/seller/orders`) — gắn badge màu cam `AppColors.flameBright` hiển thị số đơn chờ duyệt (`pendingOrdersCount`).
      - `Sản Phẩm & SKU` (`/seller/products`)
      - `Tồn Kho & Nhập Xuất` (`/seller/inventory`) — gắn badge màu đỏ `AppColors.crimson` hiển thị số mã sắp hết/hết hàng (`lowStockCount`).
      - `Doanh Thu & Báo Cáo` (`/seller/revenue`)
    - *Lối tắt Cửa hàng*: Nút *"Xem trang Khách hàng"* chuyển về Storefront (`/`).
    - *Thẻ người dùng cuối Sidebar*: Avatar chữ cái đầu, tên hiển thị, vai trò (`Seller Manager` / `Super Admin`) và nút Đăng xuất (`firebaseAuthProvider.signOut()` → `/login`).
  - **Thanh công cụ trên cùng (`_buildDesktopTopBar`, cao `64px`)**:
    - *Thanh tìm kiếm toàn cục thông minh (`_submitGlobalSearch`)*: Tự động phân loại truy vấn người dùng nhập:
      - Nếu bắt đầu bằng `DHH`, khớp số điện thoại (`^0\d{7,}$`), hoặc đang ở màn hình `/seller/orders`, `/seller/revenue` → cập nhật `sellerOrderSearchQueryProvider` và chuyển tới `/seller/orders`.
      - Nếu bắt đầu bằng `SKU` hoặc đang ở `/seller/products`, `/seller/inventory` → cập nhật `sellerProductSearchQueryProvider` và điều hướng tới `/seller/products`.
    - *Chỉ báo kết nối Realtime*: Nhãn `Firestore Realtime` (hoặc `Firestore Rules v2.4 • Trực tuyến` cho Admin).
    - *Nút điều hướng nhanh*: *"Về Storefront"* (`/`), nút chuyển đổi nhanh *"Kênh Admin / Kênh Seller"* (chỉ hiện với Admin khi không ở chế độ hẹp `< 920px`).
    - *Chuông cảnh báo nghiệp vụ (`PopupMenuButton`)*: Hiển thị tổng số cảnh báo `alertCount = pendingOrdersCount + lowStockCount` (giới hạn hiển thị `99+`), cho phép bấm trực tiếp vào số đơn chờ duyệt (`/seller/orders`) hoặc số sản phẩm sắp hết/hết kho (`/seller/inventory`).
    - *Thẻ thông tin tài khoản (User Pill)*.

- **Chế độ Mobile / Tablet (`< 900px`)**:
  - **AppBar phía trên**: Nút mở ngăn kéo (Drawer), tiêu đề ngữ cảnh (`Kênh Người Bán / SELLER HUB`) và nút biểu tượng `Icons.storefront_rounded` về trang Cửa hàng.
  - **Ngăn kéo trượt (`Drawer`)**: Tái sử dụng toàn bộ nội dung `sidebar` của Desktop (tự động đóng Drawer sau khi chọn mục điều hướng trong `_SidebarNavItem`).
  - **Thanh điều hướng dưới đáy (`_buildBottomNav`, `NavigationBar` cao `64px`)**: Hiển thị 5 điểm đến cố định (`Tổng quan`, `Đơn hàng` có badge `pendingOrdersCount`, `Sản phẩm`, `Tồn kho` có badge `lowStockCount`, `Doanh thu`).

#### 8.1.3. Quản lý Trạng thái với Riverpod (`seller_providers.dart`)

Tầng trạng thái của phân hệ Người bán được định nghĩa tập trung trong `lib/features/seller/seller_providers.dart`:

- **Các luồng dữ liệu thời gian thực (Realtime Streams)**:
  - `sellerOrdersStreamProvider`: Lắng nghe `orders` sắp xếp theo `created_at` giảm dần (`limit = 200`).
  - `sellerProductsStreamProvider`: Kết hợp **2 luồng Firestore độc lập** (`products` và `inventory`) bằng `Stream.multi` trong `SellerRepository.sellerProductsStream()`. Chỉ khi cả hai snapshot sẵn sàng, hệ thống mới hợp nhất thành danh sách `SellerStockItem` và sắp xếp theo `productName` tăng dần.
  - `stockMovementsStreamProvider`: Lắng nghe `stock_movements` sắp xếp theo `created_at` giảm dần (`limit = 200`).
- **Bộ lọc & Tìm kiếm không dấu tiếng Việt**:
  - Sử dụng lớp cơ sở `_SellerStateNotifier<T>` cho các bộ lọc: `sellerOrderFilterStatusProvider`, `sellerOrderSearchQueryProvider`, `sellerProductSearchQueryProvider`, `sellerProductCategoryFilterProvider`, `sellerProductStatusFilterProvider` (`SellerProductStatusFilter`: `all`, `available`, `hidden`, `outOfStock`, `lowStock`).
  - Hàm `matchesSellerQuery()` kết hợp so khớp chữ thường và `normalizeSearch()` để hỗ trợ tìm kiếm tiếng Việt không dấu mượt mà trên cả tên sản phẩm, mã SKU, mã đơn và tên khách hàng.
- **Thống kê tổng số lượng đã bán (`productSalesCountMapProvider`)**: Tự động tính tổng `m.quantity.abs()` theo từng `productId` từ các phiếu `stock_movements` có `type == 'sale_online'`.

---

### 8.2. Quản lý Sản phẩm & Danh mục (`/seller/products`)

Màn hình `SellerProductsScreen` (`lib/features/seller/seller_products_screen.dart`) đảm nhiệm toàn bộ vòng đời thông tin sản phẩm, biến thể, thông số kỹ thuật và danh mục.

#### 8.2.1. Danh sách sản phẩm, Bộ lọc & Thao tác hàng loạt (Bulk Actions)

- **Hiển thị đáp ứng (`isMobile = constraints.maxWidth < 760`)**:
  - *Desktop*: Bảng dữ liệu `SellerResponsiveTable` (`minWidth: 900px`, hỗ trợ cuộn ngang khi cửa sổ hẹp) gồm **9 cột**: Checkbox chọn, Sản phẩm (ảnh + tên), Mã SKU (bấm để sao chép vào Clipboard), Danh mục, Giá bán (hiển thị đơn giá hoặc khoảng giá `minPrice – maxPrice` nếu có biến thể chênh lệch giá), Tồn kho (`stockAvailable` tô màu theo trạng thái + dòng phụ `Giữ chỗ: N` nếu `stockReserved > 0`), Đã bán (từ `productSalesCountMapProvider`), Trạng thái (`Đang bán` / `Tạm ẩn`), và Thao tác.
  - *Mobile*: Thanh chọn nhanh *"Chọn tất cả trang này"* kèm danh sách thẻ `_buildMobileProductCard` hiển thị đầy đủ ảnh, danh mục, SKU có nút copy, giá, pill trạng thái, tồn khả dụng/giữ chỗ, số lượng đã bán và 4 nút thao tác.
  - *Phân trang*: Sử dụng `AppPaginationBar` với cố định **20 sản phẩm/trang** (`_pageSize = 20`).
- **Thanh lọc đa tiêu chí (`_buildFilterCard`)**:
  - 5 chip lọc trạng thái: `Tất cả`, `Đang mở bán`, `Đang tạm ẩn`, `Hết hàng`, `Sắp hết hàng`.
  - Dropdown chọn danh mục (`categoriesProvider`).
  - Ô tìm kiếm theo tên sản phẩm / SKU (`SellerSearchFilterRow`) với nút *"Áp dụng"* và *"Đặt lại"*.
- **Bật/tắt kinh doanh nhanh (Quick Availability Toggle)**:
  - Bấm trực tiếp vào pill trạng thái (`Đang bán` / `Tạm ẩn`) trên từng dòng sẽ gọi ngay `SellerRepository.toggleProductAvailability(productId, isAvailable)` và làm mới cache `catalogRepositoryProvider.invalidateProductCache()`.
- **Thanh thao tác hàng loạt (`_buildBulkActionBar`)**: Xuất hiện khi `_selectedIds.isNotEmpty`, hỗ trợ:
  - *Mở bán hàng loạt* / *Tạm ẩn hàng loạt*: Gọi `batchToggleAvailability()` (thực thi qua `runChunkedBatches` an toàn giới hạn 500 ops/batch của Firestore).
  - *Xoá hàng loạt*: Gọi `batchDeleteProducts()`, tự động bỏ qua và thông báo các sản phẩm đang có hàng giữ chỗ (`stockReserved > 0`) để bảo vệ tính toàn vẹn đơn hàng.
- **Thao tác từng sản phẩm**:
  1. **Xem chi tiết** (`SellerProductDetailDialog`).
  2. **Chỉnh sửa** (`SellerProductFormDialog`).
  3. **Nhập/Điều chỉnh kho nhanh** (`showSellerQuickStockDialog`).
  4. **Xoá vĩnh viễn** (`_deleteSingle` → `SellerRepository.deleteProduct`): Chặn xoá nếu `stockReserved > 0`; nếu hợp lệ sẽ thực thi `WriteBatch` xoá toàn bộ subcollection `products/{id}/specs`, tài liệu `inventory/{id}`, tài liệu `products/{id}`, đồng thời ghi bắt buộc bản ghi kiểm toán `action: 'product.delete'` vào `audit_logs`.
- **Xuất danh sách sản phẩm ra CSV**: Nút *"Xuất Excel"* xuất file `Danhsach_Sanpham_yyyyMMdd_HHmm.csv` gồm 10 cột (Mã SP, SKU, Tên SP, Danh mục, Giá niêm yết, Kho thực tế, Giữ chỗ, Tồn khả dụng, Đã bán, Trạng thái kinh doanh).

#### 8.2.2. Hộp thoại Thêm / Sửa Sản phẩm (`SellerProductFormDialog`)

File `lib/features/seller/dialogs/seller_product_form_dialog.dart` cung cấp hộp thoại lớn (`maxWidth: 820`, `maxHeight: 760`) chia thành **3 tab** dùng `IndexedStack` (giữ nguyên trạng thái nhập liệu khi chuyển tab) kèm cơ chế bảo vệ dữ liệu chưa lưu (`_isDirty` — hỏi xác nhận trước khi đóng nếu người dùng đã thay đổi trường bất kỳ):

1. **Tab 1 — Thông tin & Ảnh**:
   - *Tên sản phẩm* (bắt buộc).
   - *Mã SKU* (bắt buộc): Tích hợp nút sinh mã tự động (`_generateSkuAutomatically`) lấy tối đa 3 chữ cái đầu viết hoa từ tên sản phẩm ghép với số ngẫu nhiên 3 chữ số (`100–999`), ví dụ `MBP-482`.
   - *Danh mục* (Dropdown chọn từ `categoriesProvider`).
   - *Giá bán niêm yết (VNĐ)*: Định dạng phân tách hàng nghìn trực tiếp khi gõ (`ThousandsSeparatorInputFormatter`), bắt buộc `> 0`.
   - *Tồn kho ban đầu*: Cho phép nhập khi tạo mới (mặc định `20`, đồng thời tạo tài liệu `inventory/{id}` và phiếu `stock_movements` loại `purchase`); khi chỉnh sửa sẽ hiển thị chỉ đọc *"Tồn hiện tại: X (Khả dụng: Y)"* để tránh sửa sai lệch tồn kho ngoài quy trình phiếu kho.
   - *Công tắc mở bán (`SwitchListTile`)*: Bật/tắt `is_available`.
   - *Mô tả sản phẩm*: Ô văn bản nhiều dòng (hỗ trợ nội dung mô tả chi tiết/Markdown lưu vào trường `description`).
   - *Quản lý Album ảnh & Tải ảnh Base64*:
     - Hỗ trợ 2 cách thêm ảnh: dán URL/chuỗi Base64 (tự động chuẩn hoá qua `Base64ImageCache.normalizeImageInput` — trích xuất được cả từ thẻ HTML `<img src="...">`, cú pháp Markdown `![](...)` và link trung gian Google Images) hoặc bấm **"Tải ảnh từ máy"** (`pickImageFileAsDataUrl()` trong `lib/core/file_picker_web.dart` dùng `FileReader.readAsDataUrl` đọc ảnh PNG/JPEG/WebP/GIF).
     - Trước khi đưa vào album, ảnh Base64 được kiểm tra chẩn đoán qua `Base64ImageCache.diagnoseBase64Error`, giải mã qua `Base64ImageCache.decode` và xác thực thực sự bằng `ui.instantiateImageCodec(decoded)` để đảm bảo trình duyệt giải mã được 100% và không bị cắt cụt (phù hợp ngưỡng lưu trữ tài liệu Firestore ≤ 1MB, payload ảnh thực tế giữ ≤ 700KB).
     - Ảnh ở vị trí đầu tiên (`index 0`) là **Ảnh bìa** (lưu đồng thời vào `image_data` và `images[0]`, ảnh thứ hai đồng bộ thêm `image_data_2` để tương thích ngược). Người dùng chạm vào bất kỳ ảnh thu nhỏ nào trong `_AlbumThumbnailTile` để đưa lên làm ảnh bìa hoặc bấm nút `×` để gỡ bỏ.

2. **Tab 2 — Thông số kỹ thuật (Specs Key-Value Editor)**:
   - Tự động khởi tạo danh sách thông số chuẩn từ `specKeyLabels` và tải dữ liệu hiện có từ `productSpecsProvider(productId)` khi sửa.
   - Cho phép thêm cặp **Tên thông số – Giá trị** tuỳ chỉnh bất kỳ (`_customSpecKeyCtrl`, `_customSpecValCtrl`) và xoá từng thông số (lưu vết vào `_removedSpecKeys`).
   - Khi lưu (`SellerRepository.saveProduct`), toàn bộ thông số được ghi nguyên tử vào subcollection `products/{id}/specs/{key}` (ghi `{'value': val}` cho khoá có giá trị, gọi `batch.delete` cho các khoá bị xoá hoặc để trống).

3. **Tab 3 — Biến thể tuỳ chọn (`SellerOptionGroupsEditor`)**:
   - Triển khai tại `lib/features/seller/widgets/seller_option_groups_editor.dart`, cho phép cấu hình nhiều nhóm tuỳ chọn (`ProductOption`) và từng lựa chọn con (`ProductOptionChoice`) kèm mức **chênh lệch giá (`priceDiff`)**.
   - Cung cấp 2 mẫu cấu hình nhanh 1-click:
     - **Mẫu ĐT (Phiên bản + Màu)**: Nhóm *Phiên bản* (`128GB`: +0đ, `256GB`: +2.000.000đ, `512GB`: +5.000.000đ) và nhóm *Màu sắc* (`Trắng`, `Đen`, `Tím`).
     - **Mẫu Laptop (Cấu hình)**: Nhóm *RAM* (`16GB`: +0đ, `32GB`: +1.500.000đ) và nhóm *Ổ cứng SSD* (`512GB SSD`: +0đ, `1TB SSD`: +1.200.000đ).
   - Tự động tính và hiển thị trực tiếp **Thành tiền** (`basePrice + diff`) ngay bên dưới từng ô chênh lệch giá. Khoảng giá hiển thị trên gian hàng và bảng quản lý được tính tự động qua getter `SellerStockItem.priceRange`.

#### 8.2.3. Hộp thoại Xem chi tiết sản phẩm, Quản lý Danh mục & Nhập hàng loạt

- **Xem chi tiết sản phẩm (`SellerProductDetailDialog` — `seller_product_detail_dialog.dart`)**:
  - Trình chiếu album ảnh tương tác (chọn thumbnail đổi ảnh lớn), huy hiệu trạng thái mở bán, danh mục, SKU bấm để copy, khoảng giá bán, 4 thẻ chỉ số (`Tồn thực tế`, `Đang giữ chỗ`, `Khả dụng`, `Đã bán`), mô tả sản phẩm, bảng thông số kỹ thuật đọc từ `productSpecsProvider`, danh sách chip biến thể kèm chênh lệch giá và nút chuyển nhanh sang *"Chỉnh sửa sản phẩm này"*.
- **Quản lý Danh mục (`CategoryManagerDialog` — `seller_category_manager_dialog.dart`)**:
  - Cho phép Thêm mới, Chỉnh sửa và Xoá danh mục trực tiếp ngay trên màn hình Sản phẩm.
  - Form nhập gồm: biểu tượng Emoji (`icon`, mặc định `📦`), tên danh mục (`name`, giới hạn an toàn tối đa 60 ký tự trong `SellerRepository.saveCategory`) và thứ tự hiển thị (`sort_order >= 0`).
  - Danh sách bên dưới thống kê số lượng sản phẩm hiện thuộc từng danh mục (`productCounts[c.id]`) theo thời gian thực.
- **Nhập sản phẩm hàng loạt từ Excel / CSV (`ImportProductsDialog` — `seller_import_products_dialog.dart`)**:
  - Hỗ trợ tải file mẫu `Mau_Nhap_San_Pham.csv` gồm **7 cột**: `Tên sản phẩm, Mã SKU, Mã danh mục, Giá bán, Tồn kho, Mô tả, Ảnh URL hoặc Base64`.
  - Hỗ trợ chọn file `.csv`/`.txt` từ máy tính (`pickCsvOrTextFile`, tự động loại bỏ UTF-8 BOM `\uFEFF`) hoặc dán trực tiếp nội dung từ Excel/Notepad vào ô nhập liệu.
  - Bộ phân tích `_splitCsvLine` tuân thủ chuẩn RFC 4180 (xử lý đúng dấu phẩy nằm trong ngoặc kép `""`). Kiểm tra hợp lệ từng dòng (tối thiểu 5 cột bắt buộc, `price > 0`, `stock >= 0`) và hiển thị chip đếm số dòng **Hợp lệ** / **Lỗi** kèm chi tiết tối đa 6 dòng lỗi đầu tiên.
  - Khi xác nhận, gọi `SellerRepository.batchImportProducts()` chạy theo từng lô `runChunkedBatches(maxOpsPerBatch: 300)` (mỗi sản phẩm tạo 3 thao tác ghi: `products/{id}`, `inventory/{id}` và `stock_movements` loại `purchase` nếu `stock > 0`).

---

### 8.3. Quản lý Tồn kho & Phiếu Nhập/Xuất kho (`/seller/inventory`)

Màn hình `SellerInventoryScreen` (`lib/features/seller/seller_inventory_screen.dart`) quản lý chặt chẽ số lượng hàng hoá trong kho theo mô hình **3 thành phần bất biến** và lưu vết mọi biến động vào sổ cái `stock_movements`.

#### 8.3.1. Mô hình dữ liệu tồn kho & Bất biến (Inventory Invariant)

Mỗi sản phẩm có một tài liệu đối ứng `inventory/{productId}` lưu 3 đại lượng số nguyên không âm:
- **`stock_on_hand`** (*Tồn thực tế*): Tổng số sản phẩm vật lý đang nằm trong kho.
- **`stock_reserved`** (*Đang giữ chỗ*): Số sản phẩm đã được giữ chỗ cho các đơn hàng đã duyệt (`confirmed`, `packing`, `shipped`) nhưng chưa giao xong.
- **`stock_available`** (*Khả dụng bán*): Số sản phẩm khách hàng có thể đặt mua mới trên Storefront.

Hệ thống luôn duy trì **bất biến tồn kho (Inventory Invariant)** qua mọi giao dịch (duyệt đơn, giao đơn, huỷ đơn, hoàn trả, nhập/xuất kho):
$$\text{stock\_available} = \text{stock\_on\_hand} - \text{stock\_reserved}$$
$$\text{với điều kiện: } \text{stock\_on\_hand} \ge 0,\quad \text{stock\_reserved} \ge 0,\quad \text{stock\_available} \ge 0$$

Các ngưỡng cảnh báo tồn kho được định nghĩa trong `SellerStockItem`:
- **Hết hàng (`isOutOfStock`)**: `stockAvailable <= 0` (nhãn đỏ `AppColors.crimson`).
- **Sắp hết hàng (`isLowStock`)**: `0 < stockAvailable <= 5` (ngưỡng mặc định `5`, nhãn hổ phách `AppColors.amberWarn`).
- **Đủ hàng**: `stockAvailable > 5` (nhãn xanh lục `AppColors.emerald`).

#### 8.3.2. Tab 1: Tồn kho mặt hàng & Các hộp thoại điều chỉnh kho

- **4 thẻ KPI tương tác (Interactive Metric Filters)**: Hiển thị và đồng thời đóng vai trò bộ lọc 1-click (`_toggleStockFilter`):
  1. *Tổng mã hàng (SKU)* (`all`).
  2. *Tổng tồn trong kho* (`in_stock` — hiển thị `totalOnHand` và số mã đủ hàng).
  3. *Đang giữ chỗ (Đã đặt)* (`reserved` — hiển thị `totalReserved` và số SKU đang có đơn đặt trước).
  4. *Hết hàng / Sắp hết* (`low_or_out` — hiển thị số mã có `stockAvailable <= 5`).
- **Thanh công cụ & Nghiệp vụ nhập/xuất kho**:
  - Tìm kiếm có chống dội **250ms debounce** (`_searchDebounce`) theo tên sản phẩm / SKU và lọc theo danh mục.
  - **Điều chỉnh kho cho từng mặt hàng** (`showSellerStockAdjustmentDialog` trong `seller_inventory_dialogs.dart` và phiên bản gọn `showSellerQuickStockDialog` trong `seller_quick_stock_dialog.dart`):
    - Hiển thị nhanh 3 chỉ số hiện tại (`Tồn thực tế`, `Đang giữ chỗ`, `Khả dụng bán`).
    - Chọn loại phiếu: `Nhập kho (+)` (ghi `stock_movements` loại `purchase`) hoặc `Xuất / Hao hụt (-)` (ghi loại `adjustment`).
    - Hỗ trợ chip chọn nhanh số lượng `[5, 10, 20, 50, 100]` và trường *Lý do bắt buộc*.
    - **Kiểm tra ràng buộc bất biến**: Khi xuất/giảm kho, form chặn ngay nếu `stockOnHand - qty < stockReserved` (*"Không thể giảm dưới mức đang giữ chỗ"*). Tầng `SellerRepository.adjustStock` kiểm tra lại `newOnHand < 0 || newAvailable < 0` trước khi commit `WriteBatch`.
  - **Bù nhanh 1-Click cho nhóm hết / sắp hết (`showSellerAutoRestockDialog`)**:
    - Hỗ trợ 2 chế độ tính toán:
      - *Nâng lên định mức an toàn*: `delta = targetQty - item.stockAvailable` (chỉ bù các mã có `delta > 0`).
      - *Cộng thêm số lượng cố định*: `delta = +N` cho mọi mã hết/sắp hết.
    - Cung cấp chip mức nhanh `[10, 15, 20, 30, 50]`, danh sách xem trước chi tiết từng mã sẽ được cộng bao nhiêu cái, và thực thi đồng loạt qua `SellerRepository.batchAdjustStock()`.
  - **Nhập kho hàng loạt từ Excel / CSV (`showSellerInventoryCsvImportDialog`)**:
    - Hỗ trợ định dạng mỗi dòng `SKU (hoặc productId), Số lượng (+/-), Ghi chú (tuỳ chọn)` với các dấu phân tách `,`, `;` hoặc Tab (`\t`); tự động bỏ qua dòng tiêu đề nếu cột đầu chứa `sku`/`mã`.
    - Đối chiếu không phân biệt hoa thường theo cả `sku` lẫn `productId`, phân tách rõ số dòng **Hợp lệ** và **Lỗi/Bỏ qua** trước khi gọi `batchAdjustStock` (`runChunkedBatches` với `maxOpsPerBatch: 400`, 2 ops/mã).
  - **Xuất báo cáo tồn kho**: Tải file `bao_cao_ton_kho_ddMMyyyy_HHmm.csv` gồm 8 cột chi tiết.
- **Bảng / Thẻ tồn kho**: Bảng `SellerResponsiveTable` (`minWidth: 940`, 7 cột) trên Desktop và thẻ `_buildMobileInventoryCard` trên Mobile, phân trang **20 mặt hàng/trang**.

#### 8.3.3. Tab 2: Lịch sử phiếu nhập xuất kho (`SellerMovementsTab`)

Widget `SellerMovementsTab` (`lib/features/seller/widgets/seller_movements_tab.dart`) đọc luồng `stockMovementsStreamProvider` và đối chiếu tên sản phẩm/SKU từ `allItems`:
- **Tìm kiếm debounce 250ms**: Tìm theo tên sản phẩm, SKU, `productId`, lý do (`reason`) và `referenceId`.
- **6 nhóm bộ lọc loại phiếu (`_typeFilterMap`)**:
  - `Tất cả`
  - `Nhập kho (+)` (`purchase`)
  - `Xuất bán đơn hàng` (`sale_online`, `order_confirm`)
  - `Giữ chỗ / Huỷ giữ chỗ` (`reserve`, `release`)
  - `Hoàn trả kho` (`return`)
  - `Điều chỉnh / Kiểm kê` (`adjustment`, `audit_override`)
- **Hiển thị trực quan**: Biến động dương (`+N`) tô màu xanh lục (`#059669`), biến động âm (`-N`) tô màu đỏ (`#DC2626`), nhãn loại phiếu tiếng Việt (`StockMovement.typeLabel`), thời gian định dạng `dd/MM/yyyy HH:mm`, hỗ trợ bảng Desktop (`minWidth: 880`, 5 cột) và thẻ Mobile, phân trang **20 phiếu/trang**.
- **Xuất CSV lịch sử kho**: Nút *"Xuất Excel / CSV"* tải xuống file `lich_su_nhap_xuat_kho_ddMMyyyy_HHmm.csv` gồm **8 cột** (Thời gian, Mã SKU, Tên sản phẩm, Mã định danh SP, Loại phiếu, Biến động số lượng, Lý do / Ghi chú, Người tạo Actor UID).

---

### 8.4. Xử lý Đơn hàng (`/seller/orders`)

Màn hình `SellerOrdersScreen` (`lib/features/seller/seller_orders_screen.dart`), thẻ `SellerOrderCard` (`lib/features/seller/widgets/seller_order_card.dart`) và hộp thoại `SellerOrderDetailDialog` (`lib/features/seller/dialogs/seller_order_detail_dialog.dart`) điều phối toàn bộ quy trình xử lý đơn hàng từ lúc đặt đến khi giao thành công hoặc hoàn tiền.

#### 8.4.1. Lắng nghe Realtime, Tự động huỷ đơn VietQR quá hạn 15 phút & Hạng khách hàng VIP

- **Lắng nghe Realtime & Tự động huỷ đơn VietQR quá hạn (`_scheduleAutoCancelExpired`)**:
  - Mỗi khi `sellerOrdersStreamProvider` phát dữ liệu mới, màn hình quét các đơn thoả mãn `order.isVietQrExpired()` (đơn chuyển khoản VietQR chưa thanh toán quá thời hạn **15 phút** kể từ lúc đặt).
  - Sử dụng tập `_autoCancelAttempted` để tránh gọi lặp lại, sau đó kích hoạt `OrderRepository.autoCancelExpiredVietQrOrders()` trong `addPostFrameCallback` để tự động chuyển đơn sang `canceled` kèm lý do hết hạn thanh toán.
- **Hiển thị Hạng khách hàng thân thiết (Customer VIP Tier)**:
  - Nhóm toàn bộ đơn hàng theo `userId`, tính hạng thành viên bằng `CustomerLoyaltyProgress.fromOrders(list).currentTier` và truyền `CustomerTier` vào từng `SellerOrderCard`.
  - Trên tiêu đề mỗi thẻ đơn hàng, huy hiệu hạng khách hàng (kèm biểu tượng `badgeIcon` và màu sắc riêng của từng hạng) hiển thị ngay cạnh mã đơn `#shortCode` giúp người bán nhận diện khách VIP để ưu tiên chăm sóc.
- **Thống kê nhanh & Bộ lọc đa tầng**:
  - *4 thẻ KPI*: `Chờ duyệt` (`pending`), `Đã duyệt` (`confirmed`), `Đang giao` (`packing` + `shipped`), `Thành công` (`delivered` + `completed`).
  - *Lọc theo thời gian (`SellerTimePresetRow`)*: `Tất cả`, `Hôm nay`, `7 ngày qua`, `30 ngày qua` và chọn khoảng ngày tuỳ chỉnh (`pickSellerDateRange` từ `01/01/2023` đến hết năm sau).
  - *7 chip trạng thái kèm bộ đếm thời gian thực*: Tất cả, Chờ duyệt, Đã xác nhận, Đang đóng gói, Đang giao, Đã giao, Đã huỷ.
  - *Tìm kiếm theo cơ chế Áp dụng / Đặt lại (`SellerSearchFilterRow`)*: Tìm không dấu theo `shortCode`, `id`, tên người nhận, số điện thoại và tên sản phẩm đầu tiên (`firstItemName`).
  - *Phân trang*: **20 đơn hàng/trang** (`_pageSize = 20`).

#### 8.4.2. Máy trạng thái 6 bước & Giao dịch tồn kho nguyên tử (Atomic Transactions)

Quy trình xử lý đơn hàng tuân theo máy trạng thái 6 bước tuyến tính cộng với nhánh huỷ đơn (`canceled`) và nhánh trả hàng/hoàn tiền:

```mermaid
stateDiagram-v2
    [*] --> pending : Khách đặt hàng
    pending --> confirmed : Duyệt đơn (confirmOrder)\n[stock_reserved +Q, stock_available -Q, log 'reserve']
    confirmed --> packing : Đóng gói xong (updateOrderStatus)
    packing --> shipped : Bàn giao vận chuyển (updateOrderStatus)
    shipped --> delivered : Giao thành công (updateOrderStatus)\n[stock_on_hand -Q, stock_reserved -Q, log 'sale_online']\n[COD: tự động ghi nhận payment 'paid']
    delivered --> completed : Hoàn tất đơn hàng

    pending --> canceled : Huỷ đơn (không đổi kho) / Quá hạn 15p VietQR
    confirmed --> canceled : Huỷ đơn [stock_reserved -Q, stock_available +Q, log 'release']
    packing --> canceled : Huỷ đơn [stock_reserved -Q, stock_available +Q, log 'release']
    shipped --> canceled : Huỷ đơn [stock_reserved -Q, stock_available +Q, log 'release']
```

Tất cả các bước chuyển trạng thái đều thực thi trong **`WriteBatch` nguyên tử** tại `SellerRepository` (`lib/repositories/seller_repository.dart`), đồng thời ghi nhật ký vào subcollection `orders/{id}/history`:

| Chuyển trạng thái | Phương thức Repository | Biến động Tồn kho (`inventory/{productId}`) | Phiếu kho (`stock_movements`) | Nghiệp vụ kèm theo |
| :--- | :--- | :--- | :--- | :--- |
| `pending → confirmed` | `confirmOrder` | `on_hand`: giữ nguyên<br>`reserved`: `+qty`<br>`available`: `-qty` | `type: 'reserve'`<br>`quantity: +qty` | Đọc tổng SL theo `productId` từ `orders/{id}/items`; chặn duyệt nếu đơn VietQR chưa thanh toán |
| `confirmed → packing` | `updateOrderStatus` | Không đổi | Không tạo | Ghi `orders/{id}/history` |
| `packing → shipped` | `updateOrderStatus` | Không đổi | Không tạo | Ghi `orders/{id}/history` |
| `shipped → delivered` | `updateOrderStatus` | `on_hand`: `-qty`<br>`reserved`: `-qty`<br>`available`: giữ nguyên ($\Delta = 0$) | `type: 'sale_online'`<br>`quantity: -qty` | Ghi `delivered_at`; nếu là **COD chưa thu tiền** → tự động cập nhật `payment_status = 'paid'` và tạo chứng từ `payments/{orderId}` (`cod_collected_amount`, `collected_by`, `collected_at`) đáp ứng quy tắc `codHasProof()` |
| `pending → canceled` | `cancelOrderByStaff` | Không đổi (chưa giữ chỗ) | Không tạo | Lưu `cancel_reason`, `canceled_by` |
| `confirmed/packing/shipped → canceled` | `cancelOrderByStaff` | `on_hand`: giữ nguyên<br>`reserved`: `-qty`<br>`available`: `+qty` | `type: 'release'`<br>`quantity: +qty` | Giải phóng tồn kho đang giữ chỗ |
| Trả hàng sau giao & hoàn tiền | `refundOrderPayment` | `on_hand`: `+qty`<br>`reserved`: giữ nguyên<br>`available`: `+qty` | `type: 'return'`<br>`quantity: +qty` | Chỉ hoàn kho khi `order.returnRequested && order.isDeliveredOrCompleted` |

#### 8.4.3. Xác nhận thanh toán VietQR / SePAY & Quy trình Hoàn tiền (Refund)

- **Xác nhận thanh toán chuyển khoản VietQR (`unpaid → paid`)**:
  - Khi đơn có `order.awaitingTransfer == true`, thẻ `SellerOrderCard` hiển thị 2 nút:
    1. **Đối soát SePAY (`_checkSepay`)**: Lấy API token qua `SepayService.resolveApiKey(store?.sepayApiKey)`, gọi `SepayService.checkPaymentForOrder()` đối chiếu giao dịch ngân hàng theo mã đơn `shortCode`, số tiền `order.total` và số tài khoản `store?.bankAccountNo`. Nếu khớp, hệ thống tự động gọi `confirmBankTransferPayment()`.
    2. **Xác nhận đã nhận tiền (`_confirmBankTransfer`)**: Mở hộp thoại xác nhận thủ công, sau đó gọi `SellerRepository.confirmBankTransferPayment()` chạy `WriteBatch` cập nhật `orders/{id}.payment_status = 'paid'` và tạo chứng từ `payments/{id}` (`method: 'bank_transfer'`, `status: 'paid'`, `verified_by: staffUid`).
  - **Rào chắn an toàn (Guardrail)**: Đối với đơn VietQR ở trạng thái `pending` nhưng chưa thanh toán (`isUnpaidVietQrPending`), nút *"Duyệt đơn & Trừ kho"* bị ẩn và thay bằng thông báo *"Chờ khách CK VietQR / Đối soát SePAY trước khi duyệt đơn"*.

- **Quy trình Duyệt hoàn tiền (`paid → refunded`)**:
  - Khi `order.needsRefund == true` (gồm 2 trường hợp: **đơn đã huỷ sau khi khách đã thanh toán** hoặc **khách gửi yêu cầu trả hàng trong 7 ngày** sau khi nhận hàng), thẻ đơn hàng hiển thị khung cảnh báo màu hổ phách chứa thông tin lý do & tài khoản nhận hoàn tiền của khách (`SelectableText`) cùng nút **"Xác nhận đã hoàn tiền"** / **"Nhận hàng trả & Hoàn tiền"**.
  - Người bán nhập mã giao dịch ngân hàng / ghi chú hoàn tiền và xác nhận. `SellerRepository.refundOrderPayment()` thực thi `WriteBatch` nguyên tử:
    1. Cập nhật `orders/{id}.payment_status = 'refunded'`.
    2. Cập nhật (hoặc tạo mới nếu chưa tồn tại) `payments/{id}` sang `status: 'refunded'` kèm `refund_reason`, `refunded_by`, `refunded_at`.
    3. Nếu là đơn trả hàng sau khi giao/hoàn tất (`order.returnRequested && order.isDeliveredOrCompleted`), tự động cộng lại `stock_on_hand` và `stock_available`, đồng thời tạo phiếu `stock_movements` loại `return`.
    4. Ghi nhận vết xử lý vào `orders/{id}/history`.

#### 8.4.4. Hộp thoại Chi tiết Đơn hàng (`SellerOrderDetailDialog`)

Khi bấm *"Xem chi tiết"* trên thẻ đơn hàng, `SellerOrderDetailDialog` (sử dụng khung dùng chung `SellerDetailDialogFrame`) hiển thị đầy đủ:
- Trạng thái đơn hàng & trạng thái thanh toán dạng pill.
- Thông tin người nhận, SĐT, địa chỉ giao hàng đầy đủ, ghi chú giao hàng, lý do huỷ hoặc lý do yêu cầu trả hàng.
- **Khối Thông tin Hoá đơn VAT** (chỉ hiển thị khi `order.invoiceInfo?.required == true`): Tên công ty, Mã số thuế, Địa chỉ công ty, Email nhận hoá đơn và trạng thái xuất HĐ (`Đã xuất hoá đơn (Số: ...)` hoặc `Chờ kế toán / Admin xuất hoá đơn`).
- **Danh sách sản phẩm (`SellerOrderItemsFutureList`)**: Tải từ `orders/{id}/items` kèm ảnh thu nhỏ, đơn giá, số lượng và thành tiền.
- **Bảng tổng kết tiền**: Tạm tính (`subtotal`), Phí giao hàng (`deliveryFee`) và Tổng thanh toán (`total`).
- **Dòng thời gian lịch sử trạng thái (`_OrderHistoryTimeline`)**: Đọc `orders/{id}/history` sắp xếp tăng dần theo `created_at`, hiển thị từng bước chuyển `from_status → to_status` kèm dấu chấm màu đại diện và thời điểm thực hiện.

---

### 8.5. Thống kê Doanh thu & Xuất Báo cáo CSV (`/seller/revenue`)

Màn hình `SellerRevenueScreen` (`lib/features/seller/seller_revenue_screen.dart` — đáp ứng Use Case **UC-18**) cung cấp công cụ đối soát tài chính minh bạch giữa doanh thu thực thu, công nợ chờ đối soát và tỷ trọng từng phương thức thanh toán.

#### 8.5.1. Quy tắc tính toán chuẩn hoá (`RevenueCalculator`)

Để đảm bảo số liệu nhất quán tuyệt đối giữa Dashboard Quản trị và Doanh thu Người bán, toàn bộ công thức tài chính được đóng gói tại `lib/core/revenue_calculator.dart`:

- **Đơn hàng hợp lệ (`isValidRevenueOrder`)**: Loại trừ mọi đơn có `status == OrderStatus.canceled` hoặc `paymentStatus == PaymentStatus.refunded`.
- **Phân loại "Đã thanh toán" (`isPaidOrder`)**: Đơn hàng hợp lệ thoả mãn một trong các điều kiện: `status == delivered`, `status == completed`, hoặc `paymentStatus == paid` (chuyển khoản VietQR đã xác nhận hoặc COD đã thu hộ). Các đơn hợp lệ còn lại thuộc nhóm **"Chưa thanh toán / Chờ đối soát"**.
- **Công thức Doanh thu ròng thực nhận (`orderNetRevenue`)**:
  $$\text{Doanh thu thực nhận} = \max\left(0,\; \text{order.total} - \text{order.deliveryFee}\right)$$
  *(Nếu kết quả âm do trường hợp biên đặc biệt, hệ thống trả về `order.subtotal`).*
- **Ngày thanh toán / Ngày dự kiến thanh toán (`paymentOrExpectedDate`)**:
  - Đơn đã thanh toán: lấy `order.createdAt`.
  - Đơn chưa thanh toán: lấy `order.createdAt + 30 ngày` (mốc đối soát công nợ dự kiến).
- **Tổng hợp kỳ báo cáo (`RevenueCalculator.summarize`)**: Trả về đối tượng `RevenueSummary` chứa `paidRevenue`, `unpaidRevenue`, `paidCount`, `unpaidCount`, `totalRevenue` và `totalValidOrders`.

#### 8.5.2. Giao diện Phân tích KPI, Biểu đồ Kênh thanh toán & Đối soát Kế toán

- **Mặc định kỳ thống kê**: Khởi tạo ở mốc **30 ngày qua** (`SellerTimePreset.last30Days`), cho phép chuyển sang `Tất cả`, `Hôm nay`, `7 ngày qua` hoặc khoảng ngày tuỳ chỉnh, kết hợp tìm kiếm theo mã đơn / tên khách / SĐT.
- **4 thẻ KPI doanh thu** (bố cục đáp ứng 1 / 2 / 4 cột theo bề rộng màn hình):
  1. *Tổng doanh thu thực thu*: `summary.paidRevenue` + số đơn đã thu & tổng doanh thu kỳ.
  2. *Doanh thu chờ đối soát*: `summary.unpaidRevenue` + số đơn đang xử lý chưa thanh toán.
  3. *Kênh VietQR (Chuyển khoản)*: `qrRevenue` + số đơn thanh toán qua VietQR EMVCo.
  4. *Kênh COD (Thu hộ)*: `codRevenue` + số đơn giao hàng thu tiền mặt.
- **3 tab lọc danh sách đơn hàng (`_RevenueTab`)**: `Tất cả`, `Chưa thanh toán`, `Đã thanh toán` (kèm bộ đếm và banner ghi chú công thức doanh thu). Tiêu đề cột ngày tự động thích ứng theo tab (`Ngày thanh toán` / `Ngày dự kiến TT` / `Ngày TT / Dự kiến`).
- **Bảng / Thẻ đối soát & Chi tiết doanh thu từng đơn**:
  - Desktop hiển thị `SellerResponsiveTable` (`minWidth: 880`, 6 cột); Mobile hiển thị `_buildMobileRevenueCard`; phân trang **20 đơn/trang**.
  - Bấm *"Xem chi tiết"* mở **`OrderRevenueDetailDialog`** (`lib/features/seller/dialogs/order_revenue_detail_dialog.dart`), hiển thị thông tin khách hàng, ngày thanh toán/dự kiến, danh sách sản phẩm (`SellerOrderItemsFutureList`) và khối bóc tách tài chính nổi bật: *Tổng giá trị đơn hàng (khách trả) − Phí vận chuyển nội địa = Doanh thu thực nhận*.
- **Khối Biểu đồ Tỷ trọng Kênh & Tổng kết Đối soát Kế toán (`_buildChannelSplitAndSummary`)**:
  - *Thẻ Tỷ Trọng Kênh Thanh Toán*: Vẽ biểu đồ vòng tròn Donut tuỳ biến bằng `CustomPainter` (`_SplitDonutPainter` sử dụng `Canvas.drawCircle` nền màu cam COD và `Canvas.drawArc` cung màu xanh navy VietQR theo tỷ lệ `qrRatio`), hiển thị phần trăm VietQR ở tâm, đi kèm 2 thanh tiến trình `_ChannelProgressItem` cho VietQR và COD.
  - *Thẻ Tổng Kết Đối Soát Kế Toán*: Liệt kê rõ 4 dòng kế toán cho tập đơn hợp lệ trong kỳ: Doanh thu thực thu (Đã TT), Công nợ chờ đối soát (Chưa TT), Phí vận chuyển nội địa đã khấu trừ (`- totalShippingFee`) và Tổng doanh thu ròng trong kỳ (`summary.totalRevenue`).

#### 8.5.3. Cơ chế Xuất báo cáo CSV đa nền tảng (`CsvExporter`)

Tiện ích xuất báo cáo được thiết kế theo mẫu **Conditional Import** của Dart tại `lib/core/csv_exporter.dart` để chạy mượt mà trên cả Flutter Web lẫn Mobile/Desktop/VM Test:

```dart
import 'csv_exporter_stub.dart'
    if (dart.library.html) 'csv_exporter_web.dart' as impl;
```

- **Định dạng chuẩn Excel tiếng Việt (`CsvExporter.buildCsvContent`)**:
  - Gắn ký tự **UTF-8 BOM (`\uFEFF`)** ở đầu tệp để Microsoft Excel nhận diện đúng mã hoá UTF-8, không bị lỗi font chữ tiếng Việt có dấu.
  - Xử lý thoát chuỗi chuẩn **RFC 4180** (`_escapeCsvCell`): chuyển ký tự xuống dòng `\r\n`/`\n` thành khoảng trắng; nếu ô dữ liệu chứa dấu phẩy (`,`), ngoặc kép (`"`) hoặc chấm phẩy (`;`), tự động bọc trong dấu ngoặc kép và nhân đôi dấu ngoặc kép bên trong (`""`).
- **Triển khai trên trình duyệt Web (`lib/core/csv_exporter_web.dart`)**:
  - Mã hoá nội dung sang byte UTF-8 (`utf8.encode`), khởi tạo `html.Blob([bytes], 'text/csv;charset=utf-8')`, tạo đường dẫn tạm qua `html.Url.createObjectUrlFromBlob(blob)`.
  - Tạo phần tử ẩn `<a download="filename">`, thêm vào `document.body`, gọi `anchor.click()` để trình duyệt tải tệp trực tiếp xuống máy người dùng, sau đó xoá phần tử và giải phóng bộ nhớ bằng `html.Url.revokeObjectUrl(url)`, trả về `true`.
- **Triển khai dự phòng Stub (`lib/core/csv_exporter_stub.dart`)**:
  - Trên môi trường không hỗ trợ `dart:html` (Mobile, Desktop hoặc Unit/Widget Test), tự động sao chép toàn bộ chuỗi CSV vào bộ nhớ tạm hệ thống qua `Clipboard.setData(ClipboardData(text: content))` và trả về `false` để giao diện hiển thị thông báo tương ứng.
- **Định dạng tệp báo cáo Doanh thu**: Tên tệp sinh động theo khoảng thời gian lọc `Doanhthu_{dd_MM_yyyy}_{dd_MM_yyyy}.csv` (hoặc `All` nếu không giới hạn ngày bắt đầu), gồm 6 cột: `Đơn hàng`, `Khách hàng`, `Trạng thái`, `Phương thức thanh toán`, `Số tiền thanh toán`, `Ngày thanh toán`.

---

## CHƯƠNG 9: PHÂN HỆ QUẢN TRỊ VIÊN (ADMIN MODULE)

Phân hệ Quản trị viên (`lib/features/admin/*`) là trung tâm điều hành và kiểm soát toàn bộ hệ thống **DHHShop**, dành riêng cho tài khoản mang vai trò `admin` (và phân cấp bảo vệ đặc biệt cho **Super Admin gốc** có cờ `is_super_admin: true`). Khác với Kênh Người bán (Seller Hub) tập trung vào tác nghiệp đơn hàng và kho hàng hằng ngày, phân hệ Admin đảm nhiệm quản trị định danh & phân quyền (RBAC), tổ chức cây danh mục và mạng lưới chi nhánh (Hub), quản lý xuất hoá đơn GTGT (VAT), biên tập nội dung CMS/tuyển dụng, cấu hình động toàn hệ thống (`settings/*`), can thiệp ngoại lệ khẩn cấp (**Break-Glass**) và giám sát nhật ký kiểm toán bất biến (**Audit Logs**).

### 9.1. Kiến trúc dữ liệu và tầng Repository của phân hệ Quản trị

Toàn bộ nghiệp vụ quản trị được tập trung trong lớp `AdminRepository` (`lib/repositories/admin_repository.dart`), kết nối trực tiếp với Cloud Firestore thông qua Riverpod (`adminRepositoryProvider`, `currentAdminProfileProvider`, `careersStreamProvider`).

#### 9.1.1. Cơ chế định danh tác nhân quản trị và Ghi lô nguyên tử kèm Audit Log

- **Định danh tác nhân động (`resolveAdminActor` & `readAdminActorFromRef`):** Thay vì gắn cứng chuỗi định danh quản trị viên trên giao diện, mọi thao tác Admin đều đọc cặp `(uid, email)` trực tiếp từ Firebase Auth và stream `users/{uid}` (`currentAdminProfileProvider`).
- **Ghi lô nguyên tử kèm kiểm toán (`_runAuditedBatch`):** Mọi hành vi thay đổi dữ liệu nhạy cảm (khóa/mở tài khoản, đổi quyền, lưu cửa hàng, cập nhật cấu hình, xuất hoá đơn VAT, can thiệp Break-Glass) đều được thực thi trong một `WriteBatch` nguyên tử kết hợp hàm `appendAuditLog(...)`. Điều này bảo đảm dữ liệu nghiệp vụ và bản ghi nhật ký `audit_logs/{logId}` hoặc cùng thành công, hoặc cùng thất bại — triệt tiêu khả năng thay đổi dữ liệu mà không để lại dấu vết kiểm toán.

#### 9.1.2. Tổng hợp các mô hình dữ liệu quản trị (`lib/models/`)

| Mô hình dữ liệu | Collection / Document Firestore | Các trường cốt lõi và mục đích nghiệp vụ |
|---|---|---|
| `AuditLogEntry` (`audit_log_entry.dart`) | `audit_logs/{logId}` | `user_id`, `actor_email`, `action`, `target_type`, `target_id`, `reason`, `details`, `created_at`. Bất biến tuyệt đối (`allow update, delete: if false` trong Firestore Rules). |
| `StoreItem` (`store_item.dart`) | `stores/{storeId}` | `name`, `code` (Hub Code), `phone`, `address`, `opening_hours`, `manager_name`, `is_active`, `is_deleted` (hỗ trợ xoá mềm và khôi phục 1 chạm). |
| `CareerItem` & `CareerRequirement` (`career_item.dart`) | `careers/{careerId}` | `title`, `pay`, `description`, `requirements` (hỗ trợ tiêu chí tích xanh `✓` và dấu loại trừ `[x]` đỏ), `status` (`active` \| `paused`). |
| `StoreSettings` (`store_settings.dart`) | `settings/store` | Thông tin thương hiệu (`name`, `phone`, `address`, `opening_hours`), phí ship mặc định (`delivery_fee_flat`), cổng VietQR EMVCo (`bank_bin`, `bank_account_no`, `bank_account_name`), `sepay_api_key`, nội dung giới thiệu & Footer (`about_intro`, `commitments`, `footer_description`, `footer_badge`, `show_map`, `map_note`, `copyright`). |
| `OperationsSettings` (`operations_settings.dart`) | `settings/operations` | `low_stock_threshold` (mặc định `5`), `allow_cod`, `allow_bank_transfer`, `enable_vat_invoice`, `vat_rate_percent` (mặc định `10%`), `auto_cancel_unpaid_hours` (mặc định `24h`), `max_cart_quantity_per_item` (mặc định `10`). |
| `VoucherSettings` & `VoucherItemConfig` (`voucher_settings.dart`) | `settings/vouchers` | `enabled`, `default_voucher_code`, danh sách `items` (`code`, `title`, `subtitle`, `badge`, `discount_amount`, `min_order_amount`, `enabled`) kèm hàm kiểm tra điều kiện `isEligible()` và `calculateDiscount()`. |
| `ChatbotSettings` (`chatbot_settings.dart`) | `settings/chatbot` | `enabled`, `api_key`, `model` (có hàm `sanitizeModel()` tự động nâng cấp các model cũ/deprecated về `gemini-3.5-flash-lite`), `temperature` (`0.0–2.0`), `rag_top_k` (`1–20`), `welcome_message`, `suggestions`, `system_prompt`. |

---

### 9.2. Bảng điều khiển KPI, Quy trình Đơn hàng & Tổng quan Hệ thống

Hệ thống tách bạch rõ hai màn hình tổng quan cho hai mục tiêu giám sát khác nhau:

#### 9.2.1. Tổng quan Điều hành Kinh doanh & Quy trình Đơn hàng (`admin_dashboard_screen.dart` — UC-19)

Màn hình `AdminDashboardScreen` (dùng chung cho tuyến kinh doanh Admin & Seller Hub) tổng hợp dữ liệu thời gian thực từ `sellerOrdersStreamProvider` và `sellerProductsStreamProvider`:

1. **Bộ lọc khung thời gian & Xuất báo cáo CSV:**
   - Hỗ trợ 4 khung thời gian (`_DashboardRange`): **Hôm nay**, **7 ngày qua**, **30 ngày qua** (mặc định) và **Toàn thời gian**.
   - Nút **Làm mới Realtime** (`ref.invalidate`) đồng bộ lại luồng Firestore và nút **Xuất Báo Cáo** gọi `CsvExporter.exportCsv()` xuất 7 cột (`Mã đơn`, `Khách hàng`, `Trạng thái`, `Kênh thanh toán`, `Trạng thái TT`, `Doanh thu thực nhận (VNĐ)`, `Thời gian tạo`).
2. **4 Thẻ chỉ số KPI chính (`_StitchKpiCard`):**
   - **DOANH THU:** Hiển thị doanh thu thực thu (`RevenueCalculator.summarize(orders).paidRevenue`, tự động loại trừ đơn huỷ và đơn hoàn tiền), thanh tiến độ tỷ lệ đã thu (`paidRatio`), số tiền chờ đối soát (`unpaidRevenue`) và đếm số đơn đã thu/chờ thu. Bấm vào điều hướng tới `/seller/revenue`.
   - **ĐƠN HÀNG CẦN XỬ LÝ:** Tổng số đơn tồn đọng (`pending + confirmed + packing + shipped`), tách rõ hai chỉ số phụ: *Chờ duyệt mới* (`pendingCount`) và *Đang đóng & giao* (`processingCount`). Bấm vào nhảy thẳng tới danh sách đơn đã lọc sẵn trạng thái `pending`.
   - **TỶ LỆ GIAO / HOÀN TẤT:** Tính phần trăm `(delivered + completed) / totalOrders` cùng tỷ lệ huỷ (`cancelRate`) và nhãn chuẩn SLA Hub.
   - **TỒN KHO AN TOÀN:** Tỷ lệ phần trăm SKU đạt mức an toàn, cảnh báo đỏ khi có SKU sắp cạn (`lowStockCount`) hoặc chạm mốc 0 (`outOfStockCount`), kèm lối tắt **Bù kho →** tới `/seller/inventory`.
3. **Biểu đồ doanh thu theo kênh & Quy trình xử lý đơn hàng 5 chặng (`_buildFulfillmentFlowCard`):**
   - Trái (flex 7): `_ChannelRevenueChartCard` trực quan hóa biến động doanh thu theo phương thức thanh toán (COD vs VietQR).
   - Phải (flex 5): **Fulfillment Flow** hiển thị số lượng đơn thời gian thực qua 5 chặng luân chuyển:
     1. *Đơn Mới Tạo (`Pending`)* — cần duyệt đối soát thanh toán & trừ kho.
     2. *Đã Xác Nhận & Đóng Gói (`Confirmed` + `Packing`)*.
     3. *Đang Giao Bưu Tá (`Shipped`)*.
     4. *Đã Giao (`Delivered`)*.
     5. *Hoàn Tất Đối Soát (`Completed`)*.
     - Thanh tóm tắt đáy hiển thị tổng đơn kỳ này và số đơn đã huỷ (`canceledCount`); mỗi chặng đều cho phép bấm để lọc danh sách đơn tương ứng.
4. **Top 5 Sản phẩm bán chạy & Cảnh báo khẩn cấp:**
   - `_buildBestSellersCard`: Xếp hạng Top 5 sản phẩm theo số đơn hợp lệ (`RevenueCalculator.isValidRevenueOrder`), hiển thị mã SKU, số tồn khả dụng hiện tại và tổng doanh thu ròng.
   - `_buildUrgentAlertsCard`: Liệt kê tối đa 4 SKU có tồn kho thấp (`stockAvailable <= 5`, gắn nhãn `HẾT HÀNG` đỏ hoặc `Còn X` vàng) và tối đa 4 đơn hàng đang chờ duyệt / chờ chuyển khoản (`pending` hoặc `awaitingTransfer`).

#### 9.2.2. Tổng quan Quản trị Hệ thống (`admin_system_overview_screen.dart` — `/admin/dashboard`)

Màn hình `AdminSystemOverviewScreen` đóng vai trò trang chủ riêng của Kênh Admin, giám sát sức khỏe quản trị và hạ tầng tích hợp:

- **4 Thẻ KPI Quản trị (`_AdminKpiCard`):**
  1. **NGƯỜI DÙNG & PHÂN QUYỀN:** Tổng số tài khoản, phân rã theo vai trò (`Khách`, `Seller`, `Admin`) và số tài khoản đang bị khóa (`!isActive`).
  2. **CHI NHÁNH HUB & DANH MỤC:** Số Hub đang hoạt động trên tổng số chi nhánh và số danh mục đang bật hiển thị.
  3. **HOÁ ĐƠN VAT ĐIỆN TỬ:** Số đơn đang chờ xuất hoá đơn (`invoiceInfo.required && !issued && status != canceled`) và số hoá đơn đã phát hành hợp lệ.
  4. **HẠ TẦNG & TÍCH HỢP:** Đếm số bản ghi Audit Log và kiểm tra trạng thái sẵn sàng của 3 cổng tích hợp theo thời gian thực: **VietQR** (`bankBin` & `bankAccountNo`), **SePAY** (`sepayApiKey` hoặc env `SEPAY_API_KEY`) và **AI Gemini** (`apiKey` & `chatbotSettings.enabled`).
- **Nhật ký kiểm toán gần nhất:** Hiển thị 6 bản ghi `audit_logs` mới nhất kèm tác nhân và thời gian, có nút **Xem tất cả →** (`/admin/audit-logs`).
- **Điều hành quản trị nhanh:** 5 lối tắt trực tiếp tới Người dùng & RBAC, Break-Glass, Cấu hình VietQR/SePAY/AI, Danh mục & Chi nhánh Hub, và CMS Tuyển dụng.

---

### 9.3. Quản lý Người dùng, Phân quyền RBAC & Hồ sơ Khách hàng 360°

Được hiện thực hóa tại `admin_users_screen.dart` và `widgets/customer_360_dialog.dart` (UC-20).

#### 9.3.1. Tìm kiếm, Lọc đa chiều & Thao tác hàng loạt (`AdminUsersScreen`)

- **4 Thẻ thống kê:** Tổng người dùng (hoạt động/bị khóa), Khách hàng (số lượng VIP/Thân thiết có chi tiêu hợp lệ `>= 5.000.000₫`), Vận hành Seller, và Quản trị Admin.
- **Bộ lọc và sắp xếp:**
  - Tìm kiếm tức thời không dấu (`normalizeSearch`) theo Email, Họ tên, Số điện thoại hoặc UID.
  - 6 chip lọc nhanh: *Tất cả*, *Khách hàng*, *Thân thiết / VIP*, *Vận hành Seller*, *Quản trị Admin*, *Tài khoản bị khóa*.
  - Bộ lọc hạng thành viên (`vip`, `gold`, `silver`, `member`) và sắp xếp theo tổng chi tiêu giảm dần (`spent_desc`) hoặc tổng số đơn giảm dần (`orders_desc`).
  - Hỗ trợ **Xuất CSV Người dùng** gồm 11 cột (từ UID, vai trò, trạng thái, hạng thành viên đến tổng chi tiêu hợp lệ).
- **Cơ chế bảo vệ phân cấp RBAC (`_verifyAdminHierarchyPermission`):**
  Hệ thống áp đặt 3 quy tắc bảo mật bất khả xâm phạm tại cả UI (`_isManageable`) và `AdminRepository`:
  1. Không quản trị viên nào được phép **tự khóa** hoặc **tự thay đổi vai trò** của chính mình (`targetUid == adminUid`).
  2. Tài khoản **Super Admin gốc** (`is_super_admin: true` / `isRootAdmin`) được bảo vệ tuyệt đối — không ai có thể khóa hoặc hạ quyền.
  3. Các Admin phụ (được bổ nhiệm sau) **không được phép** khóa/đổi quyền của Admin khác và **không được phép** bổ nhiệm vai trò `admin`; chỉ Super Admin gốc mới có thẩm quyền phân quyền cấp `admin`.
- **Phân quyền & Khóa/Mở tài khoản (Đơn lẻ và Hàng loạt):**
  - Chuyển đổi vai trò giữa `customer` ↔ `seller` ↔ `admin` (`changeUserRole` → ghi audit `user.role_change`).
  - Khóa/mở khóa quyền đăng nhập thông qua trường `is_active` (`toggleUserActive` → ghi audit `user.lock` / `user.unlock`).
  - Hỗ trợ chọn nhiều tài khoản hợp lệ (`_selectedUids`) để đổi vai trò hàng loạt (`_openBulkRoleDialog`) hoặc khóa/mở khóa hàng loạt (`_openBulkLockDialog`), bắt buộc lưu lý do vào `audit_logs`.

#### 9.3.2. Hồ sơ Khách hàng 360° (`AdminCustomer360Dialog`)

Khi Admin bấm xem chi tiết một người dùng, hộp thoại `AdminCustomer360Dialog` tổng hợp toàn diện dữ liệu hành vi mua sắm từ `AdminUserOrderStats`:

1. **Định danh & Cảnh báo rủi ro:** Hiển thị Avatar chữ cái đầu, nhãn hạng thành viên hiện tại (`CustomerTier`), Email, SĐT, UID và tự động gắn cờ cảnh báo đỏ **`⚠ Tỉ lệ huỷ cao`** nếu khách có `totalOrders >= 2` và `cancelRate >= 40%`.
2. **4 KPI hành vi mua sắm:** *Tổng chi tiêu hợp lệ* (loại trừ đơn huỷ và đơn hoàn tiền), *AOV (Giá trị trung bình/đơn)*, *Tổng đơn hàng (Xong / Huỷ)* và *Tỷ lệ hoàn thành*.
3. **Tiến độ hạng thành viên & Ghi đè VIP đặc cách (`_TierOverrideCard`):**
   - Hiển thị thanh tiến độ thăng hạng (`bracketProgress`) và quyền lợi đang hưởng (`benefitSummary`).
   - Cho phép Admin nhập lý do và bấm chọn chip **Ghi đè Hạng** (`Tự động theo chi tiêu`, `🥈 Hạng Bạc`, `👑 Hạng Vàng`, `💎 VIP Kim Cương`). Thao tác gọi `updateUserTierOverride()` cập nhật trường `tier_override` trên `users/{uid}` (hoặc `FieldValue.delete()` nếu đặt lại tự động) và ghi nhận `user.tier_override` vào `audit_logs`.
4. **Sổ địa chỉ & Lịch sử giao dịch:** Tải trực tiếp danh sách địa chỉ đã lưu (`userAddressesProvider(user.uid)`), hiển thị tối đa 30 đơn hàng gần nhất kèm nhãn `VAT`, phương thức thanh toán và trạng thái.
5. **Thẻ Dấu vết Kiểm toán (`_AuditTraceCard`):** Tóm tắt phân quyền RBAC, cơ chế tính hạng (Tự động vs Ghi đè đặc cách) và giao dịch gần nhất của tài khoản.

---

### 9.4. Quản lý Danh mục, Chi nhánh, Nội dung CMS & Hoá đơn VAT

#### 9.4.1. Quản lý Danh mục & Sản phẩm trong Danh mục (`admin_categories_screen.dart`, `category_products_dialog.dart` — UC-21)

- **Quản trị cây danh mục (`AdminCategoriesScreen`):**
  - Thống kê 4 KPI: *Tổng danh mục*, *Đang hiển thị*, *Đang tạm ẩn*, và *Giá trị tồn kho* (tính theo `stockAvailable × price`).
  - Tìm kiếm theo tên/slug/ID, lọc theo trạng thái (`all`, `active`, `hidden`, `out_of_stock`, `empty`), sắp xếp theo `sort_order`, xuất bảng CSV thống kê 11 cột.
  - Hộp thoại Tạo/Sửa danh mục (`_openCategoryEditorDialog`): nhập tên (tối đa 60 ký tự), slug (tự sinh qua `_slugifyCategory` nếu bỏ trống), thứ tự hiển thị (`sort_order`), chọn nhanh 1 trong 13 biểu tượng Emoji gợi ý, mô tả, công tắc `is_active` ẩn/hiện trên Storefront và lý do kiểm toán (`category.create` / `category.update`).
  - **Cơ chế bảo vệ toàn vẹn dữ liệu khi xoá (`_openMigrateDeleteDialog` & `migrateProductsAndDeleteCategory`):** Nếu danh mục đang chứa sản phẩm (`totalProducts > 0`), hệ thống **nghiêm cấm xoá trực tiếp**, bắt buộc Admin chọn một danh mục đích khác để di chuyển toàn bộ sản phẩm theo lô (`runChunkedBatches`) trước khi xoá danh mục cũ (ghi `category.migrate` hoặc `category.delete`).
- **Trình quản lý sản phẩm theo danh mục (`CategoryProductsManagerDialog`):**
  - Mở hộp thoại chuyên sâu (tối đa `1220×840`) hiển thị toàn bộ SKU thuộc danh mục đang chọn, phân trang `15 sản phẩm/trang`.
  - Lọc theo trạng thái (`all`, `available`, `hidden`, `outOfStock`, `lowStock`), sắp xếp 5 kiểu (`Tên A→Z`, `Giá thấp→cao`, `Giá cao→thấp`, `Tồn kho ít nhất`, `Bán chạy nhất`), xuất Excel CSV.
  - Hỗ trợ thao tác đơn lẻ và hàng loạt: bật/tắt kinh doanh (`batchToggleAvailability`), **Cập nhật giá nhanh / Đồng giá hàng loạt** (`quickUpdateProductPrice` → audit `product.price_update`), **Chuyển sản phẩm sang danh mục khác** (`moveSelectedProductsCategory` → audit `product.category_change`), và **Xoá an toàn sản phẩm** (tự động chặn xoá nếu `stockReserved > 0` — sản phẩm đang bị giữ chỗ trong đơn chưa hoàn tất).

#### 9.4.2. Quản lý Cửa hàng & Chi nhánh Hub (`admin_stores_screen.dart` — UC-23)

- Quản trị mạng lưới chi nhánh (`stores` collection) qua 4 KPI (*Tổng cửa hàng*, *Đang hoạt động*, *Tạm dừng*, *Thùng rác*) và bộ lọc tìm kiếm theo tên, mã Hub (`code`), địa chỉ, tên quản lý.
- Hỗ trợ tạo/sửa chi nhánh (`saveStore` → `store.create`/`store.update`), **Xoá mềm vào thùng rác** (`deleteStore` đặt `is_deleted: true, is_active: false` kèm lý do audit `store.delete`), và **Khôi phục 1 chạm** (`restoreStore` → `store.restore`).
- Tích hợp nút **Khởi tạo Hub mẫu** (`seedInitialStoresIfEmpty`) nạp nhanh 3 chi nhánh chuẩn khi danh sách trống: Trụ sở chính Hà Nội (`DHH-HN01`), Chi nhánh TP. Hồ Chí Minh (`DHH-HCM01`) và Chi nhánh Đà Nẵng (`DHH-DN01`).

#### 9.4.3. Quản lý Tuyển dụng & Nội dung Chân trang CMS (`admin_content_screen.dart` — UC-25)

Màn hình CMS gồm 2 tab độc lập:
1. **Tab 1 — Tin Tuyển Dụng (`_CareersManagementSection`):**
   - CRUD bài đăng tuyển dụng trong collection `careers` (`createCareer`, `updateCareer`, `deleteCareer`), lọc theo trạng thái (`Tất cả`, `Đang tuyển`, `Tạm dừng`) và công tắc bật/tắt nhận hồ sơ tức thời (`toggleCareerStatus`).
   - Hỗ trợ **tiêu chí ứng viên hai chiều (`CareerRequirement`)**: Admin có thể bấm trực tiếp vào từng chip yêu cầu để chuyển đổi giữa màu xanh **`✓ Được làm / Nên có`** (`isPositive = true`) và màu đỏ **`✗ Không nên có / Tránh`** (lưu tiền tố `[x] `), đồng thời hỗ trợ dán nhanh nhiều dòng (`_importBulkPaste`).
2. **Tab 2 — Giới thiệu & Chân trang Footer (`_StoreContentSection`):**
   - Biên tập tên cửa hàng, hotline, địa chỉ, giờ làm việc, đoạn dẫn nhập trang Giới thiệu (`/info/about`), danh sách cam kết chất lượng (mỗi dòng 1 mục), mô tả cột 1 Footer, dòng tem bảo hành (`footer_badge`), công tắc bật/tắt khung bản đồ (`show_map` + `map_note`) và dòng bản quyền (`copyright`).
   - Tích hợp khung **Live Browser Preview (`_buildLiveBrowserPreview`)** mô phỏng trình duyệt `https://dhhshop.vn/info/about` cập nhật ngay lập tức theo từng ký tự Admin nhập trước khi lưu vào `settings/store`.

#### 9.4.4. Quản lý Hoá đơn GTGT / VAT (`admin_invoices_screen.dart` — UC-22)

- Lọc tự động các đơn hàng có `invoiceInfo.required == true`, hỗ trợ lọc theo trạng thái phát hành (`Tất cả`, `Chờ xuất`, `Đã phát hành`, `Đơn đã huỷ`) kết hợp tình trạng thu tiền (`Đã thu tiền` / `Chưa thu tiền`) và tìm kiếm theo mã đơn, tên công ty, MST, số hoá đơn, email.
- **Tự động tách thuế GTGT 10%:** Mỗi đơn hàng và KPI tổng hợp tự động tính `Thuế GTGT 10% = (subtotal / 11).round()` và `Giá trị trước thuế = subtotal - vatTax`.
- **Tiện ích nghiệp vụ kế toán:**
  - Các nút sao chép 1 chạm (`_copyPill`) cho **Mã số thuế (MST)**, **Email nhận HĐ** và **Địa chỉ ĐKKD**.
  - **Xác nhận đã xuất hoá đơn (`_openMarkIssuedDialog`):** Gợi ý sẵn số hoá đơn (`HD-<mã đơn>`), gọi `markVatInvoiceIssued()` cập nhật `invoice_issued: true`, `invoice_number`, `invoice_issued_at`, `invoice_issued_by` trên đơn hàng và ghi audit `order.vat_issued`.
  - **Thu hồi trạng thái (`_openRevertIssuedDialog`):** Cho phép kế toán đặt lại trạng thái `Chờ xuất` nếu nhập nhầm số hoá đơn (`revertVatInvoiceIssued` → audit `order.vat_revert`).
  - **Xuất CSV Kế toán VAT:** Xuất bảng kê 16 cột đầy đủ phục vụ nhập phần mềm hoá đơn điện tử.

---

### 9.5. Cấu hình Hệ thống 6 phân khu (`admin_settings_screen.dart` — UC-26)

Màn hình `AdminSettingsScreen` gồm 2 tab chính (*Cấu hình Hệ thống & VietQR* và *Nhật ký Audit Log Toàn hệ thống*). Tab cấu hình tổ chức thành **6 phân khu chức năng** đồng bộ thời gian thực với Firestore `settings/*` và `delivery_zones`:

1. **Phân khu 1 — Thông tin Cửa hàng Trực tuyến (`settings/store`):**
   Cấu hình tên thương hiệu, hotline bán hàng/CSKH, địa chỉ kho/trụ sở chính, khung giờ phục vụ và **phí giao hàng chuẩn mặc định (`delivery_fee_flat`)** dùng khi địa chỉ khách không nằm trong bảng vùng giao hàng. Kèm banner điều hướng nhanh sang trang CMS (`/admin/content`).
2. **Phân khu 2 — Cổng thanh toán VietQR EMVCo & SePAY (`settings/store`):**
   Cấu hình Mã BIN ngân hàng 6 số (VD: `970422` MB Bank, `970436` Vietcombank), Số tài khoản nhận tiền, Tên chủ tài khoản (tự động viết hoa không dấu) và trường **SePAY API Token** có nút ẩn/hiện (`_obscureSepay`) để tự động đối soát giao dịch chuyển khoản. Hiển thị badge trạng thái **`EMVCo Ready`** khi đủ thông tin tạo QR.
3. **Phân khu 3 — Quy tắc Vận hành, Thanh toán & Tồn kho (`settings/operations`):**
   Quản lý các tham số vận hành cốt lõi:
   - Ngưỡng cảnh báo sắp hết kho (`low_stock_threshold`, mặc định `5 SP`).
   - Thuế suất GTGT (`vat_rate_percent`, mặc định `10%`).
   - Thời gian tự động huỷ đơn chưa thanh toán (`auto_cancel_unpaid_hours`, mặc định `24 giờ`).
   - Số lượng tối đa cho mỗi sản phẩm trong giỏ hàng (`max_cart_quantity_per_item`, mặc định `10 cái`).
   - 3 công tắc `FilterChip`: **Cho phép thanh toán COD** (`allow_cod`), **Cho phép Chuyển khoản VietQR** (`allow_bank_transfer`), và **Bật yêu cầu Hoá đơn VAT** (`enable_vat_invoice`).
4. **Phân khu 4 — Bảng phí vận chuyển theo Khu vực (`delivery_zones`):**
   - **Bộ chọn 63 Tỉnh/Thành phố (`showVnProvincePicker`):** Chọn chuẩn hoá tên tỉnh/thành phố Việt Nam, tránh sai chính tả khi so khớp lúc Checkout.
   - **Bộ chọn Phạm vi / Quận Huyện (`showVnDistrictPicker`):** Hỗ trợ chọn quận/huyện cụ thể hoặc 3 tuỳ chọn phạm vi chuẩn tích hợp sẵn (`extraOptions`): **Nội thành (tất cả quận trung tâm)**, **Ngoại thành (các huyện/thị xã)**, và **Toàn Tỉnh / Thành phố**.
   - **Nhập phí & Nút gán nhanh `Free 0₫`:** Ô nhập phí tự động định dạng dấu chấm hàng nghìn (`ThousandsSeparatorInputFormatter`), có nút **`Free 0₫`** đặt nhanh phí miễn phí. DocID được tự động tạo không dấu theo quy tắc `<slug_city>_<slug_district>` (`_slugifyZonePart`).
   - **Trình nạp nhanh `Nạp bộ khu vực chuẩn` (`seedDefaultDeliveryZones`):** Chỉ với 1 lượt xác nhận, hệ thống ghi nguyên tử **14 cấu hình vùng giao hàng chuẩn**:
     - *Nội thành 3 đô thị lớn (Free Ship `0₫`):* Hà Nội, TP. Hồ Chí Minh, Đà Nẵng.
     - *Ngoại thành 3 đô thị lớn (`15.000₫`):* Hà Nội, TP. Hồ Chí Minh, Đà Nẵng.
     - *Hải Phòng & Cần Thơ:* Nội thành `15.000₫`, Ngoại thành `25.000₫`.
     - *4 Tỉnh công nghiệp lân cận (Toàn tỉnh `20.000₫`):* Bắc Ninh, Hưng Yên, Bình Dương, Đồng Nai.
     - Đồng thời xoá bản ghi cũ `ha_noi_toan` để tránh chồng chéo và đặt phí liên tỉnh mặc định `delivery_fee_flat = 35.000₫`.
5. **Phân khu 5 — Cấu hình Trợ lý Mua sắm AI (`settings/chatbot`):**
   - Công tắc bật/tắt toàn cục (`enabled`), ô nhập **Google Gemini API Key** (có nút ẩn/hiện), tên **Model LLM** (mặc định `gemini-3.5-flash-lite`), số lượng sản phẩm truy xuất **RAG Top-K** (`1–20`, mặc định `5`), thanh trượt **Temperature** (`0.0–2.0`, mặc định `0.7`), lời chào mặc định (`welcome_message`), danh sách câu hỏi gợi ý nhanh (`suggestions`, mỗi dòng 1 câu) và **System Prompt bổ sung** (`system_prompt`).
6. **Phân khu 6 — Chiến dịch Voucher & Mã giảm giá (`settings/vouchers`):**
   - Công tắc bật/tắt hệ thống Voucher, nút **Thêm mã Voucher** mở dialog CRUD (`code` tự in hoa, `title`, `subtitle`, `discount_amount`, `min_order_amount`, `badge`), công tắc bật/tắt riêng từng mã, nút gắn sao **`★ Mặc định`** (`default_voucher_code`) và xoá mã. Hệ thống cung cấp sẵn 4 mã mặc định: `DHHFLASH2026` (giảm 100k, đơn 0₫), `DHHTECH250K` (giảm 250k, đơn 10Tr), `DHHPRO500K` (giảm 500k, đơn 25Tr), và `DHHVIP1TR` (giảm 1Tr, đơn 50Tr).

---

### 9.6. Nhật ký Kiểm toán (Audit Logs) & Can thiệp Ngoại lệ (Break-Glass)

#### 9.6.1. Nhật ký Kiểm toán bất biến (`admin_audit_logs_screen.dart`)

Màn hình `AdminAuditLogsScreen` (và widget dùng chung `AdminAuditLogPanel`) theo dõi luồng `audit_logs` giới hạn 200 bản ghi gần nhất:

- **Cơ chế bất biến:** Banner **`Immutable / Append-only`** khẳng định cam kết từ Firestore Security Rules (`allow update, delete: if false`): không ai, kể cả Super Admin, có thể sửa hoặc xoá bản ghi đã phát sinh.
- **Thống kê & Lọc tra cứu:** 4 thẻ thống kê (*Tổng nhật ký*, *Can thiệp Break-Glass*, *Phân quyền & Tài khoản*, *Cấu hình & Chi nhánh*), ô tìm kiếm toàn văn (action, targetId, targetType, reason, details, email, uid), 8 chip lọc nhóm hành động (`Tất cả`, `Break-Glass`, `Users & RBAC`, `Cửa hàng`, `Cấu hình & VietQR`, `Kho hàng`, `Danh mục`, `VAT & Đơn hàng`), nút đảo chiều sắp xếp (Mới nhất / Cũ nhất) và xuất **CSV Audit Logs**.
- **Trình xem chi tiết đối chiếu thay đổi (`_showDetailDialog`):** Khi bấm `Chi tiết →` trên bất kỳ dòng nhật ký nào, hộp thoại hiển thị đầy đủ 7 trường dữ liệu kiểm toán: *Mã bản ghi (ID — có nút sao chép)*, *Hành động (Action)*, *Đối tượng (`[TARGET_TYPE] targetId`)*, *Người thực hiện (`email + UID`)*, *Thời điểm*, *Lý do bắt buộc*, và *Chi tiết tác động* (thể hiện rõ giá trị trước → sau của thay đổi, ví dụ: `Cưỡng chế giá "iPhone 16 Pro": 28990000 đ -> 27990000 đ` hoặc `Chuyển vai trò ...: CUSTOMER -> SELLER`).

#### 9.6.2. Màn hình Can thiệp Khẩn cấp Break-Glass (`admin_break_glass_screen.dart` — UC-24)

Màn hình `AdminBreakGlassScreen` được thiết kế với cảnh báo đỏ **`DEFCON-1`** (*ISO-27001 • Firestore Rules v2.4*) dành riêng cho các sự cố vận hành bất khả kháng. Mọi tab đều dùng bố cục 2 cột (`_BreakGlassSplitPane`): cột trái tìm & chọn đối tượng, cột phải hiển thị **khối so sánh Trước → Sau (`_ComparisonPair`)** theo thời gian thực, ô nhập giá trị mới và **ô Lý do bắt buộc** (chặn thực thi nếu bỏ trống):

1. **Tab 1 — Cưỡng chế Giá Sản phẩm (`overrideProductPrice`):**
   Cập nhật trực tiếp `products/{id}.price`, ghi nhật ký `break_glass.product_price` kèm giá cũ → giá mới.
2. **Tab 2 — Cưỡng chế Tồn kho (`overrideInventoryStock`):**
   Điều chỉnh số tồn khả dụng trong `inventory/{productId}` đồng thời **bảo toàn nghiêm ngặt bất biến hiệu của `firestore.rules`** ($\Delta\text{available} = \Delta\text{on\_hand} - \Delta\text{reserved}$ và $\text{stock\_reserved} \le \text{stock\_on\_hand}$). Khi độ lệch `delta != 0`, hệ thống tự động ghi thêm chứng từ `stock_movements` loại `adjustment` mang tiền tố `[Break-Glass §6.1]` và ghi audit `break_glass.inventory_stock`.
3. **Tab 3 — Can thiệp Trạng thái Đơn hàng (`overrideOrderStatus`):**
   Cho phép chuyển đơn hàng sang bất kỳ trạng thái nào trong `OrderStatus`, ghi nhận vào `orders/{id}/history` và `audit_logs` (`break_glass.order_override`). Đặc biệt, nếu Admin cưỡng chế chuyển sang `canceled` đối với một đơn đã từng được duyệt/trừ kho (`oldStatus != pending && oldStatus != canceled`), hệ thống tự động đọc danh sách món (`fetchOrderQtyByProduct`), **hoàn trả tồn kho** (`stock_on_hand += qty`, `stock_available += qty`) và ghi `stock_movements` loại `return` trong cùng một `WriteBatch`.
4. **Lịch sử Break-Glass trực tiếp:** Cuối màn hình tích hợp khu vực `_BreakGlassAuditTrailSection` tự động lọc 20 bản ghi `break_glass.*` mới nhất để quản trị viên đối soát ngay sau khi thao tác.

---

## CHƯƠNG 10: TRỢ LÝ AI CHATBOT TƯ VẤN & KIẾN TRÚC RAG

Phân hệ Trợ lý Mua sắm AI (`lib/features/chat/*` và `lib/features/shell/chat_fab.dart` — UC-09) được tích hợp xuyên suốt trên toàn bộ Storefront của **DHHShop** cho cả khách vãng lai lẫn khách đã đăng nhập. Hệ thống áp dụng kiến trúc **RAG (Retrieval-Augmented Generation)** kết hợp **Google Gemini REST API**, cơ chế **Multi-Model Failover** và **Local RAG Fallback** nhằm đảm bảo tư vấn chính xác theo giá bán và tồn kho thật theo thời gian thực.

### 10.1. Giao diện Đa nền tảng: `ChatFab` → `ChatPanel` / `ChatScreen`

- **Nút kích hoạt nổi (`ChatFab` — `lib/features/shell/chat_fab.dart`):**
  - Hiển thị dưới dạng nút tròn `48×48` màu cam (`AppColors.flame`) kèm chấm trạng thái xanh trực tuyến ở góc phải dưới mọi màn hình khách hàng.
  - Tự động đẩy lên cách đáy `76px` (`hasBottomStickyBar`) trên Mobile khi người dùng đang ở các trang có thanh hành động dính đáy (`/product/*`, `/cart`, `/checkout`) để không che khuất nút Mua hàng/Thanh toán.
  - **Hành vi thích ứng theo màn hình:** Trên Desktop (`width >= 900px`), bấm nút sẽ bật/tắt khung chat nổi (`chatPanelOpenProvider.toggle()`). Trên Mobile (`< 900px`), bấm nút sẽ điều hướng toàn trang sang `/chat` (`ChatScreen`).
- **Khung hội thoại dùng chung (`ChatPanel` — `lib/features/chat/chat_panel.dart` & `ChatScreen` — `lib/features/chat/chat_screen.dart`):**
  - **Quản lý trạng thái (`ChatController` — `chat_controller.dart`):** Dùng Riverpod `Notifier<ChatState>` quản lý danh sách `ChatMessage` và cờ `isSending`, tách biệt hoàn toàn với tầng LLM thông qua interface trừu tượng `ChatService` (`chatServiceProvider` tiêm `GeminiChatService`).
  - **Header & Thanh ngữ cảnh (`_contextStrip`):** Hiển thị nhãn `ENTERPRISE AI`, nút tạo đoạn chat mới (`reset()`), nút `Gặp tư vấn viên` (`/info/contact`), đồng thời hiển thị tên khách hàng, **Hạng thành viên VIP (`CustomerTier`)**, mức chiết khấu hiện hưởng và tên Model AI đang vận hành (`settings.model`).
  - **Chip gợi ý câu hỏi nhanh (`kChatSuggestions`):** Khi phiên chat mới bắt đầu (`messages.length == 1`), hiển thị 4 chip gợi ý bấm 1 chạm: *"Tư vấn laptop gaming dưới 25 triệu"*, *"So sánh iPhone và Samsung"*, *"Chính sách bảo hành thế nào?"*, và *"Phí giao hàng bao nhiêu?"*.
  - **Thẻ gợi ý sản phẩm nhúng ngay trong bong bóng chat (`_RecommendedProductCard`):** Hàm `_matchProducts()` đối chiếu văn bản phản hồi của AI và câu hỏi trước đó của khách với catalog thực tế (`normalizeSearch`, yêu cầu khớp từ `>= 2` token tên sản phẩm hoặc khớp nguyên tên) để tự động đính kèm tối đa 2 thẻ sản phẩm có ảnh thu nhỏ, giá bán, nút **`Xem chi tiết`** (`/product/:id`) và nút **`Thêm giỏ`** (`cartProvider.notifier.add(p.id)`).

### 10.2. Đường ống Truy xuất Tri thức RAG (`RagKnowledgeService`)

Lớp `RagKnowledgeService` (`lib/features/chat/rag_knowledge_service.dart`) thực hiện truy xuất và đóng gói ngữ cảnh trước mỗi lần gọi LLM:

1. **Truy xuất ưu tiên bộ nhớ đệm 0ms (Cache-First):**
   Đọc trực tiếp danh sách sản phẩm (`allCatalogProductsProvider`) và bản đồ tồn kho thời gian thực (`inventoryStreamProvider`) đang sẵn có trong Riverpod cache với độ trễ `0ms`. Chỉ khi cache rỗng mới gọi dự phòng `CatalogRepository.fetchAllProducts(limit: 100)` (timeout `3s`) và `inventoryStream().first` (timeout `2s`).
2. **Phân tích ý định & Lọc trần ngân sách (`_retrieveTopItems`):**
   - Lọc các sản phẩm đang mở bán (`isAvailable == true`) và chuẩn hóa câu hỏi sang chữ thường không dấu (`normalizeSearch`).
   - **Bóc tách trần ngân sách bằng Regex:** Nhận diện mẫu `duoi\s+(\d+(?:[.,]\d+)?)\s*(?:trieu|tr|m)?` (VD: *"dưới 25 triệu"*, *"duoi 15tr"*), quy đổi sang VNĐ và lọc trước nhóm sản phẩm có `price <= maxVnd`.
   - **Nhận diện ý định sắp xếp:** Tự động phát hiện các từ khóa tìm máy đắt nhất (`dat nhat`, `cao cap nhat`), rẻ nhất (`re nhat`, `tiet kiem`) hoặc bán chạy (`ban chay`, `noi bat`, `hot nhat`).
3. **Chấm điểm xếp hạng Top-K (Weighted Keyword Scoring):**
   Loại bỏ các từ dừng tiếng Việt phổ biến (`_stopWords` như `sp`, `san`, `pham`, `shop`, `tu`, `van`, `bao`, `nhieu`...) rồi tính điểm khớp cho từng sản phẩm:
   - Khớp **Tên sản phẩm**: `+10.0` điểm / từ khóa.
   - Khớp **Mã SKU**: `+8.0` điểm / từ khóa.
   - Khớp **Danh mục (`categoryId`)**: `+6.0` điểm / từ khóa.
   - Khớp **Mô tả (`description`)**: `+2.0` điểm / từ khóa.
   - Ưu tiên **Đang còn tồn kho (`stockAvailable > 0`)**: `+1.5` điểm.
   - Chọn ra `topK` sản phẩm điểm cao nhất (mặc định `5`, điều chỉnh nóng bởi Admin qua `settings/chatbot.rag_top_k`).
4. **Đóng gói `[NGỮ CẢNH NỘI BỘ]`:**
   Gộp thông tin cửa hàng thực tế từ `settings/store` (tên, hotline, địa chỉ, giờ mở cửa), chính sách chuẩn (hàng chính hãng VAT, bảo hành 12–24 tháng, đổi 1-1 trong 7 ngày, giao hỏa tốc 24h Hà Nội / 2–3 ngày toàn quốc, COD & VietQR) cùng danh sách Top-K sản phẩm kèm **SKU, Nhóm, Giá bán VNĐ và Tình trạng kho (`Còn X` / `Tạm hết`)**.

### 10.3. Tích hợp Google Gemini API, Chống ảo giác & Cơ chế Dự phòng

Lớp `GeminiChatService` (`lib/features/chat/gemini_chat_service.dart`) điều phối vòng đời một yêu cầu tư vấn:

- **Kiểm tra trạng thái bảo trì & API Key:** Nếu `settings.enabled == false`, trả lời ngay thông báo bảo trì kèm số Hotline cửa hàng mà không tốn quota API. API Key được ưu tiên đọc từ cấu hình nóng `settings/chatbot.api_key`, nếu trống sẽ lấy từ biến biên dịch `--dart-define=GEMINI_API_KEY`.
- **Prompt Chống ảo giác & Rào chắn chủ đề (`RagKnowledgeService.buildSystemPrompt`):**
  - Định danh nhân viên tư vấn DHHShop (xưng *"em"* hoặc *"DHHShop"*, gọi khách *"anh/chị"*).
  - Yêu cầu **trả lời thẳng vào câu hỏi ngay câu đầu tiên**, tự nhiên như nhân viên thật; **cấm tuyệt đối** các câu máy móc như *"dựa trên dữ liệu kho hàng"*, *"dựa vào thông tin được cung cấp"*, *"theo ngữ cảnh"*.
  - **Chống ảo giác (Anti-Hallucination):** Bắt buộc chỉ tư vấn sản phẩm, giá và tồn kho có trong `[NGỮ CẢNH NỘI BỘ]`, nghiêm cấm tự bịa tên model hoặc giá bán không có thật.
  - **Rào chắn chủ đề (Domain Guardrails):** Chỉ giải đáp về thiết bị công nghệ, cấu hình, báo giá và chính sách mua hàng tại DHHShop; lịch sự từ chối các câu hỏi ngoài lề (thời tiết, giá xăng, chính trị, nấu ăn, giải toán...).
  - Tự động nối thêm `CHỈ DẪN BỔ SUNG` nếu Admin cấu hình `system_prompt` trong `settings/chatbot`.
- **Gọi REST API tối ưu tốc độ & Tương thích CORS Web:**
  - Gửi `POST https://generativelanguage.googleapis.com/v1beta/models/{cleanModel}:generateContent?key={apiKey}` với duy nhất header `Content-Type: application/json` (tránh trình duyệt Web bị treo ở bước CORS preflight `OPTIONS`), timeout `18 giây`.
  - Tham số `generationConfig`: `temperature` (clamp `0.0–1.0`), `maxOutputTokens: 1024`, và cấu hình `thinkingConfig` (`thinkingLevel: 'MINIMAL'` cho dòng `flash-lite`; `'LOW'` cho các dòng `3.8/3.7/3.6/2.5`) để giảm độ trễ phản hồi.
- **Multi-Model Failover & Local RAG Fallback:**
  - Khi gọi API gặp lỗi có thể thử lại (`404`, `429 Rate Limit`, `503 Overloaded`, `TimeoutException`, model deprecated), hệ thống tự động xoay vòng tối đa 3 model ứng viên theo thứ tự: `gemini-3.5-flash-lite` → model Admin cấu hình → `gemini-3.8-flash` → `gemini-3.1-flash-lite`.
  - Nếu toàn bộ model Gemini đều gián đoạn hoặc quá tải, hệ thống kích hoạt `RagKnowledgeService.buildLocalFallbackReply()` để tạo câu trả lời tức thời theo luật từ chính sách chuẩn hoặc liệt kê tối đa 4 sản phẩm thật khớp nhất từ `RagResult`, đảm bảo khách hàng không bao giờ gặp màn hình chết.

### 10.4. Sơ đồ tuần tự luồng xử lý Trợ lý AI & RAG

```mermaid
sequenceDiagram
    actor User as Khách hàng
    participant Fab as ChatFab / ChatPanel
    participant Ctrl as ChatController
    participant Svc as GeminiChatService
    participant Cfg as Firestore settings/chatbot & store
    participant Rag as RagKnowledgeService
    participant Cache as Riverpod Cache / Firestore
    participant API as Google Gemini REST API

    User->>Fab: Nhập câu hỏi hoặc bấm Quick-Reply Chip
    Fab->>Ctrl: send(query)
    Ctrl->>Ctrl: Thêm ChatMessage(user), bật isSending = true
    Ctrl->>Svc: reply(history)
    Svc->>Cfg: Đọc ChatbotSettings & StoreSettings

    alt Chatbot tạm tắt (enabled == false)
        Svc-->>Ctrl: Trả thông báo bảo trì + Hotline cửa hàng
    else Thiếu GEMINI_API_KEY
        Svc-->>Ctrl: Trả thông báo hướng dẫn cấu hình API Key
    else Đủ điều kiện xử lý
        Svc->>Rag: buildRagResult(query, cachedProducts, cachedStocks, topK)
        Rag->>Cache: Lấy danh sách SP & tồn kho realtime (ưu tiên cache 0ms)
        Rag->>Rag: Lọc trần ngân sách + Chấm điểm từ khoá -> Top-K sản phẩm
        Rag-->>Svc: RagResult (contextText, matchedItems, hotline)
        Svc->>Svc: Dựng systemInstruction (Guardrails) + [NGỮ CẢNH NỘI BỘ] + lịch sử sạch

        loop Multi-Model Failover (tối đa 3 model ứng viên)
            Svc->>API: POST /v1beta/models/{model}:generateContent (timeout 18s)
            alt HTTP 200 OK
                API-->>Svc: Văn bản tư vấn chuẩn hoá
            else HTTP 404 / 429 / 503 / Timeout
                Svc->>Svc: Chuyển sang model dự phòng tiếp theo
            end
        end

        opt Toàn bộ model Gemini thất bại
            Svc->>Rag: buildLocalFallbackReply(query, ragResult)
            Rag-->>Svc: Phản hồi dự phòng từ chính sách & dữ liệu kho thật
        end
        Svc-->>Ctrl: Chuỗi phản hồi cuối cùng
    end

    Ctrl->>Ctrl: Thêm ChatMessage(bot), tắt isSending = false
    Ctrl-->>Fab: Cập nhật UI + tự động gắn thẻ _RecommendedProductCard
```

---

## CHƯƠNG 11: CI/CD TỰ ĐỘNG HÓA THEO TAG, TRIỂN KHAI FIREBASE & NĂNG LỰC CHỊU TẢI

Quy trình DevOps của **DHHShop** được thiết kế theo mô hình **Tag-driven CI/CD** kết hợp nguyên tắc **"Build Once, Deploy Many"** trên GitHub Actions (`.github/workflows/ci.yml`, `.github/workflows/cd.yml`) và tập lệnh triển khai thống nhất (`scripts/deploy.sh`), giúp tối ưu hạn mức phút chạy CI, tách biệt an toàn môi trường **Staging** và **Production**, đồng thời triệt tiêu lỗi lưu đệm cũ (cache) của trình duyệt Web.

### 11.1. Đường ống DevSecOps (`[Sonar SAST] → CI → Staging → [OWASP ZAP DAST] → CD`)

Quy trình DevOps của **DHHShop** kết hợp cơ chế **Tag-driven CI/CD** (`stag_*`, `prod_*`, `v*`, `*-rc*`) với **2 lớp kiểm tra bảo mật & chất lượng mã nguồn chủ động (`workflow_dispatch`)** có thể kích hoạt trực tiếp trong `.github/workflows/ci.yml` hoặc chạy lẻ độc lập qua `.github/workflows/sonar.yml` và `.github/workflows/zap.yml`:

```text
[Stage 1: sonar (Manual ▶)] ─ ─► [Stage 2: rules ✅ + client ✅] ──► [Stage 3: deploy-staging ✅] ─ ─► [Stage 4: zap (Manual ▶)] ──► [CD: Production + APK 🚀]
```

1. **Stage 1 — `sonar` (SAST & Độ phủ mã nguồn — Manual Non-blocking `workflow_dispatch`):**
   - Chạy `flutter analyze` và `flutter test --coverage` để sinh báo cáo `coverage/lcov.info` (cấu hình trong `sonar-project.properties`).
   - Nếu cấu hình `SONAR_TOKEN` trong GitHub Secrets, tự động đẩy kết quả phân tích tĩnh và độ phủ lên **SonarCloud / SonarQube** qua `SonarSource/sonarqube-scan-action@v5`; luôn lưu artifact `sonar-coverage-report` trong 30 ngày.
   - Khi đẩy Git Tag thông thường (`stag_*`, `prod_*`), bước này tự động bỏ qua (`skipped`) để **không chặn** luồng CI/CD.
2. **Stage 2A — `rules` (Security Rules trên Firestore Emulator):**
   - Chạy trên `ubuntu-latest` với **Node.js 20**, **Java 21 (Temurin)** (bắt buộc cho `firebase-tools 15.x`) và bộ nhớ đệm JAR emulator (`~/.cache/firebase/emulators`).
   - Thực thi lệnh `npm run test:rules:emulator` (sử dụng `firebase emulators:exec` để tự động khởi chạy và dừng sạch cổng Emulator), kiểm chứng toàn bộ 41 ca quy tắc phân quyền RBAC, bất biến tồn kho và bất biến `audit_logs`.
   - Nếu kiểm thử thất bại, tự động tải tệp `firestore-debug.log` lên GitHub Artifacts để phục vụ truy vết.
3. **Stage 2B — `client` (Flutter Analyze, Unit/Widget/Integration Test & Web Build):**
   - Cài đặt Flutter `3.47.5` (kênh `stable`, bật cache), chạy lần lượt:
     - `flutter pub get` & `flutter analyze` (kiểm tra phân tích tĩnh toàn dự án).
     - `flutter test` (chạy toàn bộ bộ kiểm thử tự động 279 ca trong 34 bộ test Dart).
     - `Integration Test — AI Chatbox & RAG`: chạy riêng `test/ai_chatbox_integration_test.dart` và `test/chat_panel_test.dart` nhằm bảo đảm luồng RAG/Failover luôn xanh trước khi phát hành.
   - **Biên dịch Web chống dính cache (`--pwa-strategy=none`):**
     ```bash
     flutter build web --release --pwa-strategy=none \
       --dart-define=GEMINI_API_KEY="${{ secrets.GEMINI_API_KEY || vars.GEMINI_API_KEY }}" \
       --dart-define=SEPAY_API_KEY="${{ secrets.SEPAY_API_KEY || vars.SEPAY_API_KEY }}" \
       --dart-define=SEPAY_PROXY_URL="${{ secrets.SEPAY_PROXY_URL || vars.SEPAY_PROXY_URL }}"
     ```
     Cờ `--pwa-strategy=none` tắt hoàn toàn Service Worker mặc định của Flutter Web (kết hợp header chống cache và 4 OWASP Security Headers `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`, `Permissions-Policy` trong `firebase.json`).
   - Đóng gói thư mục `build/web` thành artifact **`web-build`** (lưu trữ `14 ngày`) để các bước CD tái sử dụng nguyên bản.
4. **Stage 3 — `deploy-staging` (Tự động triển khai Staging):**
   - Chạy sau khi `rules` và `client` đạt `success` (khi đẩy tag `stag_*` / `*-rc*`, hoặc khi bấm tay `deploy_staging: true`).
   - Tải lại đúng artifact `web-build` từ Stage 2 và gọi `scripts/deploy.sh` với `SERVICE=dhhshop`, `ENV=stg`, `FIREBASE_PROJECT=hddshop-bea07` để đẩy lên **Firebase Hosting Preview Channel (`staging`)** có thời hạn 7 ngày.
5. **Stage 4 — `zap` (DAST — OWASP ZAP Full Active Scan — Manual Non-blocking `workflow_dispatch`):**
   - Đặt **sau `deploy-staging`** (và trước khi đẩy Production `cd.yml`) để quét trực tiếp vào ứng dụng Web đang chạy trên URL mới nhất bằng `zaproxy/action-full-scan@v0.10.0` (kèm `.zap/rules.tsv`), xuất bộ báo cáo `zap-full-scan-report` (HTML/MD/JSON).
   - Ngoài ra, có thể bấm chạy lẻ **OWASP ZAP Full Active Scan** (`.github/workflows/zap.yml`) hoặc **Sonar** (`.github/workflows/sonar.yml`) song song bất cứ lúc nào mà không cần chạy lại `build`.

### 11.2. Đường ống CD Production thủ công, Script triển khai & SePAY Proxy

#### 11.2.1. Triển khai Production & Build Android APK (`.github/workflows/cd.yml`)

Workflow `CD` kích hoạt chủ động qua `workflow_dispatch` (nhập `image_tag` và chọn `env`: `prod` hoặc `stg`) với `concurrency` (`group: cd-manual`, `cancel-in-progress: false`) để tránh hai lệnh deploy đè lên nhau:

1. **Job `deploy` (Deploy Firebase CD):**
   - **Kiểm tra quy ước Tag theo môi trường:** Chặn ngay từ bước đầu nếu môi trường `prod` không dùng tag `prod_*` / `v*`, hoặc môi trường `stg` không dùng tag `stag_*` / `*-rc*`.
   - **Tái sử dụng Artifact CI (`fetch_ci`):** Dùng GitHub CLI (`gh run list --workflow=ci.yml --branch <tag> --status success` và `gh run download`) tải đúng gói `web-build` đã vượt qua kiểm thử ở CI. Chỉ khi chưa tìm thấy artifact CI mới chạy bước fallback kiểm thử & build web ngay tại tag đó.
   - Gọi `scripts/deploy.sh` đẩy lên **Firebase Hosting Live (`hddshop-bea07`)**.
2. **Job `build-android` (Đóng gói Android APK Production):**
   - Chạy nối tiếp (`needs: deploy`) chỉ khi `deploy_env == 'prod'`.
   - Checkout đúng tag phát hành, thiết lập Java 21 + Flutter `3.47.5`, chạy `flutter build apk --release` kèm các biến `--dart-define` và tải tệp `build/app/outputs/flutter-apk/app-release.apk` lên artifact **`dhhshop-android-apk-<image_tag>`** (lưu trữ `30 ngày`).

#### 11.2.2. Tập lệnh triển khai thống nhất (`scripts/deploy.sh`)

Script Bash (`set -euo pipefail`) dùng chung cho cả Staging và Production:
- Kiểm tra đủ 4 biến bắt buộc (`SERVICE`, `ENV`, `IMAGE_TAG`, `FIREBASE_PROJECT`), secret `FIREBASE_SERVICE_ACCOUNT` và sự tồn tại của thư mục `build/web`.
- **Nạp xác thực an toàn không để lộ khóa trong repo:** Ghi JSON Service Account vào tệp tạm tạo bởi `mktemp`, gán vào `GOOGLE_APPLICATION_CREDENTIALS` và đăng ký `trap 'rm -f "${SA_FILE}"' EXIT` để luôn tự hủy tệp khóa ngay khi script kết thúc.
- Rẽ nhánh lệnh Firebase CLI:
  - `ENV=stg`: `firebase hosting:channel:deploy staging --expires 7d --project "$FIREBASE_PROJECT"`.
  - `ENV=prod`: `firebase deploy --only hosting --project "$FIREBASE_PROJECT" --message "Release $SERVICE @ $IMAGE_TAG"`.

#### 11.2.3. Dịch vụ Proxy CORS cho đối soát SePAY trên Web (`scripts/sepay_proxy.mjs`)

Do trình duyệt Web áp dụng chính sách CORS khi gọi trực tiếp tới `https://userapi.sepay.vn/v2/transactions`, hệ thống cung cấp dịch vụ trung gian siêu nhẹ viết bằng Node.js thuần (không cần cài thư viện ngoài, mặc định chạy cổng `8787`):
- Thiết lập đầy đủ các header CORS (`Access-Control-Allow-Origin: *`, `Access-Control-Allow-Methods: GET, OPTIONS`, `Access-Control-Allow-Headers: Authorization, Content-Type`, `Access-Control-Max-Age: 86400`) và phản hồi nhanh `204` cho yêu cầu preflight `OPTIONS`.
- Chuyển tiếp yêu cầu `GET /transactions?limit=<N>` kèm `Authorization` (hoặc biến môi trường `SEPAY_API_KEY`) tới SePAY API v2 với cấu hình ép kết nối IPv4 (`family: 4`) nhằm đảm bảo ổn định mạng, trả nguyên vẹn JSON giao dịch về cho Flutter Web.

### 11.3. Kết quả Kiểm thử Chịu tải & Năng lực Hạ tầng Firebase Spark

#### 11.3.1. Kết quả đo đạc chịu tải đồng thời (10 → 30 → 50 VU)

Thực hiện kiểm thử tải trực tiếp trên môi trường Staging (`Firebase Hosting` + `Cloud Firestore`) ở 3 mức **10, 30 và 50 người dùng ảo truy cập đồng thời (VU)**:

| Thành phần kiểm thử | Số VU đồng thời | Tỷ lệ thành công | Trung bình (`avg`) | Trung vị (`p50`) | Phân vị 95 (`p95`) | Thông lượng |
|---|---:|---:|---:|---:|---:|---:|
| **Hosting `/index.html` (2.5 KB)** | 10 | 10/10 (100%) | 727 ms | 656 ms | 1.33 s | 7.1 req/s |
| | 30 | 30/30 (100%) | 760 ms | 264 ms | 3.27 s | 4.6 req/s |
| | 50 | 50/50 (100%) | **511 ms** | **339 ms** | 1.57 s | **27.6 req/s** |
| **Hosting `/main.dart.js` (4.6 MB)** | 10 | 10/10 (100%) | 2.32 s | 2.60 s | 3.75 s | 2.7 req/s |
| | 30 | 30/30 (100%) | 2.11 s | 2.27 s | 3.31 s | 8.9 req/s |
| | 50 | 50/50 (100%) | **2.37 s** | **2.48 s** | 3.84 s | **10.6 req/s** |
| **Firestore `settings/store`** | 10 | 10/10 (100%) | 922 ms | 952 ms | 957 ms | 10.4 req/s |
| | 30 | 30/30 (100%) | 375 ms | 456 ms | 725 ms | 38.4 req/s |
| | 50 | 50/50 (100%) | **274 ms** | **132 ms** | 489 ms | **95.0 req/s** |
| **Firestore `categories`** | 10 | 10/10 (100%) | 204 ms | 211 ms | 218 ms | 45.4 req/s |
| | 30 | 30/30 (100%) | 187 ms | 132 ms | 316 ms | 94.4 req/s |
| | 50 | 50/50 (100%) | **224 ms** | **127 ms** | 548 ms | **89.9 req/s** |

**Đánh giá hiệu năng:**
- Hệ thống đạt **tỷ lệ thành công 100%** (0 lỗi timeout / 5xx) trên toàn bộ các kịch bản từ 10 đến 50 người dùng đồng thời.
- Nhờ mạng phân phối CDN toàn cầu của Firebase Hosting, thời gian tải tệp biên dịch chính `/main.dart.js` (`4.6 MB`) duy trì ổn định trong khoảng **`2.11 – 2.37 giây`** dù số lượng truy cập đồng thời tăng gấp 5 lần.
- Các truy vấn Cloud Firestore đạt độ trễ trung vị **`127 – 132 ms`** với thông lượng lên tới **`89.9 – 95.0 req/s`** ở ngưỡng 50 VU đồng thời.

#### 11.3.2. Phân tích hạn mức gói Firebase Spark miễn phí & Khả năng mở rộng

Với kiến trúc Serverless trên **Firebase Spark (miễn phí)** và **Google Gemini API Free Tier**, sức chứa thực tế phụ thuộc vào hạn mức theo ngày của từng dịch vụ:

| Thành phần hạ tầng | Hạn mức gói miễn phí (Spark / Free Tier) | Chi phí ước tính mỗi lượt | Sức chứa thực tế |
|---|---|---|---|
| **Firebase Hosting** *(tải ứng dụng Web)* | **360 MB / ngày** *(~10 GB / tháng)* | `~4.6 MB` cho lần tải mới hoàn toàn (`main.dart.js`) | **~75 – 80 lượt tải mới hoàn toàn / ngày** *(cao hơn nhiều khi trình duyệt khách cũ đã cache tài nguyên tĩnh)* |
| **Cloud Firestore** *(SP, tồn kho, đơn hàng)* | **50.000 lượt đọc / ngày**<br>**20.000 lượt ghi / ngày** | `~150 – 250 lượt đọc` / phiên mua sắm (đã tối ưu cache 5 phút) | **~200 – 330 phiên mua sắm / ngày**, chịu tải tốt **50 – 100+ người dùng đồng thời** |
| **Firebase Authentication** | **50.000 MAU / tháng** | 1 tài khoản / người dùng | Đáp ứng dư dả cho quy mô vừa và nhỏ |
| **AI Chatbox** *(Google Gemini Free Tier)* | **~15 – 30 lượt hỏi / phút**<br>**~1.000 – 1.500 lượt / ngày** | 1 HTTP request / câu hỏi | Tự động xoay vòng model (**Multi-Model Failover**) và chuyển **Local RAG Fallback** khi chạm ngưỡng |

**Khả năng mở rộng thương mại (Scalability):** Ở quy mô vận hành thực tế vượt quá hạn mức miễn phí, hệ thống chỉ cần nâng cấp sang gói trả phí theo lưu lượng (**Firebase Blaze + Gemini Paid**) mà **không phải sửa đổi kiến trúc mã nguồn** — khi đó Cloud Firestore tự động mở rộng lên tới **1.000.000 kết nối đồng thời** và **10.000 lượt ghi/giây**, còn Firebase Hosting CDN cung cấp băng thông toàn cầu không giới hạn cứng.

#### 11.3.3. Phân tích 2 Giới hạn Kiến trúc & Các Giải pháp Khắc phục Đã Triển khai

Trong quá trình kiểm thử tải và rà soát bảo mật trên kiến trúc **Flutter Web + Serverless Firebase (Spark)**, nhóm phát triển đã nhận diện và trực tiếp khắc phục 2 điểm nghẽn đặc thù:

1. **Tối ưu Băng thông Tải ban đầu của Flutter Web (`main.dart.js` ~4.6 MB / 2.1 – 2.3s):**
   - **Tách gói mã nguồn theo phân hệ (`Deferred Loading` — `deferred as`):** Tại `lib/core/router.dart` kết hợp widget `DeferredRouteLoader` (`lib/core/widgets/deferred_route_loader.dart`), toàn bộ 10 màn hình **Admin (`/admin/*`)** và 5 màn hình + hệ thống dialog của **Seller (`/seller/*`)** đã được tách thành các thư viện tải lười (`.part.js`). Nhờ đó, khách hàng mua sắm trên Storefront không phải tải mã nguồn quản trị ở lần truy cập đầu tiên; các chunk `.part.js` chỉ được trình duyệt tải theo yêu cầu (`loadLibrary()`) khi nhân viên hoặc quản trị viên đăng nhập vào `/seller` hoặc `/admin`.
   - **Giao diện Khởi động Tức thì (`Branded Instant Splash < 100ms`):** Tại `web/index.html`, bổ sung lớp `#dhh-initial-loader` bằng HTML/CSS thuần siêu nhẹ (`< 2 KB`) hiển thị nhận diện thương hiệu **DHHShop — Smart Electronics** và thanh tiến trình ngay ở mốc `< 100 ms`, tự động ẩn mượt mà khi sự kiện `flutter-first-frame` kích hoạt (xóa bỏ hoàn toàn hiện tượng màn hình trắng trong 2.1 giây chờ nạp JS).
   - **Tối ưu Cache-Control với ETag Revalidation (`firebase.json`):** Giữ `no-cache, no-store, must-revalidate` cho tệp đầu mối (`index.html`, `flutter_bootstrap.js`, `version.json`) để đảm bảo nhận bản deploy mới ngay lập tức, đồng thời cấu hình `no-cache, must-revalidate` cho `/**/*.js` giúp trình duyệt dùng **ETag `304 Not Modified`** (0 KB truyền tải) khi tải lại trang trong cùng phiên bản — giảm tới ~90% lượng băng thông lặp lại trên hạn mức Spark `360 MB/ngày`.

2. **Giảm phụ thuộc vào Client-side Security & Kiểm soát Nghiệp vụ Kho Thực tế (Maker-Checker):**
   - **Giới hạn bản chất Serverless:** Do toàn bộ tầng xác thực nghiệp vụ nằm ở Client + `firestore.rules`, quy tắc cơ sở dữ liệu đảm bảo tuyệt đối bất biến toán học (`Δavailable == Δon_hand − Δreserved`) nhưng không thể tự quan sát số lượng hàng vật lý ngoài kho.
   - **Siết chặt tầng Database (`firestore.rules`):**
     - Bổ sung giới hạn biên độ thay đổi tồn kho cho tài khoản `seller` thường (**`withinSellerDeltaCap()`**: `|Δon_hand| <= 200` trong 1 thao tác; các lô nhập/điều chỉnh vượt 200 sản phẩm bắt buộc do **`isAdmin()`** thực hiện).
     - Bắt buộc trên `stock_movements`: `actor_id == request.auth.uid` (chống giả mạo định danh người lập phiếu từ client), `quantity != 0`, `reason.size() >= 3 && reason.size() <= 300`, và hoàn toàn bất biến (`allow update, delete: if false`).
   - **Cơ chế Kiểm soát Nội bộ 2 Lớp (Maker-Checker / Four-Eyes Principle):** Tại `SellerRepository` (`highDeltaAuditThreshold = 20`) và `StockMovement` (`requiresAdminReview`), mọi thao tác nhập kho có biên độ lớn (`|Δ| >= 20`) hoặc giảm kho thủ công (`Δ < 0`) đều tự động gắn cờ **`requires_admin_review: true`** để Quản trị viên hậu kiểm đối chiếu với chứng từ/biên bản kiểm kê thực tế ngoài kho.
   - **Lộ trình mở rộng thương mại (Blaze Plan):** Khi triển khai ở quy mô doanh nghiệp có gói Firebase Blaze, toàn bộ bước duyệt biến động kho lớn và đối soát Webhook ngân hàng SePay có thể dịch chuyển lên **Cloud Functions** mà vẫn giữ nguyên 100% mô hình dữ liệu Firestore hiện tại.

3. **Chống Bán vượt Tồn kho 2 Tầng (Anti-Overselling), Bảo vệ Đơn khi SePay Gián đoạn & Mã Theo vết (`traceId`):**
   - **Kiểm soát tồn kho 2 tầng (`placeOrder` + `confirmOrder`):** Tại `OrderRepository.placeOrder`, hệ thống gộp tổng số lượng theo `productId` (tính cả các biến thể cùng sản phẩm) và đọc trực tiếp `inventory/{productId}.stock_available` trước khi ghi batch — chặn ngay nếu kho không đủ. Tại `SellerRepository.confirmOrder`, hệ thống kiểm tra chặt `maxReservable >= entry.value` cho từng mặt hàng và ném `StateError` chặn duyệt đơn sang `confirmed` nếu chiếc cuối cùng vừa được đơn khác giữ chỗ trước đó.
   - **Chống Auto-Cancel oan khi SePay gián đoạn (`apiReachable`):** Bộ đếm 15 phút chỉ tự hủy đơn quá hạn khi cổng SePay đang kết nối ổn định (`apiReachable == true`) và xác nhận `totalReceived == 0`. Nếu API SePay bị lỗi mạng, hệ thống tự động tạm hoãn Auto-Cancel để bảo vệ quyền lợi khách hàng đã chuyển tiền.
   - **Mã theo vết đối soát (`Correlation / Trace ID`):** Mọi lần đối soát SePay đều sinh mã `TRC-<shortCode>-<HHmmss>` kèm mốc thời gian `checkedAt` hiển thị trực tiếp trên giao diện VietQR giúp khách hàng và kế toán tra cứu 1:1 khi cần hỗ trợ.

---

## CHƯƠNG 12: ĐẶC TẢ CHI TIẾT RESPONSIVE WEB DESKTOP VS MOBILE & ĐÓNG GÓI ANDROID

Hệ thống thương mại điện tử **DHHShop** được xây dựng trên nền tảng **Flutter đa nền tảng (Single Codebase)** phục vụ đồng thời hai môi trường vận hành chính: **Ứng dụng Web (Desktop & Mobile Browser)** triển khai trên Firebase Hosting và **Ứng dụng Android gốc (Android APK)**. Để đảm bảo trải nghiệm nhất quán nhưng tối ưu theo kích thước màn hình và phương thức tương tác (chuột/bàn phím trên Desktop so với cảm ứng một tay trên Mobile), toàn bộ giao diện được chuẩn hóa theo hệ thống ngưỡng đáp ứng (Responsive Breakpoints), cơ chế nạp thư viện có điều kiện theo nền tảng (Conditional Imports) và cấu hình đóng gói Android chuẩn hóa.

---

### 12.1. Kiến trúc Shell & Hệ thống Ngưỡng Đáp ứng (Responsive Breakpoint Architecture)

Hệ thống chia giao diện thành hai khung điều hướng (Shell) độc lập nhưng dùng chung ngưỡng phân tách cốt lõi `900px` giữa chế độ Desktop và chế độ Thu gọn (Tablet/Mobile):

#### 1. Khung Khách hàng (`CustomerShell` — `lib/features/shell/customer_shell.dart`)
- **Ngưỡng phân tách chính (`isWeb = MediaQuery.sizeOf(context).width >= 900`):**
  - **Web Desktop (`>= 900px`):** Không dùng `Drawer`; phía trên `Expanded(child: child)` hiển thị liên tiếp `WebTopBar` và `WebHeader` (tích hợp thanh danh mục `WebCategoryNav`).
    - `WebTopBar` (`lib/features/shell/web_top_bar.dart`): Tại `>= 1200px` xếp 1 hàng ngang (`Row`) gồm thông điệp hotline/miễn phí ship bên trái và cụm liên kết nhanh (Tra cứu đơn, Bảo hành, Hệ thống cửa hàng, Kênh Người Bán cho Staff, Tài khoản, Đăng nhập/Đăng xuất) bên phải; trong khoảng `900–1199px` tự động tách thành 2 tầng (`Column` + `Wrap` căn phải) để tránh tràn ngang.
    - `WebHeader` (`lib/features/shell/app_header.dart`): Tại `>= 1180px` hiển thị 1 hàng ngang gồm `_BrandLockup`, `_SearchBar` (`maxWidth: 480px`) căn giữa và cụm hành động (`_HotlineBlock`, `_CartButton`, `_AccountPill`); trong khoảng `900–1179px` chuyển sang `Wrap` (`_SearchBar` co còn `maxWidth: 420px`), bên dưới là dải `WebCategoryNav` tự xuống dòng bằng `Wrap`.
  - **Tablet & Mobile (`< 900px`):** Thay toàn bộ cụm `WebTopBar` + `WebHeader` bằng `MobileAppHeader` nền Navy (`#00288E`), bọc `SafeArea(bottom: false)`, chiều cao tối thiểu chuẩn chạm `AppTokens.minTapTarget`, gồm nút mở `CategoryDrawer` bên trái, logo `DHHShop` căn giữa (có `GestureDetector` về `/`), và cụm 3 nút gọn bên phải (Tìm kiếm `/category`, Tài khoản/Đăng nhập, Giỏ hàng kèm badge số lượng).
  - **`CategoryDrawer` (`lib/features/shell/category_drawer.dart`):** Chỉ gắn vào `Scaffold.drawer` khi `!isWeb`. Gồm phần đầu gradient Navy chứa nút `Đăng nhập / Đăng ký` (khi chưa đăng nhập) hoặc liên kết `Tài khoản của tôi` (`/account`), tiếp theo là danh sách danh mục sản phẩm đang hoạt động từ `activeCategoriesProvider`, và 2 lối tắt cố định `Đơn hàng của tôi` (`/orders`) và `Trợ lý mua sắm AI` (`/chat`).
- **Hành vi Trợ lý AI nổi (`ChatFab` — `lib/features/shell/chat_fab.dart`):**
  - Trên Desktop (`>= 900px`): Chạm `ChatFab` bật/tắt `ChatPanel` nổi dạng `Positioned` góc phải dưới (`right: 20, bottom: 80, width: 350, height: clamp(260..500, screenH - 116)`).
  - Trên Mobile/Tablet (`< 900px`): Chạm `ChatFab` điều hướng toàn màn hình tới `/chat`. Đặc biệt, `ChatFab` tự nhận diện các tuyến có thanh đáy cố định (`/product/*`, `/cart`, `/checkout`) để tự động cộng thêm `padding: EdgeInsets.only(bottom: 76)`, tránh che khuất nút Mua ngay / Đặt hàng.
- **Kiến trúc Chân trang (`ScreenWithFooter` & `WebFooter` — `lib/features/shell/screen_with_footer.dart`, `web_footer.dart`):**
  - Footer thuộc từng màn hình (nằm trong vùng cuộn `SingleChildScrollView` hoặc cuối `ListView`), không ghim cố định vào `CustomerShell` để tránh chiếm không gian hiển thị trên màn hình nhỏ.
  - `WebFooter` thích ứng theo 3 mốc chiều rộng:
    - `< 560px` (`oneCol`): Dải cam kết `_TrustStrip` xếp 1 cột dọc; 4 khối nội dung xếp 1 cột dọc; các liên kết trong `_LinkColumn` và thông tin trong `StoreInfoColumn` chuyển sang `Wrap` gọn; thanh bản quyền chỉ hiện dòng copyright.
    - `560–999px` (`twoCol`): `_TrustStrip` xếp lưới `2×2` (từ `560px` đến `759px`) và 4 cột ngang từ `>= 760px`; phần thân chia 2 hàng × 2 cột tỷ lệ đều `[1.0, 1.0]`.
    - `>= 1000px`: Toàn bộ 4 cột thân footer dàn ngang với trọng số `[1.35, 1.0, 1.0, 1.25]`; thanh bản quyền chia 2 vế trái/phải.

#### 2. Khung Vận hành Nội bộ (`SellerShell` — `lib/features/seller/seller_shell.dart`)
- Dùng chung cho cả phân hệ **Seller Hub (`/seller/*`)** và **Admin System (`/admin/*`)** với cơ chế kiểm tra quyền RBAC ngay tại Shell.
- **Ngưỡng phân tách chính (`isNarrow = MediaQuery.of(context).size.width < 900`):**
  - **Desktop (`>= 900px`):** Không dùng `AppBar` hay `BottomNavigationBar`; hiển thị thanh điều hướng bên trái cố định (`width: 280px`) chứa đầy đủ nhóm chức năng kèm badge thời gian thực (`pendingOrdersCount`, `lowStockCount`, `pendingVatCount`), bên phải là thanh top bar tìm kiếm toàn cục (`isCompactTop < 920` rút gọn nút `"Về Storefront"` thành `"Storefront"` và thu ô tìm kiếm từ `220px` xuống `160px`).
  - **Tablet & Mobile (`< 900px`):** Ẩn sidebar cố định; kích hoạt đồng thời `AppBar` trắng gọn (nút mở `Drawer`, tiêu đề `Kênh Người Bán` / `Kênh Quản Trị`, nút về Storefront), `Drawer` chứa toàn bộ cây menu, và `BottomNavigationBar` ở đáy để chuyển nhanh các tab tác vụ chính kèm badge đếm đơn chờ và tồn kho thấp.

---

### 12.2. Ma trận Đặc tả Breakpoint Chi tiết cho Toàn bộ Màn hình

Bảng dưới đây đối chiếu trực tiếp các ngưỡng kích thước và hành vi bố cục thực tế trong mã nguồn cho **mọi màn hình** của hệ thống DHHShop trên 3 dải màn hình: **Web Desktop (`>= 900px`)**, **Tablet (`600–899px`)** và **Mobile (`< 600px` & Android APK)**.

| # | Màn hình & Tệp nguồn | Ngưỡng (Breakpoints) | Web Desktop (`>= 900px`) | Tablet (`600–899px`) | Mobile (`< 600px` & Android APK) |
|:-:|:---|:---|:---|:---|:---|
| 1 | **CustomerShell & Header**<br>`customer_shell.dart`, `app_header.dart`, `web_top_bar.dart`, `category_drawer.dart` | `900px`, `1180px`, `1200px` | `WebTopBar` (1 hàng `>= 1200`, 2 tầng `900–1199`) + `WebHeader` (1 hàng `>= 1180`, `Wrap` `900–1179`) + `WebCategoryNav`; `ChatPanel` nổi `350px`. | `MobileAppHeader` nền Navy + `CategoryDrawer` trượt trái; `ChatFab` điều hướng `/chat`. | `MobileAppHeader` nền Navy (`SafeArea`, cao `>= 48px`) + `CategoryDrawer`; `ChatFab` tự đẩy lên `76px` khi có thanh đáy cố định. |
| 2 | **Footer Storefront**<br>`web_footer.dart`, `screen_with_footer.dart` | `560px`, `760px`, `1000px` | `>= 1000px`: 4 cột thân tỷ lệ `1.35:1:1:1.25`, `_TrustStrip` 4 cột ngang, thanh bản quyền 2 vế trái/phải. | `600–899px`: thân chia 2 hàng × 2 cột; `_TrustStrip` 2×2 (`< 760`) hoặc 4 cột (`>= 760`). | `< 560px`: toàn bộ dồn 1 cột dọc, padding thu gọn (`16px`), link và thông tin cửa hàng dàn bằng `Wrap` gọn. |
| 3 | **Trang chủ (`/`)**<br>`home_screen.dart` | `560px`, `600px`, `900px`, `980px` | Hero Mosaic 2 cột (`_MainFlashHero` cao tối thiểu `326px` + 2 banner phụ bên phải); dải danh mục & sản phẩm ngang hiện `4–5` thẻ (`>= 980px`: 5 thẻ); padding ngang `24px`. | Hero xếp dọc kèm 2 banner phụ bên dưới; dải sản phẩm hiện `4` thẻ; padding ngang `24px`. | `< 600px`: Hero thu gọn (`minHeight: 150px`, font tiêu đề `20px` thay vì `32px`), ẩn phần phụ rườm rà; dải sản phẩm hiện `2` thẻ (`< 560px`, mỗi thẻ `>= 160px`); padding `14px`. |
| 4 | **Danh mục & Tìm kiếm (`/category`)**<br>`category_screen.dart` | `340px`, `600px`, `700px`, `900px` | Bố cục 2 cột (cột lọc trái + lưới sản phẩm phải), thanh sắp xếp ngang đầy đủ (`maxWidth: 540` cho tìm kiếm), lưới 4 cột (`>= 700px`), padding `24px`. | Ẩn sidebar lọc cố định, hiện bộ lọc dạng chip/tấm gập trên đầu; lưới `2–4` cột tùy vùng chứa (`< 700px` về 2 cột). | `< 600px`: 1 cột dọc + bộ lọc gọn, lưới sản phẩm `2` cột (xuống `1` cột nếu màn hình `< 340px`), padding `14px`. |
| 5 | **Chi tiết sản phẩm (`/product/:id`)**<br>`product_detail_screen.dart` | `560px`, `600px`, `900px` (`_kDesktopBreakpoint`) | Bố cục 2 cột: Gallery ảnh `16:10` bên trái, thông tin giá/biến thể/nút **Thêm vào giỏ & Mua ngay** ngay trong cột phải; sản phẩm liên quan `4` cột (`height: 312px`); không có bottom bar. | Bố cục 1 cột dọc, ảnh tỷ lệ `1.05`; kích hoạt thanh **`bottomNavigationBar`** ghim cố định nút Thêm vào giỏ & Mua ngay; sản phẩm liên quan `4` cột. | `< 600px`: 1 cột dọc, padding `14px`, tiêu đề `22px`, giá `28px`, thanh **`bottomNavigationBar`** cố định ở đáy cho thao tác ngón cái; sản phẩm liên quan `2` cột (`< 560px`, cao `286px`). |
| 6 | **Giỏ hàng (`/cart`)**<br>`cart_screen.dart` | `360px`, `600px`, `960px`, `1020px`, `1120px` | `>= 960px` (`isWide`): 2 cột gồm danh sách sản phẩm bên trái và sidebar Tóm tắt đơn hàng + Voucher bên phải (`350px`, mở rộng `420px` khi `>= 1120px`). Hàng sản phẩm dàn ngang đầy đủ từ `>= 1020px`. | `600–959px`: Dồn 1 cột dọc; ẩn nút đặt hàng trong card tóm tắt và kích hoạt **`_MobileCartBottomBar`** ghim cố định ở đáy (checkbox Chọn tất cả + Tổng thanh toán + Tiết kiệm + nút Mua hàng). | `< 600px`: 1 cột dọc, padding `12px`, ảnh thumbnail thu còn `68px` (thay vì `80px`), nút xóa rút gọn `'Xoá (N)'`, thao tác thanh toán cố định tại **`_MobileCartBottomBar`** có `SafeArea`. |
| 7 | **Thanh toán (`/checkout`)**<br>`checkout_screen.dart` | `420px`, `560px`, `600px`, `920px` | `>= 920px` (`isWide`): Stepper 3 bước đầy đủ ở đầu trang; bố cục 2 cột tỷ lệ `7:5` (Trái: Địa chỉ 63 Tỉnh/TP, VAT, Thanh toán; Phải: Tóm tắt & nút Xác nhận đặt hàng); không dùng AppBar/BottomBar riêng. | `600–919px`: 1 cột dọc có `AppBar` riêng + `bottomNavigationBar` cố định chứa tổng tiền & nút Đặt hàng; hộp thoại chọn Tỉnh/Quận căn giữa `maxWidth: 440px`. | `< 600px`: Stepper rút gọn nhãn (`< 560px`, icon `38px`, đường nối `20px`), padding `12px`, khối thông tin xếp dọc, thẻ địa chỉ dùng `Wrap` tránh overflow, xác nhận đặt hàng qua `bottomNavigationBar`. |
| 8 | **Thanh toán VietQR (`/qr-payment/:id`)**<br>`qr_payment_screen.dart` | `600px`, `900px` | `>= 900px` (`isWide`): Bố cục 2 cột đặt mã QR kích thước `280×330px` cạnh bảng thông tin ngân hàng, số tiền, nội dung chuyển khoản và đồng hồ đếm ngược 15 phút. | `600–899px`: Có `AppBar` riêng; bố cục 1 cột dọc căn giữa mã QR `280×330px` trên bảng thông tin chuyển khoản. | `< 600px`: 1 cột dọc, padding `12px`, khung mã QR co về `240×290px` căn giữa kèm các nút sao chép nhanh STK / Số tiền / Nội dung và nút tải ảnh QR. |
| 9 | **Đặt hàng thành công (`/order-success/:id`)**<br>`order_success_screen.dart` | `600px`, `900px` | `>= 900px`: Thẻ xác nhận rộng rãi căn giữa (`padding: 32px`), không hiển thị `AppBar` nội bộ. | `600–899px`: Hiển thị `AppBar` nội bộ, padding ngoài `20px`, thẻ xác nhận `padding: 32px`. | `< 600px`: Hiển thị `AppBar`, padding ngoài `12px`, padding thẻ xác nhận `22px`, các nút điều hướng xếp gọn. |
| 10 | **Đơn hàng của tôi (`/orders`)**<br>`orders_screen.dart` | `600px`, `900px` | `>= 900px` (`isWide`): Tiêu đề `26px`, thanh thống kê/lọc trạng thái dàn ngang đầy đủ, thẻ đơn hàng padding `18px`. | `600–899px`: Thanh lọc chuyển sang dạng cuộn/gập gọn (`!isWide`), padding ngoài `20px`. | `< 600px`: Tiêu đề `20px`, padding ngoài `12px`, thẻ `_OrderCard` padding `14px`, thông tin trạng thái và hành động xếp dọc dễ chạm. |
| 11 | **Chi tiết đơn hàng (`/orders/:id`)**<br>`order_detail_screen.dart` | `600px`, `620px`, `900px` | `>= 900px` (`isWide`): Bố cục 2 cột (Trái: Timeline 5 bước + danh sách sản phẩm; Phải: Địa chỉ nhận hàng, hóa đơn VAT, tóm tắt thanh toán & nút hành động). | `600–899px`: 1 cột dọc; nếu có hóa đơn VAT và chiều rộng `>= 620px` vẫn hiển thị thông tin giao hàng và VAT song song 2 cột. | `< 600px`: 1 cột dọc hoàn toàn, padding `12px`, Timeline 5 bước và các nút thao tác (`Hủy đơn`, `Mua lại`, `Yêu cầu trả hàng`) co gọn chuẩn cảm ứng. |
| 12 | **Tài khoản & Sổ địa chỉ (`/account`)**<br>`account_screen.dart`, `address_form.dart` | `420px`, `520px`, `560px`, `600px`, `900px` | `>= 900px` (`isWide`): Bố cục 2 cột (Cột trái: thẻ hồ sơ + hạng thành viên VIP + điều hướng tab; Cột phải: nội dung Hồ sơ / Sổ địa chỉ / Bảo mật), form 2 cột. | `600–899px`: Có `AppBar` riêng, bố cục 1 cột dọc; các trường form vẫn chia 2 cột (`>= 520px`/`560px`). | `< 600px`: 1 cột dọc, padding `12px` (card `16px`), các trường form chuyển về 1 cột (`< 520px`), lưới chỉ số VIP chuyển về 1 cột nếu `< 420px`. |
| 13 | **Đăng nhập / Đăng ký (`/login`)**<br>`auth_screen.dart` | `900px` | `>= 900px` (`twoColumn`): Bố cục 2 cột đối xứng — cột trái giới thiệu thương hiệu DHHShop & cam kết, cột phải là thẻ Form Đăng nhập/Đăng ký. | `< 900px`: Ẩn cột giới thiệu bên trái, hiển thị 1 cột duy nhất chứa Form Đăng nhập/Đăng ký căn giữa. | `< 600px`: 1 cột duy nhất cuộn dọc mượt khi bật bàn phím ảo (`adjustResize`). |
| 14 | **Trợ lý AI (`/chat`)**<br>`chat_screen.dart`, `chat_panel.dart` | `900px` | `>= 900px` (`isDesktop`): Khung chat bo góc căn giữa có header ngữ cảnh mở rộng, padding `24×20px`. | `< 900px`: Giao diện chat toàn màn hình, tối ưu vùng tin nhắn. | `< 600px`: Giao diện chat toàn màn hình gọn (`padding: 8×6px`), ô nhập câu hỏi gắn đáy màn hình. |
| 15 | **Trang Thông tin & Tuyển dụng (`/info/:topic`)**<br>`info_screen.dart` | `900px` | `>= 900px` (`isDesktop`): Bố cục 2 cột (nội dung chính + sidebar mục lục/liên hệ), Hero card `padding: 24px` (font `25px`), dải phúc lợi & quy trình tuyển dụng dàn ngang. | `< 900px`: 1 cột dọc kèm dải pill điều hướng chủ đề (`_buildSubNavPillStrip`) phía trên; Hero card `padding: 18px` (font `21px`). | `< 600px`: 1 cột dọc hoàn toàn, padding ngang `14px`, phúc lợi và bước tuyển dụng xếp dọc không tràn khung. |
| 16 | **SellerShell & Điều hướng Nội bộ**<br>`seller_shell.dart` | `900px`, `920px` | `>= 900px`: Sidebar trái cố định `280px` + Top Bar tìm kiếm toàn cục (`>= 920px` hiện đủ nhãn `"Về Storefront"` và ô search `220px`). | `< 900px`: `AppBar` + `Drawer` trượt trái + `BottomNavigationBar` ở đáy có badge đếm đơn chờ & tồn kho thấp. | `< 600px`: Tương tự Tablet với `AppBar` gọn, `Drawer` và `BottomNavigationBar` 1 chạm. |
| 17 | **Seller: Sản phẩm, Đơn hàng, Kho, Doanh thu**<br>`seller_products_screen.dart`, `seller_orders_screen.dart`, `seller_inventory_screen.dart`, `seller_revenue_screen.dart` | `400px`, `760px`, `860px` | `>= 760px`: Bảng dữ liệu đầy đủ nhiều cột, thẻ thống kê 4 cột ngang, biểu đồ doanh thu + Donut song song (`>= 860px`), padding `28×24px`. | `600–759px`: Chuyển từ bảng sang danh sách thẻ (Card List) chống tràn ngang; thẻ KPI về 2 cột; padding `16px`. | `< 600px`: Danh sách thẻ 1 cột, nút thao tác chạm lớn (`40×40px` thay vì `30px`), bộ lọc rộng `double.infinity`, biểu đồ Donut tự xếp dọc dưới `400px`. |
| 18 | **Admin: Dashboard & Tổng quan Hệ thống**<br>`admin_dashboard_screen.dart`, `admin_system_overview_screen.dart` | `600px`, `900px` | `>= 900px`: Biểu đồ phân tích và các khối giám sát xếp 2 cột song song; tiêu đề `26px`, padding `24px`. | `600–899px`: Các khối biểu đồ & bảng xếp chồng 1 cột dọc (`< 900px`), padding `24px`. | `< 600px`: Xếp 1 cột dọc, tiêu đề `21px`, padding thu còn `14px`, cụm điều khiển căn trái gọn gàng. |
| 19 | **Admin: Danh mục, Người dùng, Chi nhánh, Hóa đơn VAT**<br>`admin_categories_screen.dart`, `admin_users_screen.dart`, `admin_stores_screen.dart`, `admin_invoices_screen.dart` | `600px`, `700px`, `760px`, `820px`, `1080px` | `>= 820px`: KPI 4 cột ngang (`> 760px`), bảng dữ liệu đầy đủ cột, lưới chi nhánh 3 cột (`>= 1080px`), thanh lọc 1 hàng ngang. | `600–819px`: KPI chuyển 2×2, bảng chuyển sang dạng thẻ compact (`< 760px`/`820px`), lưới chi nhánh 2 cột (`>= 700px`), thanh lọc xếp dọc. | `< 600px`: Padding `12–14px`, KPI ưu tiên giá trị số (`valueFirst: true`, ẩn phụ đề), lưới chi nhánh 1 cột, toàn bộ bảng chuyển thành Card List dọc chống tràn ngang (kiểm chứng ở `390×844` và `448×645`). |
| 20 | **Admin: Cấu hình, CMS, Break-Glass, Audit Logs**<br>`admin_settings_screen.dart`, `admin_content_screen.dart`, `admin_break_glass_screen.dart`, `admin_audit_logs_screen.dart` | `600px`, `640px`, `760px`, `860px`, `1080px` | `>= 860px`: Form cấu hình chia 2 cột ngang, Audit Logs dạng `DataTable` đầy đủ (`>= 860px`), CMS xem trước song song (`>= 1080px`), Break-Glass hiển thị tiêu đề tab đầy đủ. | `600–859px`: Audit Logs chuyển từ bảng sang danh sách thẻ (`< 860px`), Break-Glass thu gọn vùng chọn (`< 760px`, cao `260px`), form CMS chuyển 1 cột. | `< 600px` (`< 640px` cho Settings/CMS): Nhãn tab Break-Glass rút gọn (`1. Giá SP`, `2. Tồn kho`, `3. Đơn hàng`), nút nạp khu vực rút gọn `'Nạp chuẩn'`, trường nhập liệu xếp 1 cột dọc (`padding: 14–16px`). |

---

### 12.3. Cơ chế Conditional Imports Đa nền tảng (`_web.dart` vs `_stub.dart`)

Do thư viện `dart:html` chỉ tồn tại trên môi trường **Flutter Web** và sẽ gây lỗi biên dịch nếu import trực tiếp khi đóng gói **Android APK** hoặc chạy **Flutter VM Unit Tests**, hệ thống áp dụng mẫu kiến trúc **Conditional Imports (`if (dart.library.html)`)** cho 3 nhóm tính năng tương tác tệp tin trong `lib/core/`:

| Module & Tệp điều phối | Tệp triển khai Web (`dart.library.html`) | Tệp dự phòng Mobile/VM (`_stub.dart`) | Cơ chế kỹ thuật & Phạm vi sử dụng thực tế |
|:---|:---|:---|:---|
| **1. Tải tệp & Ảnh QR**<br>`lib/core/file_download.dart` | `lib/core/file_download_web.dart`<br>- `triggerBrowserDownload(...)`<br>- `triggerUrlDownload(...)` | `lib/core/file_download_stub.dart`<br>- Cả 2 hàm trả về `false` an toàn | - **Web:** `triggerBrowserDownload` gắn **UTF-8 BOM (`\uFEFF`)** vào đầu chuỗi, tạo `html.Blob` (`text/csv;charset=utf-8`), sinh Object URL và kích hoạt thẻ `<a>` ẩn rồi thu hồi URL (`revokeObjectUrl`). `triggerUrlDownload` mở thẻ `<a>` với thuộc tính `download` + `target="_blank"`.<br>- **Sử dụng:** Tải ảnh mã thanh toán `VietQR_<shortCode>.png` tại `lib/features/cart/qr_payment_screen.dart` (trên Mobile trả `false` và hiển thị SnackBar thông báo an toàn). |
| **2. Chọn tệp CSV & Ảnh Base64**<br>`lib/core/file_picker.dart` | `lib/core/file_picker_web.dart`<br>- `pickCsvOrTextFile()`<br>- `pickImageFileAsDataUrl()` | `lib/core/file_picker_stub.dart`<br>- Cả 2 hàm trả về `Future<String?>` = `null` | - **Web:** Tạo `html.FileUploadInputElement()` động và đọc qua `html.FileReader`:<br>  + `pickCsvOrTextFile()` chấp nhận `.csv,.txt`, đọc `ArrayBuffer`, giải mã UTF-8 (`allowMalformed: true`) và tự động loại bỏ ký tự BOM `\uFEFF` nếu có.<br>  + `pickImageFileAsDataUrl()` chấp nhận `image/png,image/jpeg,image/webp,image/gif,image/*`, đọc trực tiếp thành chuỗi Data URL (`data:image/...;base64,...`).<br>- **Sử dụng:** Nạp ảnh sản phẩm Base64 tại `seller_product_form_dialog.dart`; nhập danh sách sản phẩm hàng loạt tại `seller_import_products_dialog.dart`; nhập phiếu kho CSV tại `seller_inventory_dialogs.dart`. |
| **3. Xuất báo cáo CSV (Excel UTF-8)**<br>`lib/core/csv_exporter.dart` | `lib/core/csv_exporter_web.dart`<br>- `triggerCsvDownload(...)` trả về `true` | `lib/core/csv_exporter_stub.dart`<br>- `triggerCsvDownload(...)` sao chép vào `Clipboard` và trả về `false` | - **Lõi chung (`CsvExporter.buildCsvContent`):** Chuẩn hóa CSV theo **RFC 4180** (thay `\r\n`/`\n` bằng khoảng trắng, bọc dấu ngoặc kép và escape `""` khi ô chứa `,`, `"`, `;`) và gắn đầu tệp **UTF-8 BOM (`\uFEFF`)** để Microsoft Excel hiển thị tiếng Việt có dấu chính xác.<br>- **Web vs Mobile:** Trên Web tự động tải tệp `.csv` về máy (`true`); trên Android APK / VM Test tự động gọi `Clipboard.setData(...)` sao chép toàn bộ dữ liệu CSV vào bộ nhớ tạm (`false`) để người dùng dán vào Google Sheets/Excel trên điện thoại.<br>- **Sử dụng (10 vị trí):** `admin_dashboard_screen.dart`, `admin_users_screen.dart`, `admin_categories_screen.dart`, `admin_invoices_screen.dart`, `admin_audit_logs_screen.dart`, `category_products_dialog.dart`, `seller_products_screen.dart`, `seller_inventory_screen.dart`, `seller_revenue_screen.dart`, `seller_movements_tab.dart` và xuất file mẫu tại `seller_import_products_dialog.dart`. |

---

### 12.4. Cấu hình Đóng gói Android APK & Tích hợp Firebase Native

Ứng dụng Android của DHHShop được cấu hình bằng Gradle Kotlin DSL (`.kts`) và tích hợp trực tiếp bộ SDK Firebase gốc thông qua FlutterFire.

#### 1. Bảng Thông số Kỹ thuật Đóng gói Android
| Thành phần cấu hình | Giá trị thực tế trong mã nguồn | Tệp cấu hình tham chiếu |
|:---|:---|:---|
| **Package / Application ID** | `com.dhhshop.do_an_tot_nghiem` | `android/app/build.gradle.kts` (`namespace` & `applicationId`), `android/app/google-services.json` |
| **Tên hiển thị ứng dụng** | `DHHShop` | `android/app/src/main/AndroidManifest.xml` (`android:label="DHHShop"`) |
| **Phiên bản ứng dụng** | `1.0.0+1` (`versionName = 1.0.0`, `versionCode = 1`) | `pubspec.yaml`, ánh xạ qua `flutter.versionName` & `flutter.versionCode` |
| **Android SDK Versions** | `compileSdk = flutter.compileSdkVersion`<br>`minSdk = flutter.minSdkVersion` *(Firebase Auth & Firestore yêu cầu `>= 23`)*<br>`targetSdk = flutter.targetSdkVersion` | `android/app/build.gradle.kts` |
| **Java & Kotlin Toolchain** | `JavaVersion.VERSION_11` (`jvmTarget = "11"`)<br>Kotlin Android Plugin `2.2.20`, Android Gradle Plugin `8.11.1` | `android/app/build.gradle.kts`, `android/settings.gradle.kts` |
| **Dart & Flutter Dependencies** | Dart SDK `^3.13.4`, `flutter_riverpod ^3.4.3`, `go_router ^18.0.2`, `firebase_core ^3.13.1`, `firebase_auth ^5.5.2`, `cloud_firestore ^5.6.7`, `http ^1.2.2`, `shared_preferences ^2.5.5` | `pubspec.yaml` |
| **Plugin Firebase Gradle** | `com.google.gms.google-services` phiên bản `4.4.2` | `android/settings.gradle.kts`, `android/app/build.gradle.kts` |
| **Quyền hệ thống (Permissions)** | `android.permission.INTERNET`<br>`android.permission.ACCESS_NETWORK_STATE` | `android/app/src/main/AndroidManifest.xml` |
| **Cấu hình Activity & Mạng** | `android:usesCleartextTraffic="true"`, `android:hardwareAccelerated="true"`, `android:windowSoftInputMode="adjustResize"`, `launchMode="singleTop"`, `<queries>` cho `ACTION_PROCESS_TEXT` (`text/plain`) | `android/app/src/main/AndroidManifest.xml` |
| **Cấu hình Firebase Native** | `project_id: hddshop-bea07`<br>`project_number: 594463240617`<br>`storage_bucket: hddshop-bea07.firebasestorage.app`<br>`mobilesdk_app_id: 1:594463240617:android:6c2e6c919d97142710d4b8` | `android/app/google-services.json`, `lib/firebase_options.dart` (`DefaultFirebaseOptions.android`) |
| **Ký số bản Release** | Hiện dùng `signingConfigs.getByName("debug")` để phục vụ kiểm thử nhanh `flutter run --release` và cài APK trực tiếp (khi phát hành Google Play sẽ thay bằng Release Keystore `.jks`). | `android/app/build.gradle.kts` |

#### 2. Quy trình Đóng gói & Cài đặt Android APK
- **Đóng gói APK đầy đủ (Universal APK) cho thử nghiệm thiết bị thật:**
  ```bash
  flutter build apk --release
  ```
  Tệp đầu ra: `build/app/outputs/flutter-apk/app-release.apk`.
- **Đóng gói tách kiến trúc CPU (giảm dung lượng tải trên thiết bị ARM64):**
  ```bash
  flutter build apk --release --split-per-abi
  ```
- **Cơ chế khởi tạo đa nền tảng:** Khi khởi chạy trên Android, `DefaultFirebaseOptions.currentPlatform` trong `lib/firebase_options.dart` kiểm tra `!kIsWeb` và `defaultTargetPlatform == TargetPlatform.android` để nạp cấu hình `DefaultFirebaseOptions.android`, đồng bộ dữ liệu thời gian thực trực tiếp với cùng một cơ sở dữ liệu Firestore (`hddshop-bea07`) của bản Web Production (`https://hddshop-bea07.web.app`).

---

## CHƯƠNG 13: HỆ THỐNG KIỂM THỬ TỰ ĐỘNG (35 TEST SUITES) & KIỂM THỬ E2E WEB/MOBILE

Để đảm bảo tính đúng đắn của nghiệp vụ thương mại điện tử, tính toàn vẹn dữ liệu tồn kho/thanh toán, an toàn phân quyền cơ sở dữ liệu và độ ổn định giao diện trên cả Web Desktop lẫn Mobile, hệ thống DHHShop được bảo vệ bởi **35 bộ kiểm thử tự động (320 ca kiểm thử)** kết hợp cùng **5 kịch bản kiểm thử End-to-End (E2E) gồm 24 bước nghiệp vụ** trên Web & Mobile.

---

### 13.1. Tổng quan Kiến trúc Kiểm thử Đa tầng

| Tầng kiểm thử | Công cụ & Môi trường | Số bộ test (Suites) | Số ca test (Test Cases) | Lệnh thực thi chuẩn |
|:---|:---|---:|---:|:---|
| **1. Unit Test (Logic nghiệp vụ & Model)** | `flutter_test` (Dart VM) | 12 | 98 | `flutter test` |
| **2. Widget & Integration Test (UI + Flow)** | `flutter_test` + `ProviderScope` overrides | 22 | 181 | `flutter test` |
| **3. Firestore Security Rules Test** | Firebase Local Emulator + `@firebase/rules-unit-testing` v3.0.2 + `node --test` | 1 | 41 | `npm run test:rules:emulator` |
| **4. End-to-End (E2E) Web & Mobile** | Chrome Desktop (`>= 960px`) + Android APK / Mobile DevTools (`< 600px`) | 5 kịch bản | 24 bước + 5 tiêu chí UI | Theo `docs/kich_ban_test_don_hang_e2e_web_mobile.md` |
| **Tổng hệ thống kiểm thử tự động** | **Flutter Test + Firestore Emulator** | **35 Suites** | **320 ca tự động** | `flutter test` & `npm run test:rules:emulator` |

---

### 13.2. Danh mục Toàn bộ 35 Bộ Kiểm thử Tự động theo Phân hệ

Toàn bộ **34 tệp kiểm thử Dart** trong thư mục `test/` và **1 tệp kiểm thử Firestore Security Rules** trong `tests/` được phân nhóm thành 7 phân hệ chức năng như sau:

#### Nhóm 1: Xác thực, Phân quyền & Bảo mật (Auth & Security — 7 Suites / 93 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 1 | `test/auth_forms_test.dart` | Widget | 12 | Kiểm thử `LoginForm` & `RegisterForm`: validate email/mật khẩu, thông báo lỗi, SnackBar xác nhận và điều hướng `/` sau đăng nhập. |
| 2 | `test/auth_screen_test.dart` | Widget | 11 | Bố cục 2 cột Desktop vs 1 cột Mobile của `AuthScreen`, luôn giữ giao diện nền sáng, căn mép phải cụm tài khoản trên `WebTopBar`. |
| 3 | `test/forgot_password_dialog_test.dart` | Widget | 4 | Hộp thoại quên mật khẩu: validate định dạng email, gọi gửi link reset và hiển thị phản hồi thành công/lỗi. |
| 4 | `test/reset_password_screen_test.dart` | Widget | 10 | Màn đặt lại mật khẩu từ liên kết `?oobCode=...`: kiểm chứng mã `oobCode` hợp lệ/hết hạn, xác nhận mật khẩu mới bằng fake `AuthService`. |
| 5 | `test/route_guard_policy_test.dart` | Unit | 13 | Chính sách bảo vệ tuyến `RouteGuardPolicy`: phân loại tuyến private/public, `requiredRole`, redirect khi chưa đăng nhập, sai vai trò hoặc đang tải phiên. |
| 6 | `test/widget_test.dart` | Unit | 2 | Kiểm thử mô hình kết quả xác thực `AuthResult` (trạng thái thành công và thông điệp lỗi). |
| 7 | `tests/firestore.rules.test.mjs` | Emulator | 41 | Kiểm thử toàn diện `firestore.rules` trên Local Emulator cho 8 collection (`users`, `products`, `inventory`, `categories`, `orders`, `audit_logs`, `settings/store`, `chat_conversations`). |

#### Nhóm 2: Danh mục, Sản phẩm & Thu cũ Đổi mới (Catalog & Trade-In — 7 Suites / 68 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 8 | `test/home_screen_test.dart` | Widget | 15 | Tải catalog trang chủ, hiển thị footer khi cuộn, hàng cam kết và thẻ sản phẩm không tràn (no overflow), nạp ảnh `ProductImage` riêng và ghép tồn kho vào dải SP. |
| 9 | `test/category_screen_test.dart` | Widget | 11 | Màn hình danh mục `/category`: lọc theo danh mục, từ khóa tìm kiếm, khoảng giá, sắp xếp và hiển thị trạng thái rỗng. |
| 10 | `test/product_detail_screen_test.dart` | Widget | 22 | Màn chi tiết sản phẩm `/product/:id`: hiển thị giá/tồn kho/thông số, chọn biến thể, thêm vào giỏ, mua ngay, nút Bottom Bar trên mobile và sản phẩm liên quan. |
| 11 | `test/product_options_test.dart` | Unit + Widget | 4 | Khóa tổ hợp biến thể giỏ hàng (`cartKey` composite key) và tương tác chọn phiên bản màu sắc/dung lượng trên màn chi tiết sản phẩm. |
| 12 | `test/trade_in_estimator_test.dart` | Unit + Widget | 4 | Thuật toán định giá máy cũ & trợ giá lên đời `TradeInCatalog`, cùng luồng hộp thoại 3 bước `showTradeInEstimatorDialog`. |
| 13 | `test/image_cache_helper_test.dart` | Unit | 5 | Chuẩn hóa chuỗi ảnh đầu vào (`Base64ImageCache.normalizeImageInput`) và giải mã bộ nhớ đệm ảnh Base64 (`decode`). |
| 14 | `test/info_screen_test.dart` | Widget | 7 | Kiểm thử đầy đủ các chủ đề thông tin tĩnh `/info/:topic` (Giới thiệu, Tuyển dụng, Liên hệ, Bảo hành, Đổi trả 7 ngày, Thanh toán, Tra cứu đơn). |

#### Nhóm 3: Giỏ hàng, Khách hàng VIP & Vận chuyển 63 Tỉnh/TP (Cart & Shipping — 4 Suites / 29 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 15 | `test/cart_screen_test.dart` | Widget | 11 | Màn hình giỏ hàng `/cart`: tăng/giảm số lượng, xóa món, áp Voucher, tính tổng tiền, hiển thị `_MobileCartBottomBar` và trạng thái giỏ trống. |
| 16 | `test/cart_selection_test.dart` | Unit | 5 | Logic chọn/bỏ chọn từng dòng hàng, chọn tất cả món còn hàng (`inStock`) và tự loại món hết hàng khỏi danh sách thanh toán. |
| 17 | `test/customer_tier_test.dart` | Unit + Widget | 3 | Tính toán tiến độ hạng thành viên VIP (`CustomerLoyaltyProgress`) và quyền lợi giảm giá/miễn phí vận chuyển trên `AccountScreen` và `CartScreen`. |
| 18 | `test/delivery_zones_and_locations_test.dart` | Unit + Widget | 10 | Dữ liệu 63 Tỉnh/TP & Quận/Huyện cascading (`VnLocations`), thuật toán khớp phí vận chuyển 4 tầng (`DeliveryZone.matchAddress`) và bộ chọn địa chỉ `AddressFormFields`. |

#### Nhóm 4: Thanh toán VietQR/SePay & Vòng đời Đơn hàng (VietQR/SePay & Orders — 2 Suites / 30 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 19 | `test/sepay_payment_verification_test.dart` | Unit | 11 | Hạn thanh toán 15 phút của đơn VietQR, chống bán lố 2 tầng (`validateStockSufficiency` & `validateReservableStock`), phân giải key/Proxy và đối soát `SepayService.evaluateTransactions` cho 4 tình huống: Chưa chuyển (`unpaid`), Chuyển thiếu (`underpaid`), Khớp chính xác (`exact`), Chuyển dư (`overpaid`). |
| 20 | `test/order_refund_flow_test.dart` | Unit | 19 | Toàn bộ máy trạng thái hủy đơn & hoàn tiền: `TH0` (đơn pending chưa thanh toán), `TH1` (hủy đơn đã thanh toán → `needsRefund`), `TH2` (hủy đơn chưa thanh toán), `TH3-A/B` (trả hàng trong/ngoài hạn 7 ngày), trạng thái `refunded` và parser `Order.fromFirestore`. |

#### Nhóm 5: Người bán & Quản trị Hệ thống (Seller & Admin — 4 Suites / 24 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 21 | `test/seller_product_form_dialog_test.dart` | Widget | 1 | Hộp thoại thêm/sửa sản phẩm của Seller: validate trường bắt buộc, định dạng giá và tùy chọn biến thể. |
| 22 | `test/admin_break_glass_test.dart` | Widget | 1 | Màn can thiệp ngoại lệ (`AdminBreakGlassScreen`): chặn chuỗi chữ ở tab Giá SP (tự định dạng hàng nghìn) và tab Tồn kho (chỉ nhận số nguyên). |
| 23 | `test/admin_careers_test.dart` | Unit + Widget | 14 | Phân hệ CMS Tuyển dụng & Nội dung: model `CareerItem`, cập nhật `StoreSettings`, đồng bộ hiển thị giữa `AdminContentScreen` và `InfoScreen`. |
| 24 | `test/admin_categories_and_360_test.dart` | Unit + Widget | 8 | Model `Category` (`is_active`, `description`) + lọc `activeCategoriesProvider`, model `InvoiceInfo` (hóa đơn VAT), bảo vệ route Admin và widget `AdminCategoriesScreen`. |

#### Nhóm 6: Trợ lý AI Chatbox & RAG (AI Chatbox & RAG — 3 Suites / 20 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 25 | `test/ai_chatbox_integration_test.dart` | Integration | 4 | Kiểm thử tích hợp toàn luồng `ChatController` → `GeminiChatService` → `RagKnowledgeService` → Multi-Model Failover và Local Fallback khi mất kết nối/hết quota. |
| 26 | `test/chat_panel_test.dart` | Widget | 2 | Kiểm thử hiển thị và tương tác gửi câu hỏi trên khung `ChatPanel` nổi của Desktop. |
| 27 | `test/markdown_test.dart` | Unit | 14 | Kiểm thử hàm làm sạch `sanitizeMarkdown` ngăn lỗi hiển thị và định dạng Markdown an toàn cho mô tả sản phẩm và phản hồi AI. |

#### Nhóm 7: Giao diện Responsive Web/Mobile & Tiện ích Lõi (Responsive UI & Core — 8 Suites / 56 Test Cases)
| # | Tệp kiểm thử | Loại | Số ca | Phạm vi & Kịch bản kiểm chứng trọng tâm |
|:-:|:---|:---:|---:|:---|
| 28 | `test/customer_mobile_ui_test.dart` | Widget | 10 | Kiểm thử luồng giao diện Khách hàng trên viewport Mobile (`390×844` / `360×800`): nút quay lại duy nhất, giỏ hàng tách biệt Mua ngay, thanh toán & sổ địa chỉ không tràn màn hình (`no RenderFlex overflow`). |
| 29 | `test/mobile_header_test.dart` | Widget | 2 | Kiểm chứng `MobileAppHeader`: logo `DHHShop` phản hồi sự kiện chạm (`onTap`) điều hướng về trang chủ `/` (ngăn lỗi hồi quy). |
| 30 | `test/mobile_responsive_test.dart` | Widget | 12 | Kiểm thử không tràn bố cục (`no RenderFlex overflow`) trên các viewport điện thoại (`390×844` và `448×645`, `< 760px`) cho toàn bộ màn Seller (Products, Orders, Inventory, Revenue) và Admin (Users, Categories, Stores, Invoices, Break-Glass, Audit Logs) cùng `AccountScreen`. |
| 31 | `test/web_category_nav_test.dart` | Widget | 3 | Thanh điều hướng danh mục `WebCategoryNav` trên Header Web và đảm bảo `CustomerShell` bảo toàn không gian cho vùng nội dung chính. |
| 32 | `test/web_footer_test.dart` | Widget | 10 | Kiểm thử `WebFooter`, `StoreInfoColumn` và đồng bộ dữ liệu động từ `StoreSettings`. |
| 33 | `test/web_footer_compact_test.dart` | Widget | 7 | Đảm bảo Footer luôn hiển thị đầy đủ không có nút ẩn/hiện, gắn vào từng màn thay vì Shell, và hoạt động chuẩn với `ScreenWithFooter`. |
| 34 | `test/theme_test.dart` | Unit | 4 | Kiểm thử hệ thống màu sắc và bộ token `AppTokens` (Stitch Tech Commerce Minimal). |
| 35 | `test/format_test.dart` | Unit | 8 | Kiểm thử các hàm tiện ích lõi: `formatPrice`, `formatThousands`, `ThousandsSeparatorInputFormatter` và `normalizeSearch` (tìm kiếm tiếng Việt không dấu). |

---

### 13.3. Kiểm thử Bảo mật Firestore Security Rules trên Local Emulator

Tệp `tests/firestore.rules.test.mjs` thực thi tự động thông qua lệnh:
```bash
npm run test:rules:emulator
# Tương đương:
# firebase emulators:exec --only firestore "node --test tests/firestore.rules.test.mjs"
```

#### Cơ chế thiết kế kỹ thuật
- **Kiến trúc môi trường sạch:** Khởi tạo đúng 1 `RulesTestEnvironment` duy nhất (project giả lập `hddshop-rules-test`) bằng `@firebase/rules-unit-testing` v3.0.2 nạp trực tiếp tệp `firestore.rules` của dự án; trước mỗi ca kiểm thử (`beforeEach`), gọi `env.clearFirestore()` và nạp lại 3 vai trò chuẩn (`customer-001`, `seller-001`, `admin-001` với `is_super_admin: true`) qua REST API của Emulator với header `Authorization: Bearer owner`.
- **Tương thích Node 24:** Xây dựng cặp hàm `expectSucceeds` và `expectFails` kiểm tra trực tiếp mã lỗi `permission-denied` từ Firestore client thay vì phụ thuộc wrapper mặc định dễ xung đột settings trên Node 24.

#### Ma trận 41 Ca kiểm thử Bảo mật theo Collection
| Collection | Số ca | Quy tắc bảo mật trọng yếu được kiểm chứng |
|:---|---:|:---|
| **`users/{uid}`** | 6 | - Customer/Seller chỉ đọc được hồ sơ của chính mình; Guest và tài khoản khác bị chặn.<br>- Customer không thể tự nâng `role: 'admin'`.<br>- **Chống chiếm quyền Super Admin:** Sub-admin (`role: 'admin'`, không có `is_super_admin`) bị chặn khi cố hạ quyền, khóa (`is_active: false`) hoặc xóa tài khoản Super Admin gốc, trong khi Super Admin vẫn thu hồi được quyền của Sub-admin. |
| **`products`** | 7 | - Mọi người (kể cả Guest) được phép đọc.<br>- Guest/Customer bị chặn tạo/xóa sản phẩm; Seller và Admin được tạo/xóa.<br>- Chặn ghi thiếu trường bắt buộc và **chặn ghi trường `stock_on_hand`** vào `products` (tách biệt hoàn toàn với `inventory`). |
| **`inventory`** | 5 | - Công khai quyền đọc để hiển thị tồn kho khả dụng; Customer/Guest bị chặn ghi/xóa.<br>- Seller chỉ được cập nhật khi **đẳng thức tồn kho khớp (`stock_on_hand - stock_reserved == stock_available`)**; các bản ghi lệch số liệu (mismatch) bị từ chối ngay tại tầng Rules. |
| **`categories`** | 2 | - Mọi người đều đọc được danh mục; Customer bị chặn ghi/sửa. |
| **`orders` & subcollections** | 12 | - Customer chỉ được tạo đơn khởi đầu `status: 'pending'` + `payment_status: 'unpaid'` (bị chặn nếu đặt sẵn `confirmed`).<br>- Cho phép Customer ghi nguyên tử (batch) gồm `orders/{id}` + `items` + `history` + xóa giỏ hàng.<br>- **Chặn rò rỉ dữ liệu:** Customer chỉ được `list` đơn khi có điều kiện lọc `where('user_id', '==', uid)`, bị chặn nếu truy vấn toàn bộ `orders`.<br>- **Chống gian lận trạng thái:** Customer không thể đổi sang `shipped`, chỉ được hủy đơn `pending` khi **có lý do hủy** (`cancel_reason`); Seller được duyệt `pending → confirmed` nhưng bị chặn ghi đè `created_at`, bị chặn đảo ngược `confirmed → pending` và bị chặn chèn item vào đơn của khách. |
| **`audit_logs`** | 3 | - Admin được ghi nhật ký bất biến; Customer không thể sửa và Seller không thể xóa bản ghi `audit_logs`. |
| **`settings/store`** | 4 | - Mọi người đều đọc được cấu hình cửa hàng; chỉ duy nhất Admin được ghi (Customer và Seller đều bị từ chối). |
| **`chat_conversations`** | 2 | - Customer chỉ được tạo hội thoại gắn `user_id` của chính mình; bị chặn tạo mạo danh `user_id` của người khác. |

---

### 13.4. Tổng hợp Kịch bản Kiểm thử End-to-End (E2E) Web & Mobile và Ma trận Nghiệm thu

Bộ kịch bản kiểm thử thực nghiệm tại `docs/kich_ban_test_don_hang_e2e_web_mobile.md` bao phủ trọn vẹn vòng đời đơn hàng trên cả **Web Desktop (`>= 960px`, Chrome/Edge)** và **Mobile (`< 600px`, Android APK hoặc Chrome Device Toolbar iPhone 14 Pro Max `430×932` / Pixel 7 `412×915`)** với 3 tài khoản chuẩn (`customer@test.com`, `seller@test.com`, `admin@test.com`).

#### 1. Công thức Đối chiếu Tiền thanh toán & Bảng Phí vận chuyển 4 Tầng
$$\text{Tổng thanh toán} = \max\big(0,\ \text{Tạm tính} - \text{Giảm giá Hạng VIP} - \text{Giảm giá Voucher}\big) + \text{Phí vận chuyển}$$

- **Tầng 1 (Nội thành Hà Nội, TP.HCM, Đà Nẵng):** `0₫` (Miễn phí).
- **Tầng 2 (Ngoại thành Hà Nội, TP.HCM, Đà Nẵng):** `15.000₫`.
- **Tầng 3 (Đô thị loại I & Tỉnh vệ tinh):** Hải Phòng, Cần Thơ (Nội thành `15.000₫` / Ngoại thành `25.000₫`); Bắc Ninh, Hưng Yên, Bình Dương, Đồng Nai (`20.000₫` toàn tỉnh).
- **Tầng 4 (Liên tỉnh — 54 tỉnh/thành còn lại):** `35.000₫` (`delivery_fee_flat`).
- **Đặc quyền VIP:** Miễn phí `0₫` kèm nhãn `Miễn phí (VIP ...)` khi đạt ngưỡng `tier.isFreeShipping(subtotal)`.

#### 2. Tóm tắt 5 Kịch bản Kiểm thử E2E Trọng tâm (24 Bước Nghiệp vụ)
| Mã Kịch bản | Tên Kịch bản E2E | Số bước | Trọng tâm kiểm chứng đa nền tảng (Web ↔ Mobile) |
|:---:|:---|---:|:---|
| **E2E-01** | **Đặt đơn COD + Địa chỉ 63 Tỉnh/TP & Phí ship 4 tầng** | 7 bước (`1.1–1.7`) | Chọn biến thể SP → thêm giỏ hàng (hoặc Mua ngay tách biệt giỏ) → kiểm thử cascading picker 63 Tỉnh/TP → Quận/Huyện (tìm kiếm không dấu, tự xóa quận cũ khi đổi tỉnh) → đối chiếu chính xác 4 mức phí ship (`0₫ / 15k / 20k–25k / 35k`) → chạy `WriteBatch` nguyên tử với `orderId` (Idempotency Key) tạo đơn COD (`pending`, `unpaid`) + `items` + `history` + xóa các dòng đã mua khỏi giỏ; **`inventory` chưa thay đổi** ở bước checkout; chống bấm đúp nút đặt hàng. |
| **E2E-02** | **Đặt đơn VietQR EMVCo + SePay 4 Kịch bản + Auto-Cancel 15 phút** | 4 bước (`2.1–2.4`) | Áp mã khuyến mãi trên `/cart` đồng bộ sang `/checkout` → bật và validate form Hóa đơn VAT điện tử (MST, tên công ty, địa chỉ, email) → chọn thanh toán VietQR → hiển thị mã QR động EMVCo chính xác từng đồng kèm nút sao chép nhanh STK/Số tiền/Nội dung trên Mobile; kiểm chứng đối soát SePay (chưa chuyển bị chặn bấm giả / chuyển thiếu tự cộng dồn và đổi QR sang số tiền còn thiếu / chuyển đủ / chuyển dư hiện banner hoàn tiền thừa) và tự động hủy đơn sau 15 phút quá hạn trên 4 màn hình (`/qr`, `/orders`, `/order/:id`, `/seller/orders`). |
| **E2E-03** | **Xử lý Đơn hàng Realtime 2 chiều (Mobile Customer ↔ Web Seller/Admin)** | 4 bước (`3.1–3.4`) | Mở song song Mobile (Customer) và Web (Seller): đơn mới (`pending`) hiện tức thì trên `/seller/orders` → Seller duyệt `pending → confirmed` (**giữ chỗ kho: tăng `stock_reserved`, giảm `stock_available`, ghi `stock_movements` loại `reserve`**; Mobile khách tự nhảy Timeline bước 2 và ẩn nút Hủy đơn không cần F5) → `packing` → `shipped` → `delivered` (**trừ thực tế `stock_on_hand` và xả `stock_reserved`, ghi `sale_online`**; đơn COD tự động tạo `payments` trạng thái `paid`, cộng doanh thu `/admin/dashboard` và tự động cập nhật tiến độ hạng VIP trên Mobile). |
| **E2E-04** | **Hủy đơn hàng, Trả hàng 7 ngày & Hoàn tiền (Cancellation & Refund)** | 3 bước (`4.1–4.3`) | (1) Khách tự hủy đơn `pending` chưa TT có lý do → chuyển `canceled` (**tồn kho không đổi** do chưa giữ chỗ) & mở khóa lại lượt dùng Voucher; Seller hủy đơn đã giữ chỗ (`confirmed`/`packing`/`shipped`) → xả `stock_reserved`, hoàn `stock_available` (`release`); (2) Hủy đơn VietQR đã `paid` → giữ `payment_status: 'paid'` với cờ chờ hoàn tiền (`needsRefund`, badge cam trên Web & Mobile) → Seller xác nhận đã hoàn tiền → `refunded` + ghi `payments`; (3) Khách yêu cầu trả hàng/hoàn tiền trong 7 ngày sau `delivered` (`return_requested`) → Seller nhận hàng trả & hoàn tiền (`refunded`, cộng lại `stock_on_hand` & `stock_available`, ghi `stock_movements` loại `return`). |
| **E2E-05** | **Đồng bộ Đa thiết bị & Kiểm soát Tranh chấp Kho 2 Tầng (Pending Oversell)** | 3 bước (`5.1–5.3`) | (1) Thêm địa chỉ mặc định trên Mobile → xuất hiện tức thì trên Web `/checkout` không cần F5; (2) **Tranh chấp tồn kho:** Web và Mobile cùng bấm đặt món hàng cuối cùng (`stock_available = 1`) → cả hai có thể vượt đọc tầng 1 và tạo đơn `pending` qua `WriteBatch`, nhưng khi Seller duyệt đơn đầu tiên (`pending → confirmed`, `stock_reserved +1`, `stock_available` về `0`), đơn thứ hai bị chặn duyệt/báo hết tồn kho an toàn ở tầng 2 (`validateReservableStock`) và bất biến `stock_reserved <= stock_on_hand`, `stock_available >= 0` trong `firestore.rules`, tuyệt đối không âm kho; (3) Admin đổi bảng phí ship trên `/admin/settings` → Mobile áp dụng ngay mức phí mới không cần cài lại app. |

#### 3. Ma trận Nghiệm thu Giao diện Responsive E2E (Web Desktop vs Mobile)
| Khu vực kiểm thử E2E | Tiêu chí nghiệm thu trên Web Desktop (`>= 960px`) | Tiêu chí nghiệm thu trên Mobile (`< 600px` / Android APK) |
|:---|:---|:---|
| **Giỏ hàng (`/cart`)** | Chia 2 cột (Trái: danh sách SP & chọn tất cả; Phải: card Voucher & Tóm tắt đơn hàng). | Dồn 1 cột dọc; thanh **`_MobileCartBottomBar`** ghim đáy hiển thị Tổng thanh toán, Tiền tiết kiệm và nút `Mua hàng (N)`. |
| **Đặt hàng (`/checkout`)** | Stepper 3 bước đầy đủ; bố cục Split `7:5` (Trái: Giao nhận, VAT, Thanh toán; Phải: Tóm tắt & Đặt hàng). | Dồn 1 cột dọc theo thứ tự tự nhiên; nút chọn/thêm địa chỉ dùng `Wrap` không overflow; xác nhận đặt hàng qua thanh đáy cố định. |
| **Hộp thoại Chọn Tỉnh/Quận** | Căn giữa (`maxWidth: 440px, maxHeight: 540px`), ô tìm kiếm tự động focus, lọc không dấu tức thì. | Co giãn vừa chiều ngang điện thoại, cuộn ngón tay mượt, badge `Free ship nội thành` / `Nội thành` / `Ngoại thành` không đè chữ. |
| **Thanh toán VietQR (`/qr-payment`)** | Khung mã QR (`280×330px`) đặt song song bảng thông tin chuyển khoản để khách dùng điện thoại quét trực tiếp từ màn hình máy tính. | Khung mã QR (`240×290px`) căn giữa kèm nút `Sao chép STK`, `Sao chép Số tiền`, `Sao chép Nội dung` để dán trực tiếp vào ứng dụng ngân hàng trên cùng điện thoại. |
| **Chi tiết đơn hàng (`/orders/:id`)** | Timeline 5 bước hiển thị ngang trực quan, bảng sản phẩm rộng rãi đầy đủ cột Đơn giá, Số lượng, Thành tiền. | Timeline và danh sách sản phẩm xếp dọc gọn gàng; các nút `Hủy đơn hàng`, `Mua lại`, `Yêu cầu trả hàng` đạt kích thước chạm tối thiểu (`>= 44px`). |

#### 4. Giải pháp Cô lập Dữ liệu & Giả lập Đối soát SePay khi Kiểm thử E2E
- **Cô lập dữ liệu tồn kho:** Chuẩn bị các mã SKU cố định phục vụ nghiệm thu với `stock_available = 1` (dành riêng cho kịch bản tranh chấp kho `E2E-05`) và `stock_available = 10` (dành cho `E2E-01` đến `E2E-04`).
- **Giả lập 4 kịch bản đối soát SePay không cần chuyển tiền thật:** Khi chạy demo trước Hội đồng hoặc trên môi trường Staging/Local, bật `scripts/sepay_proxy.mjs` với biến môi trường `SEPAY_MOCK_MODE` (`unpaid` | `underpaid` | `exact` | `overpaid`) hoặc tham số `?mock=...`. Proxy tự động sinh payload JSON chuẩn cấu trúc SePay API v2 khớp `orderCode` và `expected` của đơn hàng đang mở trên màn `/qr`, giúp kiểm chứng tức thì cả 4 kịch bản đối soát và tái tạo mã QR bù phần còn thiếu.
