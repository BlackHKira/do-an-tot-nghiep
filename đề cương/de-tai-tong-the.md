# ĐỀ TÀI TỔNG THỂ (ĐÃ ĐỒNG BỘ THEO HỆ THỐNG THỰC TẾ DHHSHOP)

## Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)

---

## 1. Đánh giá tổng thể

Đề tài **hoàn chỉnh, sát thực tế và đã được hiện thực hoá đồng bộ từ giao diện, nghiệp vụ đến bảo mật Cloud**:

- Bài toán nghiệp vụ rõ ràng, có ý nghĩa thực tế: cửa hàng thiết bị công nghệ & điện tử (**DHHShop**) bán **trực tuyến qua ứng dụng đa nền tảng (Mobile Android & Web)** trên cùng một hệ thống, với **một kho hàng tập trung (200 sản phẩm thuộc 11 danh mục), tồn kho cập nhật thời gian thực** — sát với mô hình bán lẻ điện tử hiện đại.
- **Chatbot tư vấn khách hàng (Trợ lý mua sắm AI)** là điểm nhấn khác biệt và dễ demo: hỏi-đáp về sản phẩm (thông số, giá, hàng còn không, lọc theo trần ngân sách như *"dưới 25 triệu"*, so sánh, chính sách bảo hành/đổi trả) dựa trên chính catalog & tồn kho thật — chạy bằng **Google Gemini REST API** kết hợp kỹ thuật **RAG (Retrieval-Augmented Generation)**, cơ chế **Multi-Model Failover** và **Fallback nội bộ (rule-based)** luôn sẵn sàng.
- Thể hiện **hai trục kỹ thuật liên kết chặt**: nghiệp vụ thương mại điện tử toàn trình (catalog có biến thể + giỏ hàng + voucher 1 lần/TK + hạng thành viên VIP + đơn hàng + kho + xuất hoá đơn VAT + đổi trả/hoàn tiền 7 ngày) + **nền tảng Cloud (Firebase)** với cơ chế **realtime** (trạng thái đơn, đối soát thanh toán, tồn kho) và **DevOps** (GitHub Actions CI/CD, kiểm thử tự động, deploy).
- Phân quyền gọn đúng vận hành thật của một cửa hàng điện tử: **3 vai trò** (`Admin / Seller / Customer`) kiểm chứng chặt chẽ ở cả tầng giao diện (`RouteGuard`) và tầng cơ sở dữ liệu (`firestore.rules`).
- Thanh toán **COD + Chuyển khoản QR ngân hàng (VietQR EMVCo)** tích hợp **đối soát giao dịch tự động qua SePAY API** (kèm chế độ Seller xác nhận thủ công dự phòng) và **quy trình Huỷ đơn / Đổi trả 7 ngày / Hoàn tiền** đầy đủ 4 kịch bản thực tế.
- Phát hành trên **Firebase (Hosting + Cloud Firestore + Authentication — gói Spark free)**, kiểm thử tự động qua **CI/CD GitHub Actions** (`flutter analyze`, `flutter test`, Firestore Emulator Rules test, build Web & Android APK).

---

## 2. Tên đề tài

### Tên đề tài (đầy đủ — đúng đề tài đã chọn)

> **Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)**

### Tên ngắn hơn

> **Ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)**

Tên đề tài thể hiện ba trụ cột:

- **Bán hàng qua ứng dụng đa nền tảng (Flutter):** khách dùng ứng dụng **Android / Web** duyệt catalog 200 sản phẩm điện tử thuộc 11 danh mục, chọn cấu hình/biến thể, thêm giỏ hoặc Mua ngay, áp dụng mã giảm giá (Voucher giới hạn 1 lần/tài khoản) & ưu đãi hạng VIP, checkout COD / VietQR, theo dõi đơn, yêu cầu xuất hoá đơn VAT và yêu cầu đổi trả/hoàn tiền trong 7 ngày theo **thời gian thực** — một mã nguồn Flutter phát hành cho cả hai nền tảng.
- **Chatbot tư vấn khách hàng:** hỏi-đáp tự động về sản phẩm (thông số, giá, tồn kho, lọc ngân sách, chính sách) dựa trên dữ liệu cửa hàng — chạy bằng **LLM API (Google Gemini)** với kỹ thuật **RAG truy xuất tức thời**, có rào chắn chủ đề (Domain Guardrails), tự động chuyển đổi model khi quá tải và fallback nội bộ khi không có key.
- **Cloud (Serverless):** toàn bộ backend vận hành trên **Firebase** (Authentication, Cloud Firestore + Security Rules, Firebase Hosting — gói Spark free) — không phải tự duy trì máy chủ vật lý.

---

## 3. Bối cảnh và vấn đề

Cửa hàng bán đồ điện tử (điện thoại, laptop, PC, linh kiện, màn hình, phụ kiện...) khi vận hành thủ công hoặc dùng các công cụ rời rạc thường gặp các vấn đề:

- **Kênh bán trực tuyến với nhiều người phụ trách tách rời:** cùng một mặt hàng dễ bị bán trùng, kho không khớp → **bán nhưng không có hàng**, giao trễ, khách phàn nàn.
- **Tồn kho cập nhật tay / cuối ngày:** hết hàng trên web vẫn hiển thị để đặt; hoặc khi đơn bị huỷ / khách trả hàng trong 7 ngày thì tồn kho không được giải phóng / hoàn nhập kịp thời.
- **Khách mua đồ điện tử ngại vì thiếu thông tin tư vấn tức thời:** cần hỏi máy nào phù hợp tầm giá (*"laptop gaming dưới 25 triệu"*), so sánh cấu hình, kiểm tra còn hàng không, chính sách đổi trả 7 ngày thế nào — hỏi nhân viên thì phải chờ giờ hành chính.
- **Đơn online đặt xong không rõ trạng thái & quy trình huỷ/hoàn tiền mập mờ:** khi khách đã chuyển khoản nhưng đổi ý huỷ đơn, hoặc nhận hàng rồi muốn hoàn trả trong 7 ngày thì không có luồng ghi nhận tài khoản ngân hàng nhận hoàn tiền và theo dõi trạng thái hoàn tiền minh bạch.
- **Đối soát chuyển khoản thủ công mất thời gian:** khách chuyển khoản VietQR xong phải chụp màn hình gửi chờ nhân viên kiểm tra; hoặc nhân viên duyệt nhầm đơn chuyển khoản khi khách chưa thanh toán.
- **Báo cáo doanh thu tính tay dễ sai lệch:** gộp nhầm cả các đơn đã huỷ hoặc đã hoàn tiền vào doanh thu thực thu.

**Giải pháp của đề tài (DHHShop):** Xây dựng hệ thống thương mại điện tử tập trung với **1 kho thống nhất + 1 ứng dụng đa nền tảng Flutter (Android & Web)**, luồng đặt hàng / đối soát thanh toán VietQR – SePAY / giao hàng / đổi trả 7 ngày & hoàn tiền cập nhật **thời gian thực**, tích hợp **Trợ lý Mua sắm AI (Gemini + RAG)** tư vấn 24/7 dựa trên tồn kho thật, vận hành cùng quy trình **DevOps CI/CD trên GitHub Actions & Firebase**.

---

## 4. Mục tiêu của hệ thống

1. **Quản trị cấu hình tập trung (`settings/*`):**
   - `settings/store`: thông tin cửa hàng, giờ mở cửa, phí giao mặc định, tài khoản ngân hàng nhận VietQR và khoá kết nối đối soát SePAY.
   - `settings/chatbot`: bật/tắt Trợ lý AI, cấu hình model (`gemini-2.5-flash`, `gemini-2.5-flash-lite`...), chỉnh `temperature`, `ragTopK` và `systemPrompt` bổ sung *(Gemini API Key tách riêng sang `secrets/integrations`)*.
   - `settings/vouchers`: quản lý chiến dịch mã khuyến mãi (giới hạn mỗi tài khoản sử dụng 1 lần/mã).
   - `settings/operations` & `delivery_zones`: bật/tắt phương thức thanh toán (COD / VietQR) và cấu hình phí giao theo từng quận/thành phố.
2. **Catalog điện tử công khai (200 sản phẩm / 11 danh mục):** danh mục, sản phẩm (giá, mô tả Markdown, **thông số kỹ thuật `specs`**, **nhóm tuỳ chọn biến thể `options`** như Màu sắc/RAM/SSD, **ảnh sản phẩm nén base64 / asset**), bật/tắt sản phẩm + **số tồn hiển thị realtime**.
3. **Tài khoản khách hàng & Hạng thành viên (`CustomerTier`):** đăng ký / đăng nhập / quên mật khẩu (Firebase Auth), sổ địa chỉ giao hàng, lịch sử đơn hàng, tự động xếp hạng VIP (Thành viên, Bạc, Vàng, Kim Cương) theo chi tiêu hợp lệ.
4. **Giỏ hàng thông minh + Mua ngay + Checkout:** gom nhóm sản phẩm cha – biến thể con, kiểm soát trần tồn kho, chọn mã Voucher (chặn mã đã dùng), tính ưu đãi hạng VIP & phí giao theo vùng, yêu cầu xuất **Hoá đơn GTGT (VAT)**, chọn COD hoặc Chuyển khoản VietQR.
5. **Đơn online & Quản lý tồn kho chuẩn xác:** workflow `pending → confirmed → packing → shipped → delivered → completed` (+ `canceled` có lý do), tách biệt `payment_status` (`unpaid | paid | refunded`), lịch sử chuyển trạng thái `orders/{id}/history` và **vòng đời tồn kho chặt chẽ (`reserve` khi Seller duyệt đơn → `sale_online` deduct khi giao thành công → `release` khi huỷ đơn đã duyệt → `return` cộng lại kho khi nhận hàng trả trong 7 ngày)**.
6. **Thanh toán & Đối soát tự động:**
   - **COD:** thu tiền mặt khi giao hàng (`delivered`).
   - **VietQR (Napas 247):** sinh mã QR EMVCo theo đúng số tiền và nội dung `DHH<mã đơn>`, tự động đối soát giao dịch qua **SePAY API** (hoặc Seller xác nhận thủ công); **chặn duyệt đơn VietQR khi đơn vẫn đang `Chưa thanh toán`**.
7. **Cơ chế Huỷ đơn, Đổi trả 7 ngày & Hoàn tiền toàn diện (4 trường hợp):**
   - **TH0 (Chưa thanh toán):** cho phép huỷ đơn ngay trên màn hình QR hoặc Chi tiết đơn; chặn Seller duyệt nhầm đơn VietQR chưa thanh toán.
   - **TH1 (Đã chuyển khoản `paid` nhưng huỷ trước khi giao):** thu thập thông tin Ngân hàng / Số TK / Chủ TK của khách → chuyển trạng thái **`Đã huỷ • Chờ hoàn tiền`** → Seller chuyển khoản hoàn tiền và bấm **`Xác nhận đã hoàn tiền`** (`payment_status = refunded`).
   - **TH2 (Đơn COD hoặc chưa chuyển khoản `unpaid` bấm huỷ):** chỉ cần chọn/nhập lý do huỷ → **`Đã huỷ • Huỷ khi chưa TT`** (không phát sinh hoàn tiền, tự động mở khoá lại voucher đã dùng).
   - **TH3 (Đã nhận hàng `delivered`/`completed` — Chính sách hoàn trả 7 ngày):**
     - **Trong vòng 7 ngày kể từ `delivered_at`:** khách gửi yêu cầu trả hàng & hoàn tiền kèm STK nhận hoàn tiền → **`Trả hàng • Chờ hoàn tiền`** → Seller bấm **`Nhận hàng trả & Hoàn tiền`** sẽ tự động **cộng lại tồn kho (`return`)**, chuyển `payment_status = refunded` và **trừ khỏi doanh thu thực thu**.
     - **Quá 7 ngày kể từ `delivered_at`:** hệ thống tự động khoá nút hoàn trả, thông báo hết hạn 7 ngày đổi trả (chỉ áp dụng bảo hành chính hãng), doanh thu được chốt cố định.
8. **Chatbot tư vấn khách hàng (Gemini + RAG):** truy xuất sản phẩm & tồn kho 0ms từ bộ nhớ đệm + Firestore, lọc theo ngân sách/từ khoá, rào chắn chủ đề nghiêm ngặt, tự động failover giữa các model Gemini và fallback nội bộ khi mất mạng.
9. **Phân quyền RBAC & Quản trị nâng cao:** 3 vai trò (`admin`, `seller`, `customer`) lưu tại `users/{uid}.role`, kiểm tra bằng Security Rules `get()`; Admin có thêm **Hồ sơ Khách hàng 360°**, **Quản lý Hoá đơn VAT**, và **Can thiệp khẩn cấp Break-Glass** (bắt buộc ghi `audit_logs`).
10. **Dashboard doanh thu chính xác & Audit Log:** thống kê doanh thu thực thu (tự động loại trừ đơn `canceled` và `refunded`), tách riêng COD / VietQR, sản phẩm bán chạy, cảnh báo tồn kho thấp + nhật ký kiểm toán bất biến.
11. **Quy trình DevOps CI/CD:** GitHub Actions tự động kiểm tra Firestore Security Rules trên Emulator (49/49 ca pass), `flutter analyze`, `flutter test` (320/320 ca pass, 0 skipped), kiểm thử tích hợp AI Chatbox, deploy Firebase Hosting (hỗ trợ kênh `staging` & `production`) và build Android APK.

---

## 5. Phạm vi đề tài

### 5.1. Phạm vi đã thực hiện trong hệ thống

- **Xác thực & Quản lý người dùng (Firebase Auth):** Đăng ký, đăng nhập, quên mật khẩu / đặt lại mật khẩu cho Khách hàng, Nhân viên (Seller) và Quản trị viên (Admin).
- **Phân quyền 3 vai trò (`admin` / `seller` / `customer`):** Lưu trên `users/{uid}.role`, kiểm tra đồng nhất tại Flutter `RouteGuard` và Firestore Security Rules (`get()`), bảo vệ tài khoản Super Admin gốc.
- **Cấu hình hệ thống động (`settings/*`):**
  - `settings/store` (thông tin cửa hàng, phí ship chuẩn, tài khoản ngân hàng VietQR)
  - `settings/chatbot` (bật/tắt AI, model, temperature, top-K RAG, custom system prompt)
  - `secrets/integrations` (tách riêng các khóa tích hợp nhạy cảm như SePAY API key / Gemini API key với rule `allow read, write: if isAdmin();` — chỉ Admin đã xác thực được đọc/ghi trên trang cấu hình, chặn hoàn toàn Guest/Customer/Seller; đồng thời `settings/sepay_feed` yêu cầu `signedIn()` để khách vãng lai không đọc được danh sách giao dịch)
  - `settings/vouchers` (chiến dịch mã giảm giá, đơn tối thiểu, giới hạn 1 lần/tài khoản)
  - `settings/operations` (bật/tắt COD, VietQR, cấu hình vận hành)
  - `delivery_zones` (phí giao hàng theo từng quận/huyện, thành phố).
- **Catalog điện tử 200 sản phẩm / 11 danh mục:**
  - Danh mục sản phẩm (`categories`), sản phẩm (`products`), thông số kỹ thuật (`products/{id}/specs/{key}`), và **nhóm tuỳ chọn biến thể (`options`)** ngay trên sản phẩm (Màu sắc, RAM, SSD... kèm chênh lệch giá).
  - Ảnh sản phẩm chuẩn hoá `500×500` (lưu trong `products.image_data` / `web/assets/products/`), tìm kiếm tiếng Việt bỏ dấu, lọc theo danh mục & sắp xếp giá.
- **Kho hàng tách biệt (`inventory` + `stock_movements`):**
  - Tách hoàn toàn khỏi `products` để đảm bảo bảo mật phân quyền; duy trì 3 chỉ số `stock_on_hand`, `stock_reserved`, `stock_available` được kiểm tra bởi **bất biến hiệu** trong `firestore.rules` (`Δstock_available == Δstock_on_hand − Δstock_reserved`).
  - Ghi nhật ký bất biến `stock_movements` cho mọi thao tác: `purchase` (nhập kho), `reserve` (giữ chỗ khi duyệt đơn), `sale_online` (xuất kho khi giao thành công), `release` (giải phóng giữ chỗ khi huỷ đơn đã duyệt), `return` (nhập hoàn trả khi khách trả hàng trong 7 ngày), `adjustment` (kiểm kê/điều chỉnh).
- **Giỏ hàng, Mua ngay, Voucher 1 lần/TK & Hạng thành viên VIP:**
  - Đồng bộ giỏ hàng (`users/{uid}/carts/active/items/{cartKey}`), hỗ trợ chọn từng biến thể để thanh toán và luồng **Mua ngay** chuyển thẳng tới bước thanh toán.
  - Áp dụng **Mã giảm giá (Voucher)** với cơ chế kiểm tra `usedVoucherCodesProvider`: mỗi tài khoản chỉ được dùng mỗi mã 1 lần (nếu đơn bị huỷ thì mã được mở khoá lại).
  - Tự động tính chiết khấu & miễn phí giao hàng theo **Hạng thành viên (`CustomerTier`)** và hỗ trợ nhập thông tin **Hoá đơn GTGT (VAT)**.
- **Thanh toán COD & VietQR tích hợp SePAY:**
  - Sinh mã VietQR EMVCo chuẩn Napas 247; tự động polling đối soát giao dịch qua **SePAY API** (hoặc bấm kiểm tra ngay / Seller xác nhận thủ công).
  - Màn hình QR có bộ đếm ngược 15 phút, cho phép gia hạn hoặc **Huỷ đơn hàng ngay tại màn hình QR** nếu khách đổi ý, và tự động chuyển trang ngay khi nhận trạng thái `paid`.
- **Quy trình Huỷ đơn, Đổi trả 7 ngày & Hoàn tiền (TH0, TH1, TH2, TH3-A/B):**
  - Xử lý trọn vẹn từ đơn chưa thanh toán, đơn đã chuyển khoản nhưng huỷ trước khi giao, đơn COD huỷ ngay, cho tới đơn đã giao hoàn trả trong vòng 7 ngày (cộng lại kho + hoàn tiền + trừ doanh thu) và tự động khoá hoàn trả khi quá 7 ngày.
- **Trợ lý Mua sắm AI (Gemini API + RAG):**
  - Mở sẵn trên Storefront cho cả khách vãng lai và khách đã đăng nhập.
  - Truy xuất RAG 0ms từ bộ nhớ đệm sản phẩm & tồn kho, hiểu câu hỏi lọc ngân sách (*"dưới 25 triệu"*, *"rẻ nhất"*, *"đắt nhất"*, *"bán chạy"*), có rào chắn chủ đề (Domain Guardrails), Multi-Model Failover và Fallback nội bộ khi mất kết nối.
- **Quản trị Admin & Seller chuyên sâu:**
  - **Seller Hub:** Quản lý sản phẩm (thêm/sửa/xoá/import), quản lý kho & lịch sử biến động, xử lý đơn hàng (chặn duyệt đơn VietQR chưa thanh toán, duyệt đơn, đóng gói, giao hàng, xác nhận hoàn tiền / nhận hàng trả), thống kê doanh thu thực thu.
  - **Admin Control Center:** Tổng quan hệ thống, Quản lý người dùng & Hồ sơ Khách hàng 360°, Quản lý danh mục, Quản lý Hoá đơn VAT, Quản lý chi nhánh/cửa hàng & tuyển dụng, Can thiệp khẩn cấp **Break-Glass**, Cấu hình hệ thống & Nhật ký **Audit Log**.
- **CI/CD & Kiểm thử tự động:**
  - GitHub Actions (`cicd.yml`), kiểm thử Firestore Security Rules trên Emulator (**49/49 ca pass**), **320/320 bài unit, widget & integration test** (0 skipped, gồm cả test responsive mobile, test break-glass, test luồng hoàn tiền 7 ngày, test chọn voucher khi Mua ngay và test tích hợp AI Chatbox).

### 5.2. Các tính năng giới hạn / định hướng mở rộng sau đồ án

- **Cổng hoàn tiền tự động (Payout API ngân hàng):** Khi hoàn tiền (TH1 & TH3-A), hệ thống thu thập STK của khách và cho Seller đối chiếu để chuyển khoản hoàn tiền qua app ngân hàng rồi bấm **"Xác nhận đã hoàn tiền"** / **"Nhận hàng trả & Hoàn tiền"** trên hệ thống (do tài khoản ngân hàng cá nhân/SME không cấp API tự động rút tiền đi).
- **Đơn vị vận chuyển bên thứ ba (GHN / GHTK webhook):** Hiện tại cửa hàng tự điều phối giao hàng (`packing → shipped → delivered`) và tính phí theo bảng `delivery_zones`.
- **Mã vạch / máy quét phần cứng tại quầy POS.**
- **Chatbot tự động đặt đơn / thanh toán hộ:** Để đảm bảo an toàn tài chính, Trợ lý AI chỉ tư vấn sản phẩm, tồn kho và chính sách, không tự ý tạo đơn hàng hay trừ tiền của khách.

---

## 6. Mô hình người dùng và Phân quyền (RBAC)

Hệ thống dùng **phân quyền một chiều**, mỗi tài khoản mang đúng một vai trò tại `users/{uid}.role`:

```text
customer  (mặc định khi đăng ký)   → mua sắm, áp voucher, thanh toán VietQR/COD, yêu cầu đổi trả 7 ngày, chat AI
seller                             → vận hành cửa hàng: sản phẩm, kho, xử lý đơn, đối soát & hoàn tiền, doanh thu
admin                              → quản trị toàn hệ thống, cấu hình, hoá đơn VAT, break-glass, audit log
```

Vai trò lưu tại trường `role` của `users/{uid}`, **không dùng Firebase custom claims**. Security Rules đọc trực tiếp bằng `get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role`; client (`RouteGuard` trong `lib/core/router.dart`) dùng cùng nguồn dữ liệu này để điều hướng và bảo vệ route.

### 6.1. System Admin (`role: admin`)

- Quản lý người dùng (`admin_users_screen.dart`): xem **Hồ sơ Khách hàng 360°** (`customer_360_dialog.dart`), gán quyền `customer` / `seller` / `admin`, khoá/mở khoá tài khoản (bảo vệ tài khoản Super Admin gốc `admin@demo.com`).
- Quản lý danh mục (`admin_categories_screen.dart`), quản lý chi nhánh (`admin_stores_screen.dart`), quản lý nội dung footer & tuyển dụng (`admin_content_screen.dart`).
- **Quản lý Hoá đơn GTGT / VAT (`admin_invoices_screen.dart`):** theo dõi các đơn hàng có yêu cầu xuất hoá đơn công ty, cấp số hoá đơn và duyệt phát hành.
- **Cấu hình hệ thống (`admin_settings_screen.dart`):** cấu hình thông tin cửa hàng, VietQR, SePAY API Token, cấu hình Trợ lý AI Gemini (`settings/chatbot`), và quản lý chiến dịch Voucher (`settings/vouchers`).
- **Can thiệp khẩn cấp Break-Glass (`admin_break_glass_screen.dart`):** cho phép điều chỉnh khẩn cấp giá/tồn kho/trạng thái đơn với điều kiện bắt buộc nhập lý do và ghi trực tiếp vào `audit_logs`.
- **Nhật ký kiểm toán (`admin_audit_logs_screen.dart`):** tra cứu toàn bộ lịch sử thao tác nhạy cảm (bất biến, không ai xoá/sửa được).

### 6.2. Seller (`role: seller`)

- Quản lý sản phẩm (`seller_products_screen.dart`): thêm, sửa, xoá, bật/tắt kinh doanh, cấu hình thông số kỹ thuật (`specs`), nhóm biến thể (`options`), ảnh sản phẩm và import nhanh.
- Quản lý tồn kho (`seller_inventory_screen.dart`): nhập hàng, điều chỉnh tồn kho kèm lý do, xem lịch sử biến động kho (`stock_movements`).
- Xử lý đơn hàng (`seller_orders_screen.dart` & `seller_order_card.dart`):
  - Với đơn VietQR chưa thanh toán: bấm **Đối soát SePAY** hoặc **Xác nhận đã nhận tiền** (hệ thống khoá nút *Duyệt đơn & Trừ kho* khi đơn VietQR chưa thanh toán).
  - Duyệt đơn & giữ chỗ kho (`confirmed`) → Đóng gói (`packing`) → Bàn giao vận chuyển (`shipped`) → Giao thành công & thu COD (`delivered`).
  - Xử lý hoàn tiền: xem STK khách cung cấp trên đơn **`Đã huỷ • Chờ hoàn tiền`** (TH1) hoặc **`Trả hàng (7 ngày) • Chờ hoàn tiền`** (TH3-A), chuyển khoản trả tiền cho khách và bấm **`Xác nhận đã hoàn tiền`** / **`Nhận hàng trả & Hoàn tiền`** (tự động hoàn nhập tồn kho).
- Xem thống kê doanh thu thực thu (`seller_revenue_screen.dart`), tách riêng COD và Chuyển khoản VietQR (đã loại trừ đơn huỷ và đơn hoàn tiền).

### 6.3. Customer (`role: customer` & Khách vãng lai)

- **Khách vãng lai:** duyệt trang chủ, danh mục, tìm kiếm, xem chi tiết sản phẩm, xem 8 trang thông tin chính sách và **trò chuyện với Trợ lý Mua sắm AI**.
- **Customer (đã đăng nhập):**
  - Quản lý hồ sơ cá nhân, theo dõi tiến trình **Hạng thành viên VIP (`CustomerTier`)** và quản lý **Sổ địa chỉ giao hàng**.
  - Thêm sản phẩm (kèm biến thể) vào giỏ hàng hoặc bấm **Mua ngay**, chọn/nhập **Mã khuyến mãi (Voucher — mỗi mã dùng 1 lần/tài khoản)**, yêu cầu xuất **Hoá đơn VAT**.
  - Đặt hàng COD hoặc quét mã **VietQR**, bấm **"Tôi đã CK — Kiểm tra SePAY ngay"** (hoặc hệ thống tự động đối soát 4 giây/lần).
  - **Huỷ đơn hàng** khi đơn đang `Chờ xác nhận` (`pending`):
    - Nếu chưa thanh toán (`unpaid` — COD hoặc VietQR chưa CK): chỉ cần chọn/nhập lý do huỷ (có hỗ trợ huỷ ngay trên màn hình QR).
    - Nếu đã thanh toán (`paid`): nhập lý do huỷ + thông tin TK ngân hàng để nhận hoàn tiền.
  - **Yêu cầu Trả hàng & Hoàn tiền trong vòng 7 ngày** kể từ khi nhận hàng (`delivered_at`):
    - Trong hạn 7 ngày: nhập lý do trả hàng + TK ngân hàng nhận hoàn tiền.
    - Quá hạn 7 ngày: nút trả hàng tự động khoá, hiển thị thông báo chuyển sang chế độ bảo hành chính hãng.

---

## 7. Quy trình nghiệp vụ chính

### 7.1. Quy trình Đặt hàng, Đối soát VietQR/SePAY & Giao hàng

```text
Khách duyệt catalog (200 SP / 11 danh mục) → Chọn biến thể (Màu / RAM / SSD)
        ↓
Thêm vào giỏ hoặc bấm "Mua ngay" → Chọn Voucher (chặn mã đã dùng) + Ưu đãi hạng VIP
        ↓
Checkout: chọn địa chỉ nhận + ghi chú + (tuỳ chọn) thông tin xuất Hoá đơn VAT + chọn COD / VietQR
        ↓
Đặt đơn (idempotencyKey làm docID chống tạo đơn trùng) → Đơn khởi tạo: status = pending, payment_status = unpaid
        ├── [Nếu chọn VietQR]:
        │     • Chuyển tới màn hình Quét mã VietQR (đếm ngược 15 phút, có nút Gia hạn hoặc Huỷ đơn ngay)
        │     • Khách quét QR chuyển khoản với nội dung DHH<8 ký tự đầu mã đơn>
        │     • Hệ thống tự động đối soát qua SePAY API (hoặc khách bấm "Kiểm tra SePAY ngay" / Seller bấm "Đối soát SePAY")
        │     • Khi khớp giao dịch: payment_status → paid (tự động chuyển sang màn Đặt hàng thành công)
        │     • Nếu chưa thanh toán: Seller bị khoá nút "Duyệt đơn & Trừ kho" để tránh giao nhầm đơn chưa thu tiền
        └── [Nếu chọn COD]:
              • Đơn ở trạng thái pending (Chưa thanh toán - Thu hộ COD)
        ↓
Seller bấm "Duyệt đơn & Trừ kho" (status → confirmed):
  • Giữ chỗ tồn kho: stock_reserved += qty, stock_available -= qty (ghi stock_movements: reserve)
        ↓
Seller bấm "Đóng gói xong" (packing) → "Bàn giao vận chuyển" (shipped)
        ↓
Seller bấm "Giao hàng thành công" (delivered, ghi delivered_at = now):
  • Khấu trừ tồn kho chính thức: stock_on_hand -= qty, stock_reserved -= qty (ghi stock_movements: sale_online)
  • Nếu là đơn COD: tự động ghi nhận đã thu tiền mặt (payment_status → paid, tạo bản ghi payments/{orderId})
        ↓
Đơn hàng hoàn tất (delivered / completed) → Tính vào Doanh thu thực thu & Tích luỹ Hạng VIP của khách
```

### 7.2. Quy trình Huỷ đơn, Đổi trả 7 ngày & Hoàn tiền (4 kịch bản)

```text
┌───────────────────────────────────────────────────────────────────────────────────────────┐
│ TH0 & TH2: Đơn CHƯA THANH TOÁN (unpaid — COD hoặc VietQR chưa chuyển khoản)               │
│   • Khách bấm "Huỷ đơn hàng" (tại màn QR hoặc Chi tiết đơn) → Chỉ chọn/nhập Lý do huỷ    │
│   • Đơn chuyển sang: status = canceled, nhãn "Huỷ khi chưa TT"                            │
│   • Không phát sinh hoàn tiền; mã Voucher đã dùng (nếu có) tự động được mở khoá lại       │
├───────────────────────────────────────────────────────────────────────────────────────────┤
│ TH1: Đơn ĐÃ THANH TOÁN (paid) nhưng Huỷ trước khi giao                                    │
│   • Khách bấm "Huỷ đơn hàng này" → Bắt buộc nhập Lý do huỷ + Ngân hàng / STK / Chủ TK     │
│   • Đơn chuyển sang: status = canceled, payment_status = paid → Nhãn "Chờ hoàn tiền"      │
│   • Seller xem STK khách cung cấp, chuyển khoản trả tiền và bấm "Xác nhận đã hoàn tiền"   │
│   • Hệ thống cập nhật: payment_status = refunded ("Đã hoàn tiền") + payments.status       │
├───────────────────────────────────────────────────────────────────────────────────────────┤
│ TH3-A: Đơn ĐÃ NHẬN HÀNG (delivered / completed) & Yêu cầu trả hàng TRONG VÒNG 7 NGÀY     │
│   • Điều kiện: now - delivered_at <= 7 ngày & payment_status == paid                      │
│   • Khách bấm "Yêu cầu trả hàng / Hoàn tiền (còn X ngày)" → Nhập Lý do + STK hoàn tiền   │
│   • Đơn chuyển sang: return_requested = true → Nhãn "Trả hàng • Chờ hoàn tiền"            │
│   • Seller nhận lại hàng, CK hoàn tiền và bấm "Nhận hàng trả & Hoàn tiền":                │
│       1. Kho: Cộng lại tồn kho (stock_on_hand += qty, stock_available += qty,             │
│               ghi stock_movements loại 'return')                                          │
│       2. Tiền: payment_status → refunded ("Đã hoàn tiền"), tự động trừ khỏi Doanh thu     │
├───────────────────────────────────────────────────────────────────────────────────────────┤
│ TH3-B: Đơn ĐÃ NHẬN HÀNG nhưng QUÁ HẠN 7 NGÀY (now - delivered_at > 7 ngày)                │
│   • Hệ thống tự động khoá / ẩn nút yêu cầu trả hàng & hoàn tiền                           │
│   • Hiển thị thông báo: Đã quá hạn 7 ngày đổi trả (chỉ áp dụng bảo hành chính hãng)      │
│   • Tiền đơn hàng & doanh thu được chốt cố định, không hoàn trả                           │
└───────────────────────────────────────────────────────────────────────────────────────────┘
```

### 7.3. Quy trình Trợ lý Mua sắm AI (Gemini REST API + RAG)

```text
Khách mở khung chat Trợ lý AI trên Storefront (ChatPanel / ChatScreen)
        ↓
Nhập câu hỏi hoặc bấm gợi ý nhanh (VD: "Tư vấn laptop gaming dưới 25 triệu")
        ↓
1. Kiểm tra trạng thái cấu hình từ `settings/chatbot` (ChatbotSettingsProvider):
   • Nếu `enabled == false`: trả thông báo tạm bảo trì kèm số Hotline cửa hàng
   • Lấy API Key từ `settings/chatbot.apiKey` (ưu tiên cấu hình nóng bởi Admin) hoặc `--dart-define=GEMINI_API_KEY`
        ↓
2. Truy xuất tri thức RAG tức thời (`RagKnowledgeService.buildRagResult`):
   • Đọc danh sách sản phẩm & tồn kho trực tiếp từ bộ nhớ đệm Riverpod (độ trễ 0ms; fallback Firestore nếu cache rỗng)
   • Phân tích ý định câu hỏi: lọc trần ngân sách ("dưới X triệu"), nhận diện nhu cầu ("rẻ nhất", "đắt nhất", "bán chạy")
   • Chấm điểm khớp từ khoá trên Tên SP (+10), SKU (+8), Danh mục (+6), Mô tả (+2), ưu tiên còn hàng (+1.5) → lấy Top-K sản phẩm
   • Đóng gói `[NGỮ CẢNH NỘI BỘ]` gồm thông tin cửa hàng, chính sách bảo hành/đổi trả 7 ngày/vận chuyển và Top-K sản phẩm kèm giá & số tồn thực tế
        ↓
3. Gọi Google Gemini REST API (`GeminiChatService`) với cơ chế Multi-Model Failover:
   • Đưa `systemInstruction` (Domain Guardrails: xưng hô nhân viên DHHShop, cấm bịa giá/cấu hình, từ chối câu hỏi ngoài lề)
   • Thử tuần tự qua chuỗi model ứng viên (model Admin chọn → `gemini-2.5-flash` → `gemini-2.5-flash-lite` → `gemini-flash-latest`)
   • Nếu toàn bộ model bị quá tải (503/429) hoặc mất mạng → tự động kích hoạt `buildLocalFallbackReply` trả lời trực tiếp từ dữ liệu RAG thật
        ↓
Hiển thị phản hồi tức thời trên khung chat của khách
```

---

## 8. Kiến trúc Dữ liệu Cloud Firestore & Bảo mật (`firestore.rules`)

Dữ liệu trên Cloud Firestore được tổ chức thành **6 nhóm A–F** và được bảo vệ trực tiếp bởi `firestore.rules`:

### 8.1. Nhóm A — Định danh, Phân quyền & Cấu hình (`users`, `settings/*`, `delivery_zones`)
- `users/{uid}`: `email`, `display_name`, `phone`, `role` (`customer | seller | admin`), `is_active`, `is_super_admin`, `created_at`.
  - `users/{uid}/addresses/{addrId}`: sổ địa chỉ giao hàng của khách.
- `settings/{docId}` (riêng `settings/sepay_feed` yêu cầu `signedIn()` để đọc; các doc còn lại công khai đọc, `validSettingsDoc()` cấm ghi key bí mật):
  - `settings/store`: thông tin cửa hàng, phí giao chuẩn, tài khoản ngân hàng VietQR (`bank_id`, `bank_account_no`, `bank_account_name`).
  - `settings/chatbot`: `enabled`, `model`, `temperature`, `rag_top_k`, `system_prompt`.
  - `settings/vouchers`: `enabled`, `items` (danh sách mã khuyến mãi).
  - `settings/operations`: cấu hình bật/tắt COD, chuyển khoản, ngưỡng cảnh báo kho.
  - `settings/catalog` & `settings/footer`: cấu hình danh mục & nội dung chân trang.
  - `settings/sepay_feed`: danh sách giao dịch SePay đã lọc mã đơn `DHH*` và che STK (chỉ `signedIn()` được đọc).
- `secrets/integrations`: `sepay_api_key`, `gemini_api_key` (`allow read, write: if isAdmin();` — tách biệt hoàn toàn khỏi `settings/*`).
- `delivery_zones/{zoneId}`: `city`, `district`, `fee` / `delivery_fee`.

### 8.2. Nhóm B — Catalog điện tử (`categories`, `products`, `specs`)
- `categories/{catId}`: `name`, `sort_order`, `is_active`.
- `products/{productId}`: `name`, `sku`, `price`, `category_id`, `description`, `image_data` (kiểm tra trần `<= 700.000` ký tự trong Rules), `options` (nhóm biến thể), `is_available`, `sort_order`.
  - **Quy tắc bảo mật cốt lõi:** `firestore.rules` cấm tuyệt đối việc ghi các trường `stock_on_hand`, `stock_reserved`, `stock_available` vào document `products` (`!request.resource.data.keys().hasAny(['stock_on_hand', 'stock_reserved', 'stock_available'])`).
- `products/{productId}/specs/{specKey}`: `value` (<= 120 ký tự).

### 8.3. Nhóm C — Kho hàng & Nhật ký biến động (`inventory`, `stock_movements`)
- `inventory/{productId}`: `stock_on_hand`, `stock_reserved`, `stock_available`, `updated_at`.
  - Được bảo vệ bởi hàm `availableFollowsDelta()` trong `firestore.rules`:
    $$\Delta \text{stock\_available} = \Delta \text{stock\_on\_hand} - \Delta \text{stock\_reserved}$$
- `stock_movements/{movementId}`: `product_id`, `type` (`purchase | reserve | sale_online | adjustment | return | release`), `quantity`, `reason`, `actor_id`, `created_at` (chỉ cho phép `create`, cấm `update` và `delete`).

### 8.4. Nhóm D — Giỏ hàng & Đơn hàng (`carts`, `orders`, `items`, `history`)
- `users/{uid}/carts/active` & `items/{cartKey}`: giỏ hàng đồng bộ theo tài khoản.
- `orders/{orderId}` (`orderId` là idempotency key):
  - Trường chính: `user_id`, `status` (`pending | confirmed | packing | shipped | delivered | completed | canceled`), `payment_method` (`cod | bank_transfer`), `payment_status` (`unpaid | paid | refunded`), `subtotal`, `delivery_fee`, `discount_amount`, `total` (bất biến Rules: `total == subtotal + delivery_fee`), `voucher_code`.
  - Trường nhận hàng & VAT: `receiver_name`, `phone`, `address_line`, `district`, `city`, `note`, `invoice_required`, `tax_code`, `company_name`, `company_address`, `invoice_email`, `invoice_issued`, `invoice_number`.
  - Trường huỷ đơn & đổi trả 7 ngày: `cancel_reason`, `canceled_by`, `delivered_at`, `return_requested`, `return_reason`, `return_requested_at`.
  - **Các hàm bảo mật đặc thù trên `orders/{orderId}` trong `firestore.rules`:**
    1. `cancelHasReason()`: bắt buộc mọi thao tác huỷ đơn phải có `cancel_reason` không rỗng và `canceled_by == request.auth.uid`.
    2. `customerConfirmVietQR()`: chỉ cho phép khách cập nhật `payment_status` từ `unpaid` → `paid` trên đơn `bank_transfer` của chính mình khi đối soát thành công, khoá toàn bộ các trường số tiền và trạng thái đơn.
    3. `customerRequestReturn()`: chỉ cho phép chủ đơn gửi yêu cầu trả hàng 1 lần (`return_requested: true`, `return_reason` 1–500 ký tự) khi đơn đang ở `delivered` hoặc `completed` và `payment_status == 'paid'`.
  - **Giải trình đánh đổi bảo mật trên gói Firebase Spark (`customerConfirmVietQR()` & `validOrder()`):** Do hệ thống vận hành trên gói **Firebase Spark (miễn phí, không triển khai Cloud Functions)** nên không có máy chủ webhook trung gian để tự tính tổng tiền đơn hàng từ giỏ hoặc nhận webhook SePay trực tiếp trên server. Vì vậy, kiến trúc chấp nhận để client thực hiện tạo đơn (`validOrder()`) và chuyển `payment_status: 'unpaid' → 'paid'` (`customerConfirmVietQR()`), đi kèm 3 lớp giảm thiểu rủi ro: (1) `validOrder()` ép chặt `total == subtotal + delivery_fee`, `subtotal >= 0`, `delivery_fee >= 0` và `status == 'pending'`; (2) `customerConfirmVietQR()` khóa cứng `diff.affectedKeys().hasOnly(['payment_status', 'updated_at'])`, chỉ cho phép chủ đơn (`customer_id == request.auth.uid`) trên đơn `bank_transfer`/`vietqr` đang `pending`; (3) Seller/Admin luôn kiểm tra biến động số dư thực tế trước khi duyệt đơn (`pending → confirmed`) và `settings/sepay_feed` chỉ cho phép `signedIn()` đọc. Khi nâng cấp lên gói Blaze, toàn bộ `validOrder` và đối soát SePay sẽ chuyển sang Cloud Functions + Webhook.
- `orders/{orderId}/items/{itemKey}`: snapshot tên sản phẩm, biến thể, đơn giá, số lượng tại thời điểm đặt.
- `orders/{orderId}/history/{historyId}`: nhật ký mọi lần chuyển trạng thái đơn, yêu cầu trả hàng và xác nhận hoàn tiền.

### 8.5. Nhóm E — Chứng từ Thanh toán & Hoàn tiền (`payments`)
- `payments/{orderId}` (docID = `orderId` chống ghi nhận thanh toán trùng):
  - `order_id`, `method` (`cod | bank_transfer`), `status` (`pending | paid | refunded`), `amount` (`== order.total`).
  - Với COD (`codHasProof()`): bắt buộc có `cod_collected_amount > 0`, `collected_by == request.auth.uid`, `collected_at == now()`.
  - Khi hoàn tiền (`paid → refunded`): bắt buộc có `refund_reason` không rỗng, `refunded_by`, `refunded_at`.

### 8.6. Nhóm F — Hội thoại Chatbot & Nhật ký Kiểm toán (`chat_conversations`, `audit_logs`)
- `chat_conversations/{convId}` & `messages/{messageId}`: phân quyền riêng tư theo chủ hội thoại và Admin.
- `audit_logs/{logId}`: lưu mọi thao tác quản trị, phân quyền, xuất hoá đơn, hoàn tiền và can thiệp Break-Glass (`allow update, delete: if false` — bất biến tuyệt đối kể cả với Admin).

---

## 9. Bảng Tổng hợp Use-Case (Đã chuẩn hoá theo hệ thống thực tế)

| Mã | Use case | Tác nhân | Mô tả ngắn theo hệ thống thực tế |
|---|---|---|---|
| **UC-01** | Đăng ký / Đăng nhập / Quên mật khẩu | Khách vãng lai, Customer | Xác thực Firebase Auth, tự tạo hồ sơ `users/{uid}` với `role: customer`. |
| **UC-02** | Duyệt danh mục & Tìm kiếm sản phẩm | Tất cả | Duyệt 200 sản phẩm / 11 danh mục, tìm kiếm tiếng Việt bỏ dấu, lọc & sắp xếp. |
| **UC-03** | Xem chi tiết sản phẩm & Chọn biến thể | Tất cả | Xem thông số `specs`, bảng so sánh, chọn biến thể `options`, Thêm vào giỏ hoặc **Mua ngay**. |
| **UC-04** | Quản lý Sổ địa chỉ & Hạng thành viên | Customer | Thêm/sửa/xoá địa chỉ nhận hàng mặc định; xem tiến trình hạng VIP (`CustomerTier`). |
| **UC-05** | Quản lý Giỏ hàng & Mã giảm giá (Voucher) | Customer | Gom nhóm biến thể, chọn món thanh toán, áp dụng Voucher (giới hạn 1 lần/TK). |
| **UC-06** | Checkout, Yêu cầu VAT & Thanh toán VietQR/SePAY | Customer | Tính phí giao theo vùng, chiết khấu VIP + Voucher, nhập thông tin VAT, quét VietQR & đối soát tự động SePAY. |
| **UC-07** | Huỷ đơn hàng (TH0, TH1, TH2) | Customer, Seller | Huỷ ngay tại màn QR hoặc Chi tiết đơn; nếu chưa TT chỉ nhập lý do; nếu đã CK bắt buộc nhập STK nhận hoàn tiền. |
| **UC-08** | Yêu cầu Trả hàng & Hoàn tiền trong 7 ngày (TH3) | Customer | Trong 7 ngày từ `delivered_at`: gửi yêu cầu trả hàng + STK hoàn tiền; quá 7 ngày: hệ thống tự khoá hoàn trả. |
| **UC-09** | Trò chuyện với Trợ lý Mua sắm AI (RAG) | Tất cả | Hỏi đáp cấu hình, lọc ngân sách, kiểm tra tồn kho & chính sách bằng Gemini API + RAG 0ms + Multi-Model Failover. |
| **UC-10** | Quản lý Danh mục sản phẩm | Seller, Admin | Tạo, sửa, sắp xếp thứ tự, ẩn/hiện danh mục và gán sản phẩm vào danh mục. |
| **UC-11** | Quản lý Sản phẩm, Thông số & Biến thể | Seller | CRUD sản phẩm, thông số `specs`, nhóm biến thể `options`, ảnh sản phẩm và import hàng loạt. |
| **UC-12** | Quản lý Tồn kho & Lịch sử biến động | Seller | Nhập hàng, điều chỉnh tồn kho kèm lý do, tra cứu lịch sử `stock_movements`. |
| **UC-13** | Vận hành Đơn hàng, Giao hàng & Thu COD | Seller | Duyệt đơn (giữ chỗ kho `reserve`), đóng gói, giao hàng (khấu trừ kho `sale_online` & thu COD). |
| **UC-14** | Đối soát Thanh toán & Xử lý Hoàn tiền / Nhận hàng trả | Seller | Đối soát SePAY / xác nhận tiền VietQR; hoàn tiền đơn huỷ (TH1) và nhận hàng trả 7 ngày + cộng lại kho (TH3-A). |
| **UC-15** | Cấu hình Hệ thống, VietQR, AI Chatbot & Voucher | Admin | Quản lý `settings/store`, `settings/chatbot`, `settings/vouchers`, `settings/operations`, `delivery_zones`. |
| **UC-16** | Quản lý Người dùng, Phân quyền & Hồ sơ 360° | Admin | Xem Customer 360°, đổi vai trò (`customer/seller/admin`), khoá/mở khoá tài khoản. |
| **UC-17** | Quản lý Hoá đơn VAT, Break-Glass & Audit Log | Admin | Phát hành hoá đơn GTGT, can thiệp khẩn cấp Break-Glass và tra cứu nhật ký `audit_logs`. |
| **UC-18** | Dashboard Thống kê Doanh thu & Vận hành | Admin, Seller | Thống kê doanh thu thực thu (loại trừ đơn huỷ & hoàn tiền), tách COD/VietQR, SP bán chạy, cảnh báo tồn thấp. |

---

## 10. Quy trình DevOps, Kiểm thử & Triển khai (CI/CD)

### 10.1. Pipeline CI & Auto-Staging (`.github/workflows/cicd.yml`)
Tự động kích hoạt trên mọi lần `push` nhánh, `pull_request`, hoặc đẩy Git Tag (`stag_*`, `prod_*`, `v*`):
1. **Job 1 — Security Rules (Firestore Emulator):** Chạy bộ kiểm thử bảo mật `firestore.rules` trên Firebase Emulator Suite với Java 21.
2. **Job 2 — Flutter Analyze, Tests & Web Build:**
   - `flutter analyze`: kiểm tra phân tích tĩnh toàn bộ mã nguồn (0 lỗi / 0 cảnh báo).
   - `flutter test`: chạy **320/320 bài kiểm thử tự động** (0 skipped — Unit test logic hoàn tiền 7 ngày, tính doanh thu, phân hạng VIP, tuỳ chọn biến thể; Widget test giao diện responsive Mobile/Desktop, Break-Glass, Giỏ hàng & Mua ngay chọn Voucher).
   - `Integration Test — AI Chatbox & RAG`: chạy riêng bộ kiểm thử tích hợp toàn luồng `ChatController` → `GeminiChatService` → `RagKnowledgeService` (lọc ngân sách, Multi-Model Failover, Local RAG Fallback, chế độ bảo trì).
   - `flutter build web --release --pwa-strategy=none`: biên dịch bản Web chống dính cache Service Worker (kết hợp `Cache-Control: no-cache, no-store, must-revalidate` trong `firebase.json` và tự gỡ Service Worker cũ trong `web/index.html`) rồi đóng gói artifact `web-build` (lưu 14 ngày).
3. **Job 3 — Auto CD Deploy Staging (`deploy-staging`):** Chỉ chạy khi đẩy tag `stag_*` (VD: `stag_20_11_2026_v05`) và cả Job 1 + Job 2 đều xanh → tự động tải artifact `web-build` từ CI và gọi `scripts/deploy.sh` (`ENV=stg`) đẩy lên **Firebase Hosting Preview Channel (`staging`)**.

### 10.2. Pipeline CD Production & Build Android APK (`.github/workflows/cicd.yml` & `scripts/deploy.sh`)
Kích hoạt chủ động (`workflow_dispatch`) sau khi bản Staging đã được kiểm chứng ổn định:
1. Nhập Tag phát hành có tiền tố `prod_*` (VD: `prod_20_11_v01`) và chọn `env: prod`.
2. CD kiểm tra hợp lệ quy ước Tag, tải đúng artifact `web-build` đã được CI kiểm thử của tag đó và gọi `scripts/deploy.sh` (`ENV=prod`) đẩy lên **Firebase Hosting chính thức (`hddshop-bea07`)**.
3. Job `build-android` build bản cài đặt **Android APK (`app-release.apk`)** trên môi trường Java 21 + Gradle 8.14 + AGP 8.11.1 + Kotlin 2.2.20 và xuất lên GitHub Actions Artifacts.

---

## 11. Kịch bản Demo Bảo vệ Đồ án (10 bước toàn trình)

1. **Trang chủ & Catalog (Khách hàng):** Mở Web / App Android DHHShop → duyệt 11 danh mục (200 sản phẩm thật), xem thông số kỹ thuật, bảng so sánh sản phẩm cùng phân khúc và số tồn kho realtime.
2. **Trợ lý Mua sắm AI (Chatbot RAG):** Mở khung chat AI → hỏi *"Tư vấn laptop gaming dưới 25 triệu"* hoặc *"Chính sách đổi trả 7 ngày thế nào?"* → AI truy xuất RAG 0ms từ kho thật và tư vấn chính xác tên máy, giá bán, số tồn kho.
3. **Mua sắm, Voucher 1 lần/TK & Hạng VIP:** Chọn biến thể sản phẩm → bấm **Mua ngay** hoặc vào **Giỏ hàng** → áp dụng mã giảm giá (thử nhập lại mã đã dùng ở đơn trước để demo hệ thống tự động chặn *"Đã sử dụng 1 lần/TK"*).
4. **Thanh toán VietQR & Đối soát SePAY tự động:** Chọn thanh toán **Chuyển khoản VietQR** → hệ thống sinh mã QR EMVCo kèm nội dung `DHH...` → thực hiện chuyển khoản (hoặc bấm kiểm tra SePAY) → hệ thống tự động nhận diện giao dịch và chuyển đơn sang **`Đã thanh toán`**.
5. **Demo TH0 & TH2 (Huỷ đơn khi chưa thanh toán):** Đặt 1 đơn mới nhưng chưa chuyển khoản → bấm **Huỷ đơn hàng** ngay trên màn hình QR → chỉ cần chọn nhanh lý do huỷ → đơn chuyển sang **`Đã huỷ • Huỷ khi chưa TT`**.
6. **Demo TH1 (Đã chuyển khoản nhưng khách đổi ý Huỷ đơn):** Trên đơn vừa thanh toán và đang `Chờ xác nhận`, khách bấm **Huỷ đơn hàng này** → hệ thống yêu cầu nhập **Lý do huỷ + Ngân hàng / Số TK / Chủ TK nhận hoàn tiền** → đơn chuyển sang **`Đã huỷ • Chờ hoàn tiền`**. Mở kênh **Seller** → bấm **`Xác nhận đã hoàn tiền`** → đơn cập nhật sang **`Đã hoàn tiền`** (`refunded`).
7. **Vận hành Đơn hàng & Kho (Seller):** Với đơn mua thật, Seller bấm **Duyệt đơn & Trừ kho** (`reserve` tồn kho) → **Đóng gói xong** → **Bàn giao vận chuyển** → **Giao hàng thành công** (`deduct` tồn kho chính thức, ghi mốc `delivered_at`).
8. **Demo TH3-A & TH3-B (Đổi trả & Hoàn tiền trong 7 ngày sau khi nhận hàng):**
   - Với đơn vừa nhận hàng (`<= 7 ngày`): Khách bấm **`Yêu cầu trả hàng / Hoàn tiền (còn 7 ngày)`**, nhập lý do + STK nhận hoàn tiền → Seller bấm **`Nhận hàng trả & Hoàn tiền`** → tồn kho tự động **cộng trả lại (`return`)** và tiền đơn hàng chuyển sang **`Đã hoàn tiền`**, đồng thời trừ khỏi doanh thu thực thu.
   - Với đơn đã nhận quá 7 ngày (`> 7 ngày`): Nút trả hàng tự động khoá, hiển thị thông báo hết hạn 7 ngày đổi trả (chỉ áp dụng bảo hành chính hãng).
9. **Quản trị Hệ thống (Admin):** Mở kênh Admin → xem **Dashboard & Tổng quan hệ thống**, mở **Hồ sơ Khách hàng 360°**, duyệt **Hoá đơn VAT**, cấu hình nóng **Trợ lý AI / Voucher**, thử **Can thiệp Break-Glass** và kiểm tra **Nhật ký Audit Log**.
10. **DevOps CI/CD:** Mở tab **GitHub Actions** trình bày quy trình CI/CD theo Tag (`stag_*` tự động deploy Staging → `prod_*` deploy thủ công Production + build Android APK) với 320/320 Flutter tests + 49/49 Rules tests pass (0 skipped).

---

## 12. Đánh giá Hiệu năng, Kiểm thử Chịu tải & Giới hạn Lưu lượng Hệ thống

### 12.1. Kết quả kiểm thử chịu tải đồng thời (10 → 30 → 50 người dùng cùng lúc)
Thực hiện đo đạc trực tiếp trên môi trường Staging (`Firebase Hosting` + `Cloud Firestore`) với 3 mức tải đồng thời **10, 30 và 50 người dùng ảo (VU)**:

| Thành phần kiểm thử | Số người cùng lúc (VU) | Tỷ lệ thành công | Trung bình (`avg`) | Trung vị (`p50`) | `p95` | Tốc độ xử lý |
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

**Nhận xét hiệu năng:**
- Hệ thống đạt **tỷ lệ thành công 100%** (0 lỗi timeout / 5xx) ở cả 3 mức tải 10, 30 và 50 người dùng truy cập đồng thời.
- Thời gian tải nhân ứng dụng `/main.dart.js` (`4.6 MB`) ổn định quanh **`2.1 – 2.4 giây`** không bị suy giảm khi tăng gấp 5 lần số người dùng cùng lúc (nhờ CDN toàn cầu của Firebase Hosting).
- Truy vấn `Cloud Firestore` đạt độ trễ trung vị **`127 – 132 ms`** với thông lượng **`~90 – 95 req/s`** ở mức 50 người dùng đồng thời.

### 12.2. Giới hạn lưu lượng truy cập theo gói hạ tầng

Do hệ thống sử dụng kiến trúc **Serverless (Firebase Spark miễn phí + Google Gemini API Free Tier)**, năng lực phục vụ không bị giới hạn bởi CPU/RAM máy chủ cố định mà phụ thuộc vào **hạn mức (quota) theo ngày của từng dịch vụ**:

| Thành phần | Hạn mức gói miễn phí (Firebase Spark) | Chi phí ước tính mỗi lượt | Sức chứa thực tế |
|---|---|---|---|
| **Firebase Hosting** *(tải file Web)* | **360 MB / ngày** *(~10 GB / tháng)* | `~4.6 MB` cho lần tải mới hoàn toàn (`main.dart.js`) | **~75 – 80 lượt tải mới hoàn toàn / ngày** *(nếu bật cache trình duyệt cho người cũ thì đạt hàng trăm – nghìn lượt/ngày)* |
| **Cloud Firestore** *(đọc SP, tồn kho, đơn)* | **50.000 lượt đọc / ngày**<br>**20.000 lượt ghi / ngày** | `~150 – 250 lượt đọc` / phiên mua sắm (đã có cache 5 phút) | **~200 – 330 phiên mua sắm / ngày**<br>*(chịu tốt **50 – 100+ người dùng vào cùng lúc**)* |
| **Firebase Auth** *(đăng nhập / đăng ký)* | **50.000 người dùng / tháng (MAU)** | 1 user / tài khoản | Đáp ứng dư dả |
| **AI Chatbox** *(Gemini API Free Tier)* | **~15 – 30 lượt hỏi / phút**<br>**~1.000 – 1.500 lượt / ngày** | 1 request / câu hỏi | Tự động chuyển model dự phòng (`Multi-Model Failover`) và **Local RAG Fallback** khi chạm hạn mức |

**Khả năng mở rộng (Scalability) khi triển khai thương mại:**
- **Ở quy mô đồ án (gói Spark miễn phí):** Hệ thống phục vụ ổn định khoảng **80 – 250 lượt truy cập mới/ngày** và **50 – 100 người dùng truy cập cùng một thời điểm** mà không bị sập hay chậm.
- **Khi nâng cấp lên gói trả phí theo lưu lượng (Firebase Blaze + Gemini Paid):** Không cần thay đổi kiến trúc mã nguồn; hệ thống tự động mở rộng (auto-scale) theo hạ tầng Google Cloud — Cloud Firestore hỗ trợ tới **1.000.000 kết nối đồng thời** và **10.000 lượt ghi/giây**, còn Firebase Hosting CDN phân phối toàn cầu không giới hạn băng thông cứng.
