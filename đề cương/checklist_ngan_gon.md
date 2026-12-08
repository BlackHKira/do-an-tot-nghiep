# CHECKLIST ĐỒ ÁN TỐT NGHIỆP

> **Sinh viên:** Đặng Huy Hoàng — 2251162014 — 64HTTT2  
> **GVHD:** TS. Đỗ Oanh Cường  
> **Đề tài:** Ứng dụng bán hàng đồ điện tử đa nền tảng Flutter + Chatbot AI  
> `[ ]` Chưa &nbsp;|&nbsp; `[-]` Đang làm &nbsp;|&nbsp; `[x]` Xong

---

## 📋 Quy tắc làm việc

- [x] Git: nhánh từ `main`, tên rõ nghĩa; commit tiếng Việt; PR ≤ 10 dòng mô tả
- [x] Chạy test xanh 100% trước khi commit
- [x] Không commit `.env`, `key.json`, API key lên repo public

---

## GIAI ĐOẠN 1 — Khảo sát, Phân tích & Thiết kế (Tuần 1–3) [x] HOÀN THÀNH

### 1.1 Khảo sát & Đặc tả yêu cầu
- [x] Khảo sát bài toán cửa hàng bán lẻ đồ điện tử vừa và nhỏ (`khao_sat_bai_toan_thuc_te.md`)
- [x] Xác định phạm vi MVP (1 cửa hàng, tự vận hành, không shipper ngoài)
- [x] Phân tích luồng nghiệp vụ 3 vai trò: Khách hàng / Người bán / Quản trị viên
- [x] Hoàn thiện tài liệu đặc tả yêu cầu & thiết kế tổng thể (`de-tai-tong-the.md`)

### 1.2 Thiết kế kiến trúc & Công nghệ
- [x] Kiến trúc Serverless trên Firebase Spark (Auth, Firestore, Hosting)
- [x] Cấu trúc thư mục Flutter chuẩn + cài Riverpod & go_router

### 1.3 Thiết kế dữ liệu Firestore
- [x] `users/{uid}` — thông tin cá nhân, role (`customer`, `seller`, `admin`)
- [x] `products/{id}` — tên, danh mục, thông số, giá, ảnh base64
- [x] `inventory/{id}` — tồn kho, **tách riêng** khỏi products
- [x] `carts/{uid}` — giỏ hàng realtime
- [x] `orders/{key}` — đơn hàng, snapshot giá, trạng thái
- [x] `audit_logs` — nhật ký thao tác nhạy cảm
- [x] Viết seed script khởi tạo dữ liệu mẫu

---

## GIAI ĐOẠN 2 — Phát triển Flutter & Firebase (Tuần 4–9) [x] HOÀN THÀNH

### 2.1 Firebase & Xác thực
- [x] Cấu hình Firebase SDK cho Flutter (Web + Android)
- [x] Màn hình Đăng ký / Đăng nhập (Email & Password)
- [x] Route Guard (go_router) theo role: guest / customer / seller / admin
- [x] Quản lý phiên: đăng xuất, tự phục hồi phiên

### 2.2 Giao diện Khách hàng
- [x] Trang chủ & danh mục sản phẩm (lọc, tìm kiếm)
- [x] Trang chi tiết sản phẩm (thông số, giá, Thêm giỏ / Mua ngay)
- [x] Giỏ hàng realtime (cập nhật SL, xóa, kiểm tra tồn kho)
- [x] Checkout: địa chỉ, COD hoặc VietQR, render mã QR động
- [x] Firestore Transaction giữ chỗ kho khi đặt đơn (chống race condition)
- [x] Lịch sử đơn hàng & theo dõi trạng thái

### 2.3 Giao diện Người bán
- [x] Thêm / sửa sản phẩm, upload ảnh nén base64 (`seller_products_screen.dart`)
- [x] Quản lý tồn kho: xem, nhập kho, cảnh báo hết hàng (`seller_inventory_screen.dart`)
- [x] Quản lý đơn hàng realtime: duyệt, cập nhật trạng thái, xác nhận VietQR (`seller_orders_screen.dart`)

### 2.4 Giao diện Quản trị viên
- [x] Danh sách tài khoản, phân quyền / khóa tài khoản (`admin_users_screen.dart`)
- [x] Xem Audit Logs thao tác nhạy cảm (`admin_audit_logs_screen.dart`)
- [x] Dashboard: doanh thu, đơn hàng, sản phẩm bán chạy (`admin_dashboard_screen.dart`)

### 2.5 Security Rules & Test
- [x] Viết `firestore.rules`: phân quyền theo role, chặn sửa price/status lậu
- [x] Test Rules trên Firebase Local Emulator Suite (guest / customer / seller / admin)
- [x] Test transaction khi 2 user cùng đặt sản phẩm cuối cùng

---

## GIAI ĐOẠN 3 — Chatbot AI & CI/CD (Tuần 10–12) [x] HOÀN THÀNH

### 3.1 Chatbot Gemini + RAG
- [x] Kết nối Gemini API an toàn (API key qua `--dart-define`)
- [x] Trích xuất dữ liệu sản phẩm + tồn kho realtime từ cache 0ms (`RagKnowledgeService`)
- [x] RAG client-side: Lọc ngân sách Regex + Chấm điểm từ khóa tiếng Việt không dấu + Tồn kho từ cache 0ms → Top sản phẩm → Prompt
- [x] System Prompt: vai trò tư vấn, không bịa giá/thông số, gợi ý thay thế phù hợp
- [x] Chat UI: văn bản, Quick Prompts, Product Card kèm nút Xem / Thêm giỏ

### 3.2 CI/CD GitHub Actions
- [x] Workflow CI: `flutter analyze` → `flutter test` → Security Rules test (Emulator) (`.github/workflows/cicd.yml`)
- [x] Workflow CD: build web release → deploy Firebase Hosting khi đẩy tag (`stag_*` / `prod_*`) (`.github/workflows/cicd.yml`)
- [x] Build APK release → lưu artifact trên GitHub (`.github/workflows/cicd.yml`)

---

## GIAI ĐOẠN 4 — Kiểm thử, Tối ưu & Bảo vệ (Tuần 13–16) [x] HOÀN THÀNH

### 4.1 Kiểm thử
- [x] E2E luồng khách: Tìm sản phẩm → Chat AI → Giỏ hàng → Đặt đơn COD/VietQR
- [x] E2E luồng seller: Nhận đơn realtime → Duyệt → Tồn kho tự động trừ
- [x] E2E luồng admin: Phân quyền → Kiểm tra Audit Log
- [x] Kiểm thử đa nền tảng: Web (Chrome, Edge) & Android (thật / máy ảo)
- [x] Kiểm thử mất mạng, Gemini API timeout / hết quota

### 4.2 Tối ưu hóa
- [x] Tối ưu kích thước build Web & APK
- [x] Tối ưu tải ảnh base64 & caching client
- [x] Rà soát UX: font, màu sắc, responsive web/mobile

### 4.3 Báo cáo & Bảo vệ
- [x] Viết báo cáo Ch.1–5 (Giới thiệu, Lý thuyết, Thiết kế, Hiện thực, Kiểm thử)
- [x] Slide súc tích, nêu bật kỹ thuật: Serverless, RAG, Transaction, CI/CD
- [x] Kịch bản demo trực tiếp (mua hàng, AI tư vấn, seller duyệt đơn, pipeline)
- [x] Nộp quyển báo cáo cho GVHD & Bộ môn nghiệm thu

---

## 🎯 Tiêu chí nghiệm thu

| Hạng mục | Tiêu chí | ✓ |
|:---|:---|:---:|
| Kiến trúc BaaS | Nắm vững Firestore, Flutter, Gemini, RAG, CI/CD | [x] |
| Đa nền tảng | 1 mã nguồn chạy Web & Android, giao diện mượt | [x] |
| Nghiệp vụ bán hàng | Giỏ hàng, đặt đơn COD/VietQR, tồn kho qua Transaction | [x] |
| Phân quyền 3 vai trò | Security Rules bảo mật: customer / seller / admin | [x] |
| Chatbot AI | Gemini + RAG: nhanh, chính xác, không hallucination | [x] |
| CI/CD | Pipeline tự động: test → build → deploy Hosting | [x] |
| Báo cáo & Demo | Đúng chuẩn, slide chuyên nghiệp, demo sẵn sàng | [x] |
