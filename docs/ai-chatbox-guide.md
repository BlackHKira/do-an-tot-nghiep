# Hướng dẫn Triển khai & Sử dụng AI Chatbox (DHHShop)

## 1. Cấu hình `GEMINI_API_KEY` (2 cách)

Hệ thống hỗ trợ 2 cơ chế nạp API Key theo thứ tự ưu tiên sau:

### Cách 1: Cấu hình nóng trên giao diện Admin (Khuyên dùng khi demo)
1. Đăng nhập tài khoản **Admin**.
2. Vào **Quản trị hệ thống → Cấu hình Hệ thống & VietQR → mục Trợ lý Mua sắm AI (`settings/chatbot`)**.
3. Nhập **Google Gemini API Key** (lấy tại [Google AI Studio](https://aistudio.google.com/apikey)).
4. Chọn model mặc định (khuyên dùng `gemini-3.5-flash-lite` hoặc `gemini-3.8-flash`), chỉnh `Temperature` (mặc định `0.4`), `Top-K RAG` (mặc định `5`) và `System Prompt bổ sung` (nếu cần).
5. Bấm **Lưu cấu hình Chatbot** — thay đổi có hiệu lực ngay lập tức trên toàn bộ Web và App Android mà không cần build lại.

### Cách 2: Truyền qua `--dart-define` khi chạy Local hoặc CI/CD
- **Chạy local Web/Android:**
  ```powershell
  flutter run -d chrome --dart-define=GEMINI_API_KEY=your_api_key_here
  ```
- **Trên GitHub Actions (`ci.yml` / `cd.yml`):**
  Vào **Settings → Secrets and variables → Actions → Environment `env`**, khai báo `GEMINI_API_KEY` (trong Secrets hoặc Variables). Pipeline sẽ tự động truyền biến này khi chạy `flutter build web --release` và `flutter build apk --release`.

---

## 2. Hướng dẫn Sử dụng cho Khách hàng

1. Mở ứng dụng Web hoặc Android, bấm vào nút **Trợ lý mua sắm AI** ở góc dưới bên phải màn hình (`ChatFab`).
2. Chọn nhanh một trong các câu hỏi gợi ý sẵn hoặc nhập câu hỏi tự nhiên, ví dụ:
   - *"Tư vấn laptop gaming dưới 25 triệu"*
   - *"So sánh iPhone và Samsung"*
   - *"Chính sách bảo hành và đổi trả 7 ngày thế nào?"*
   - *"Phí giao hàng bao nhiêu?"*
3. Bấm biểu tượng **Cuộc trò chuyện mới** trên thanh tiêu đề khung chat để xoá ngữ cảnh cũ và bắt đầu phiên tư vấn mới.

---

## 3. Vận hành, Giám sát & Xử lý Sự cố

| Tình huống | Biểu hiện | Cơ chế xử lý của hệ thống |
|---|---|---|
| **Chưa nhập API Key** | Trả về hướng dẫn cấu hình key | `GeminiChatService` phát hiện key rỗng trước khi gọi HTTP, nhắc Admin vào trang cấu hình hoặc truyền `--dart-define`. |
| **Admin bật bảo trì (`enabled = false`)** | Thông báo tạm đóng bảo trì | Trả lời lịch sự kèm số **Hotline** lấy từ `settings/store`. |
| **Model chính quá tải (`503` / `429` / Timeout 18s)** | Phản hồi chậm hơn 1–2s | Tự động chuyển qua danh sách model dự phòng (`gemini-3.5-flash-lite` → model cấu hình → `gemini-3.8-flash` → `gemini-3.1-flash-lite`). |
| **Mất mạng / Hết toàn bộ quota** | Không gọi được Gemini API | Tự động kích hoạt `RagKnowledgeService.buildLocalFallbackReply` để trả về sản phẩm/chính sách thật từ kho. |
| **API Key sai / bị khoá (`400` / `403`)** | Báo lỗi xác thực key | Không retry vô ích; trả thông báo lỗi xác thực để Admin kiểm tra lại key. |

---

## 4. Kiểm thử Tích hợp AI Chatbox

Chạy bộ kiểm thử tích hợp luồng **RAG + Prompt + Multi-Model Failover + Fallback** bằng lệnh:
```powershell
flutter test test/ai_chatbox_integration_test.dart test/chat_panel_test.dart
```
