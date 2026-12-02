// lib/core/app_config.dart
// Cấu hình runtime ghi được bằng `--dart-define`, không cần sửa mã nguồn.
//
// Mọi giá trị đều có `defaultValue` hợp lệ để `flutter run` / `flutter build web`
// chạy được không cần truyền tham số nào.

/// Nơi Firebase gửi khách tới sau khi bấm link "đặt lại mật khẩu" trong email.
///
/// Mặc định trỏ về hosting production. Khi phát triển thì trỏ về server local:
/// ```powershell
/// flutter run -d web-server --web-port 8080 `
///   --dart-define=RESET_CONTINUE_URL=http://localhost:8080/
/// ```
///
/// Vài điều cần biết về giá trị này:
///   • **Phải là URL tuyệt đối.** Firebase nối thêm `?oobCode=...` vào sau.
///   • **Phải có trong Authorized domains** trên Firebase Console
///     (Authentication → Settings), nếu không Firebase trả `unauthorized-domain`
///     và không gửi email. `localhost` thường đã có sẵn.
///   • App dùng **hash routing** (không bật `usePathUrlStrategy`), nên link về
///     `https://site/?oobCode=...` sẽ khởi động app ở vị trí `/`. `router.dart`
///     bắt `oobCode` trong `Uri.base` rồi chuyển sang `/reset-password`.
///   • Link hết hạn sau 1 giờ và chỉ dùng một lần.
const String resetContinueUrl = String.fromEnvironment(
  'RESET_CONTINUE_URL',
  defaultValue: 'https://hddshop-bea07.web.app/',
);

/// Key Gemini để Chatbot sinh câu trả lời. Truyền bằng `--dart-define`:
/// ```powershell
/// flutter run --dart-define=GEMINI_API_KEY=xxxx
/// ```
/// Rỗng thì Chatbot fallback rule-based, không gọi LLM — vẫn trả lời được
/// nhưng không đủ "thông minh" (xem GĐ3.1).
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

/// Model Gemini dùng khi Chatbot gọi LLM.
const String geminiModel = String.fromEnvironment(
  'GEMINI_MODEL',
  defaultValue: 'gemini-3.8-flash',
);