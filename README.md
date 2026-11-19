# DHHShop — Ứng dụng Bán hàng Đồ điện tử Đa nền tảng & Trợ lý Mua sắm AI

> **Đồ án tốt nghiệp:** *Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)*

**DHHShop** là hệ thống thương mại điện tử bán lẻ thiết bị công nghệ (**200 sản phẩm thuộc 11 danh mục**) xây dựng trên **Flutter (Web & Android)** và **Firebase (Authentication, Cloud Firestore, Security Rules, Hosting)**, tích hợp **Trợ lý Mua sắm AI (Google Gemini + RAG)**, thanh toán **COD & VietQR (đối soát SePAY)**, và quy trình **Huỷ đơn / Đổi trả 7 ngày / Hoàn tiền**.

---

## 1. Tính năng nổi bật theo 3 Phân hệ

### Khách hàng (Customer Storefront)
- **Catalog & Tìm kiếm:** 200 sản phẩm thật chia theo 11 danh mục, thông số kỹ thuật (`specs`), tuỳ chọn biến thể (`Màu sắc`, `RAM`, `SSD`...), tìm kiếm tiếng Việt bỏ dấu, bảng so sánh sản phẩm.
- **Giỏ hàng, Mua ngay, Voucher & Hạng VIP:**
  - Chọn từng biến thể, **Mua ngay** đi thẳng tới Checkout.
  - Áp dụng **Mã giảm giá (`settings/vouchers`)** với cơ chế **giới hạn 1 lần/tài khoản** (tự động hoàn lại mã nếu đơn bị huỷ).
  - Tự động tính chiết khấu & freeship theo **Hạng thành viên VIP (`CustomerTier`)** và hỗ trợ yêu cầu xuất **Hoá đơn VAT**.
- **Thanh toán VietQR & Đối soát SePAY:** Sinh mã QR EMVCo (Napas 247), tự động đối soát giao dịch qua **SePAY API** (polling 4s/lần + nút kiểm tra ngay).
- **Huỷ đơn, Đổi trả 7 ngày & Hoàn tiền:**
  - Huỷ đơn chưa thanh toán ngay tại màn QR hoặc Chi tiết đơn.
  - Huỷ đơn đã chuyển khoản → nhập TK ngân hàng nhận hoàn tiền (`Chờ hoàn tiền` → `Đã hoàn tiền`).
  - Trong vòng **7 ngày** kể từ khi nhận hàng (`delivered_at`): gửi yêu cầu trả hàng & hoàn tiền; quá 7 ngày hệ thống tự động khoá hoàn trả.
- **Trợ lý Mua sắm AI (Chatbot RAG):** Tư vấn theo trần ngân sách (*"laptop gaming dưới 25 triệu"*), kiểm tra tồn kho thực tế 0ms từ bộ nhớ đệm, tự động chuyển model dự phòng và fallback nội bộ khi mất mạng.

### Người bán (Seller Hub)
- Quản lý sản phẩm, thông số, biến thể & tồn kho tách biệt (`inventory` + `stock_movements`).
- Xử lý đơn hàng theo quy trình `pending → confirmed → packing → shipped → delivered → completed`:
  - Chặn duyệt nhầm đơn VietQR khi chưa thanh toán.
  - Tự động giữ chỗ kho (`reserve`), xuất kho (`sale_online`), giải phóng kho (`release`) và cộng lại kho khi nhận hàng trả 7 ngày (`return`).
- Thống kê doanh thu thực thu (tự động loại trừ đơn huỷ & đơn hoàn tiền), tách riêng COD / VietQR.

### Quản trị viên (Admin Control Center)
- Quản lý người dùng, phân quyền RBAC (`customer` / `seller` / `admin`) & **Hồ sơ Khách hàng 360°**.
- Quản lý danh mục, chi nhánh, nội dung & duyệt phát hành **Hoá đơn GTGT (VAT)**.
- Cấu hình nóng cửa hàng, VietQR, SePAY, Voucher và **AI Chatbot (`settings/chatbot`)**.
- **Can thiệp khẩn cấp Break-Glass** & tra cứu nhật ký bất biến **`audit_logs`**.

---

## 2. Cấu trúc Dự án

```text
lib/
├── core/          # Router (RouteGuard), Theme, Format, CustomerTier, RevenueCalculator, VietQR, SePAY
├── models/        # Order, Product, Cart, VoucherSettings, ChatbotSettings, StoreSettings...
├── repositories/  # CatalogRepository, OrderRepository, SellerRepository, AdminRepository
└── features/
    ├── auth/      # Đăng nhập, Đăng ký, Quên/Đặt lại mật khẩu
    ├── catalog/   # Trang chủ, Danh mục, Chi tiết sản phẩm
    ├── cart/      # Giỏ hàng, Checkout, Màn hình VietQR & Đặt hàng thành công
    ├── orders/    # Danh sách đơn, Chi tiết đơn (Huỷ đơn & Đổi trả 7 ngày)
    ├── chat/      # ChatController, GeminiChatService, RagKnowledgeService, ChatPanel/Screen
    ├── seller/    # Seller Hub (Sản phẩm, Kho, Đơn hàng, Doanh thu)
    └── admin/     # Admin Control Center (Users 360°, VAT, Break-Glass, Settings, Audit Log)
docs/              # Tài liệu thiết kế đề tài, kiến trúc AI Chatbox, hướng dẫn & nguồn ảnh
test/              # 269+ Unit, Widget & Integration tests
tests/             # Firestore Security Rules test suite (Firebase Emulator)
```

---

## 3. Hướng dẫn Cài đặt & Chạy Local

### Yêu cầu môi trường
- **Flutter:** `3.47.5` (Dart `3.13.4`)
- **Java:** JDK 21 (khi build Android với Gradle `8.14` & AGP `8.11.1`)
- **Node.js:** `>= 20` (chạy kiểm thử Firestore Rules & proxy SePAY local nếu cần)

### Chạy ứng dụng
```powershell
flutter pub get

# Chạy bản Web trên Chrome
flutter run -d chrome --dart-define=GEMINI_API_KEY=YOUR_KEY

# Hoặc build & chạy Android trên Emulator
flutter build apk --debug
flutter run
```

### Chạy kiểm thử tự động
```powershell
# Phân tích tĩnh toàn bộ mã nguồn
flutter analyze

# Chạy toàn bộ unit, widget & integration tests
flutter test

# Chạy kiểm thử tích hợp AI Chatbox & RAG
flutter test test/ai_chatbox_integration_test.dart test/chat_panel_test.dart
```

---

## 4. Tài liệu Kỹ thuật Chi tiết

- [Đề tài tổng thể (đồng bộ theo hệ thống thực tế)](docs/de-tai-tong-the.md)
- [Phân tích yêu cầu & Thiết kế luồng giao tiếp AI Chatbox](docs/ai-chatbox-architecture.md)
- [Hướng dẫn triển khai & sử dụng AI Chatbox](docs/ai-chatbox-guide.md)
- [Nguồn ảnh sản phẩm & giấy phép](docs/nguon-anh.md)
