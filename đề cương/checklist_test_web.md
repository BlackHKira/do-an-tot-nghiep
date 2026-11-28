# BẢNG CHECKLIST KIỂM THỬ TOÀN DIỆN ỨNG DỤNG WEB (TEST CHECKLIST)
> **Dự án:** Website Thương mại Điện tử Đồ điện tử DHHShop  
> **Sinh viên:** Đặng Huy Hoàng — MSSV: 2251162014  
> **GVHD:** TS. Đỗ Oanh Cường  
> **Mục tiêu:** Kiểm tra độ đầy đủ, tính toàn vẹn chức năng, bảo mật phân quyền và luồng nghiệp vụ thực tế trước khi nghiệm thu.  
> **Ký hiệu trạng thái:** `[ ]` Chưa test &nbsp;|&nbsp; `[x]` Đạt (Pass) &nbsp;|&nbsp; `[!]` Lỗi (Fail / Bug)

---

## 🛠️ CHUẨN BỊ MÔI TRƯỜNG & TÀI KHOẢN TEST

- [ ] Web chạy local tại: `http://localhost:8080` (hoặc domain Firebase Hosting).
- [ ] Chuẩn bị 3 tài khoản với 3 vai trò khác nhau trên hệ thống:
  - **Tài khoản Khách hàng (Customer):** `customer@test.com` / `123456`
  - **Tài khoản Người bán (Seller):** `seller@test.com` / `123456`
  - **Tài khoản Quản trị viên (Admin):** `admin@test.com` / `123456`
- [ ] Mở sẵn Công cụ Nhà phát triển F12 (Console & Network tab) để theo dõi lỗi nếu có.

---

## PHẦN 1: XÁC THỰC, PHÂN QUYỀN & ROUTE GUARD

| STT | Trường hợp kiểm thử (Test Case) | Các bước thực hiện | Kết quả mong đợi | Đánh giá |
|:---:|:---|:---|:---|:---:|
| **1.1** | **Đăng ký tài khoản mới** | 1. Bấm "Đăng ký" trên header.<br>2. Nhập Email hợp lệ, Mật khẩu ≥ 6 ký tự, Họ tên, SĐT.<br>3. Bấm "Đăng ký tài khoản". | Đăng ký thành công, tự động chuyển vào trang chủ, hiển thị tên user trên header, role mặc định là `customer`. | [ ] |
| **1.2** | **Validate form đăng ký** | 1. Nhập email sai định dạng (vd: `abc@`).<br>2. Nhập mật khẩu < 6 ký tự.<br>3. Để trống Họ tên hoặc SĐT. | Báo lỗi rõ ràng dưới từng ô nhập liệu, không cho phép bấm gửi dữ liệu. | [ ] |
| **1.3** | **Đăng nhập đúng tài khoản** | 1. Bấm "Đăng nhập".<br>2. Nhập email và mật khẩu đúng. | Đăng nhập thành công, điều hướng về trang trước đó hoặc trang chủ. | [ ] |
| **1.4** | **Đăng nhập sai mật khẩu** | 1. Nhập email đúng, mật khẩu sai.<br>2. Bấm "Đăng nhập". | Hiện thông báo SnackBar lỗi "Mật khẩu không chính xác", không crash app. | [ ] |
| **1.5** | **Đặt lại mật khẩu** | 1. Bấm "Quên mật khẩu?" tại màn đăng nhập.<br>2. Nhập email đã đăng ký → Bấm gửi. | Hiện thông báo gửi email reset password thành công qua Firebase Auth. | [ ] |
| **1.6** | **Tự động phục hồi phiên** | 1. Đang đăng nhập tài khoản bất kỳ.<br>2. Nhấn phím `F5` hoặc Ctrl+R để tải lại trang web. | Phiên đăng nhập được giữ nguyên, không bị văng ra màn hình đăng nhập. | [ ] |
| **1.7** | **Đăng xuất an toàn** | 1. Bấm vào tên tài khoản trên header → Chọn "Đăng xuất". | Xóa trạng thái đăng nhập, menu đổi về nút "Đăng nhập / Đăng ký", giỏ hàng về rỗng. | [ ] |
| **1.8** | **Chặn Route Guard Khách vãng lai** | Khi chưa đăng nhập, gõ trực tiếp URL `/checkout`, `/orders`, `/seller`, `/admin`. | Tự động chuyển hướng về trang `/auth` yêu cầu đăng nhập. | [ ] |
| **1.9** | **Chặn Route Guard Customer vào Seller/Admin** | Đăng nhập tài khoản `customer`, gõ trực tiếp URL `/seller` hoặc `/admin/dashboard`. | Bị chặn, tự động redirect về trang chủ `/` hoặc báo lỗi không đủ quyền hạn. | [ ] |
| **1.10** | **Ghi nhớ tài khoản (Lưu tài khoản)** | 1. Nhập email và mật khẩu.<br>2. Tick chọn checkbox "Ghi nhớ tài khoản".<br>3. Bấm "Đăng nhập".<br>4. Đăng xuất hoặc mở lại màn đăng nhập `/auth`. | Ô Email tự động được điền sẵn tài khoản đã lưu, checkbox "Ghi nhớ tài khoản" được bật sẵn. Khi bỏ tick và đăng nhập thì thông tin lưu sẽ được xóa sạch. | [ ] |

---

## PHẦN 2: GIAO DIỆN KHÁCH HÀNG (CUSTOMER STOREFRONT)

### 2.1 Trang chủ & Danh mục sản phẩm (Catalog)
- [ ] **Hiển thị Header Web đầy đủ:**
  - [ ] Logo `DHHShop` bấm vào luôn điều hướng về trang chủ `/`.
  - [ ] Hàng 11 danh mục nằm gọn gàng trên một hàng ngang, không bị nhảy dòng / tràn dọc.
  - [ ] Ô tìm kiếm sản phẩm hoạt động: gõ từ khóa (vd: "iPhone", "MacBook") → Enter chuyển sang trang danh mục lọc đúng kết quả.
  - [ ] Hotline cửa hàng hiển thị chính xác.
  - [ ] Icon Giỏ hàng kèm badge hiển thị số lượng sản phẩm realtime.
- [ ] **Hiển thị Showcase danh mục:**
  - [ ] Mỗi danh mục hiển thị khối sản phẩm tương ứng (Điện thoại, Laptop, Máy tính bảng, PC...).
  - [ ] Mỗi card sản phẩm hiển thị: Ảnh vuông 1:1, Tên sản phẩm, Giá định dạng VNĐ (vd: `18.990.000₫`), Chip trạng thái ("Còn hàng" / "Sắp hết" / "Hết hàng"), Nút "Thêm vào giỏ".
  - [ ] Bấm nút "XEM TẤT CẢ →" ở đầu mỗi danh mục chuyển đúng tới trang danh mục tương ứng.

### 2.2 Trang chi tiết sản phẩm (Product Detail)
- [ ] **Breadcrumb điều hướng:** `🏠 Trang chủ › Tên danh mục › Tên sản phẩm` (bấm vào danh mục quay lại đúng trang lọc).
- [ ] **Cột hình ảnh sản phẩm:**
  - [ ] Ảnh chính to vuông 1:1 sắc nét, kèm badge "Chính hãng".
  - [ ] Dải ảnh thumbnail phụ bên dưới (1–4 ảnh): bấm vào thumbnail nào thì ảnh to đổi sang góc chụp tương ứng.
  - [ ] **Đổi ảnh theo biến thể màu sắc:** Khi bấm chọn chip màu sắc khác (vd: Tím, Vàng, Đen, Bạc trên iPhone 14 Pro Max), ảnh sản phẩm chính lập tức đổi sang ảnh góc chụp màu tương ứng mà giá không đổi.
- [ ] **Bộ chọn biến thể & cấu hình (Variants):**
  - [ ] Hiển thị các nhóm tuỳ chọn (Màu sắc, Dung lượng, RAM, SSD...) dưới dạng chip bo góc nổi bật (chuẩn phong cách công nghệ TTGShop).
  - [ ] Biến thể đang chọn có viền đỏ đậm, nền phớt hồng, chữ đỏ và biểu tượng tích chọn `✓`.
  - [ ] **Cộng/trừ giá tự động:** Khi chọn cấu hình dung lượng cao hơn (vd: 128GB -> 256GB -> 512GB), giá hiển thị trên màn hình và giá trong panel mua tự động cộng dồn chênh lệch giá (`+2.000.000₫`).
- [ ] **Cột thông tin cấu hình:**
  - [ ] Tên sản phẩm, giá bán nổi bật màu thương hiệu (tự cập nhật theo biến thể đã chọn).
  - [ ] Tình trạng tồn kho realtime (đọc từ `inventory/{id}`): hiển thị số lượng còn trong kho.
  - [ ] Bảng Thông số kỹ thuật (Specs): hiển thị rõ ràng CPU, RAM, Ổ cứng, Màn hình, Card đồ họa...
  - [ ] Khối Mô tả chi tiết sản phẩm (hỗ trợ định dạng Markdown danh sách, gạch đầu dòng).
  - [ ] Khối Chính sách mua hàng: Đổi trả 7 ngày, Bảo hành chính hãng, Giao hàng toàn quốc.
- [ ] **Tương tác Mua hàng:**
  - [ ] Sản phẩm còn hàng: Nút "Thêm vào giỏ hàng" và "Mua ngay" bấm được mượt mà.
  - [ ] Sản phẩm hết hàng: Nút chuyển sang màu xám vô hiệu hóa, không cho bấm mua.
  - [ ] Bấm "Thêm vào giỏ": Hiện SnackBar "Đã thêm [Số lượng] × [Tên SP] ([Biến thể đã chọn]) vào giỏ", phân tách các biến thể khác nhau thành các dòng riêng biệt trong giỏ hàng.

---

## PHẦN 3: GIỎ HÀNG, THANH TOÁN & ĐƠN HÀNG (CHECKOUT & ORDERS)

### 3.1 Giỏ hàng thời gian thực (Cart)
- [ ] Truy cập `/cart`: Danh sách các món đã thêm hiển thị đầy đủ ảnh, tên, đơn giá.
- [ ] Tăng/giảm số lượng sản phẩm (`+` / `-`): Số lượng cập nhật tức thì, tổng tiền tự động tính lại.
- [ ] Giảm số lượng về 0 hoặc bấm icon thùng rác: Hiển thị dialog xác nhận xóa sản phẩm khỏi giỏ.
- [ ] Checkbox chọn sản phẩm: Có thể tích chọn từng món hoặc "Chọn tất cả" để thanh toán.
- [ ] Kiểm tra tồn kho realtime: Nếu số lượng đặt vượt quá số lượng còn trong kho, hiển thị cảnh báo đỏ và không cho đặt.

### 3.2 Đặt hàng & Thanh toán (Checkout)
- [ ] Bấm "Tiến hành đặt hàng" từ giỏ hàng → Chuyển sang màn hình `/checkout`.
- [ ] Nhập thông tin người nhận: Họ tên, Số điện thoại, Địa chỉ giao hàng chi tiết, Ghi chú đơn.
- [ ] **Kiểm thử Phương thức 1: Thanh toán khi nhận hàng (COD):**
  - [ ] Chọn radio "Thanh toán khi nhận hàng (COD)".
  - [ ] Bấm "Đặt hàng ngay".
  - [ ] Hệ thống chạy Firestore Transaction giữ chỗ kho (`stock_reserved`).
  - [ ] Chuyển sang trang Đặt hàng thành công (`/order-success`), hiển thị Mã đơn hàng và tổng tiền.
- [ ] **Kiểm thử Phương thức 2: Chuyển khoản VietQR:**
  - [ ] Chọn radio "Chuyển khoản qua mã VietQR".
  - [ ] Bấm "Tiến hành thanh toán".
  - [ ] Chuyển sang màn hình `/qr-payment`: Render mã VietQR động chuẩn EMVCo sắc nét.
  - [ ] Mã QR chứa đúng: Số tài khoản, Ngân hàng thụ hưởng, Số tiền đơn hàng, Nội dung chuyển khoản (Mã đơn).
  - [ ] Bấm nút "Tôi đã chuyển khoản thành công" → Cập nhật đơn và chuyển trang thành công.

### 3.3 Theo dõi & Quản lý đơn hàng (Customer Orders)
- [ ] Truy cập `/orders`: Hiển thị danh sách tất cả đơn hàng của tài khoản đang đăng nhập.
- [ ] Lọc đơn theo các tab trạng thái: `Tất cả`, `Chờ xác nhận`, `Đang xử lý`, `Đang giao`, `Đã giao`, `Đã hủy`.
- [ ] Bấm vào một đơn hàng → Xem chi tiết (`/orders/{orderId}`):
  - [ ] Timeline 5 bước trực quan: `Đặt đơn` → `Đã xác nhận` → `Đang đóng gói` → `Đang giao` → `Giao thành công`.
  - [ ] Danh sách sản phẩm trong đơn kèm snapshot giá tại thời điểm mua.
  - [ ] Địa chỉ giao hàng, phương thức thanh toán, trạng thái thanh toán (`unpaid` / `paid`).
  - [ ] Nếu đơn đang ở trạng thái `pending`: Có nút "Hủy đơn hàng" → Bấm hủy thì hoàn trả lại số lượng tồn kho đã giữ.

---

## PHẦN 4: PHÂN HỆ NGƯỜI BÁN HÀNG (SELLER MODULE)

Đăng nhập bằng tài khoản có quyền `seller` (hoặc `admin`) → Truy cập thanh công cụ Người bán:

### 4.1 Quản lý Sản phẩm (`/seller`)
- [ ] **Xem danh sách sản phẩm:** Bảng hiển thị ảnh, Tên sản phẩm, SKU, Danh mục, Giá niêm yết, Trạng thái (Đang bán / Tạm ẩn).
- [ ] **Thêm sản phẩm mới:**
  - [ ] Bấm "Thêm sản phẩm".
  - [ ] Nhập tên, chọn danh mục (11 danh mục), nhập SKU, giá bán, mô tả.
  - [ ] Nhập thông số kỹ thuật (RAM, CPU, Ổ cứng...).
  - [ ] Chọn ảnh tải lên từ máy tính (hệ thống tự động nén Base64).
  - [ ] Bấm Lưu → Sản phẩm mới xuất hiện ngay trên Storefront khách hàng.
- [ ] **Chỉnh sửa sản phẩm:**
  - [ ] Bấm sửa sản phẩm bất kỳ: Đổi giá, cập nhật thông số hoặc mô tả.
  - [ ] Bấm Lưu → Dữ liệu cập nhật realtime, không ảnh hưởng đơn cũ đã snapshot giá.
- [ ] **Bật/Tắt trạng thái bán:** Bấm switch ẩn sản phẩm → Khách hàng không còn tìm thấy trên Storefront.

### 4.2 Quản lý Tồn kho (`/seller/inventory`)
- [ ] Danh sách tồn kho hiển thị rõ: `Tồn thực tế (On Hand)`, `Đang giữ chỗ (Reserved)`, `Khả dụng (Available)`.
- [ ] **Cảnh báo tồn kho:** Sản phẩm có tồn khả dụng ≤ 5 hiển thị nhãn màu cam/đỏ "Sắp hết hàng".
- [ ] **Nhập thêm hàng vào kho:**
  - [ ] Bấm nút "Nhập kho" tại một sản phẩm.
  - [ ] Nhập số lượng nhập thêm (vd: +20) và ghi chú lý do.
  - [ ] Bấm Xác nhận → Tồn khả dụng tăng ngay lập tức, tự động ghi 1 phiếu `stock_movements`.

### 4.3 Quản lý & Xử lý Đơn hàng (`/seller/orders`)
- [ ] Realtime Listener: Khi khách vừa đặt đơn mới, đơn lập tức xuất hiện đầu danh sách mà không cần F5.
- [ ] **Quy trình xử lý đơn hàng:**
  - [ ] Đơn `pending` (Chờ duyệt): Bấm "Xác nhận đơn" → Trạng thái chuyển thành `confirmed`. Kho chuyển từ `reserved` sang trừ hẳn `stock_on_hand`.
  - [ ] Chuyển tiếp: `confirmed` → Bấm "Đóng gói hàng" (`packing`) → Bấm "Bắt đầu giao hàng" (`shipped`).
  - [ ] Giao hoàn tất: Bấm "Giao thành công" (`delivered` / `completed`).
- [ ] **Xác nhận thanh toán VietQR:** Đối với đơn VietQR, Seller kiểm tra tài khoản ngân hàng và bấm nút "Xác nhận đã nhận tiền" → `payment_status` đổi từ `unpaid` sang `paid`.

---

## PHẦN 5: PHÂN HỆ QUẢN TRỊ VIÊN (ADMIN MODULE)

Đăng nhập bằng tài khoản có quyền `admin` → Truy cập `/admin`:

### 5.1 Dashboard Tổng quan (`/admin/dashboard`)
- [ ] **Khối KPI tài chính:** Hiển thị Tổng doanh thu, Tổng số đơn hàng thành công, Doanh thu trung bình/đơn.
- [ ] **Đường ống đơn hàng (Order Pipeline):** Biểu đồ/thống kê số đơn theo từng trạng thái (`pending`, `confirmed`, `shipping`, `completed`).
- [ ] **Top Sản phẩm bán chạy:** Liệt kê các sản phẩm có lượt mua cao nhất kèm số lượng đã bán.
- [ ] **Cảnh báo tồn kho thấp:** Danh sách các mặt hàng sắp cạn kho để Admin nhắc nhở nhập hàng.
- [ ] **Đơn hàng gần đây:** Danh sách 5-10 đơn mới nhất trong hệ thống.

### 5.2 Quản trị Người dùng & Phân quyền (`/admin/users`)
- [ ] Hiển thị danh sách toàn bộ người dùng đăng ký trên Firestore (`users` collection).
- [ ] Ô tìm kiếm người dùng theo Email hoặc Họ tên.
- [ ] **Thăng quyền người dùng:**
  - [ ] Chọn một user đang là `customer`.
  - [ ] Bấm đổi vai trò sang `seller` (hoặc `admin`).
  - [ ] Xác nhận thay đổi → User đó lập tức truy cập được phân hệ người bán.
- [ ] **Khóa / Mở khóa tài khoản:** Bấm khóa tài khoản (`is_active: false`) → Tài khoản đó bị đăng xuất và không thể đăng nhập lại.

### 5.3 Nhật ký Hệ thống Audit Logs (`/admin/audit-logs`)
- [ ] Danh sách ghi lại tất cả hành động nhạy cảm: `INVENTORY_UPDATE`, `ORDER_STATUS_CHANGED`, `USER_ROLE_CHANGED`, `BREAK_GLASS`.
- [ ] Bộ lọc theo Loại hành động hoặc Tìm kiếm theo mã đơn / mã sản phẩm.
- [ ] Bấm vào một dòng log: Mở Dialog chi tiết hiển thị: Người thực hiện (Actor UID), Thời gian (Timestamp), Dữ liệu trước và sau khi thay đổi (Diff payload).

---

## PHẦN 6: BẢO MẬT, TRANSACTION & PHI CHỨC NĂNG

### 6.1 Kiểm thử Race Condition (Đặt mua sản phẩm cuối cùng)
- [ ] Giả lập tình huống: Sản phẩm X chỉ còn duy nhất 1 sản phẩm khả dụng trong kho (`stock_available = 1`).
- [ ] Mở 2 trình duyệt ẩn danh (2 tài khoản Customer A và B cùng bấm đặt mua X tại cùng một thời điểm).
- [ ] **Kết quả mong đợi:** 
  - Khách A đặt thành công qua Firestore Transaction, kho về 0.
  - Khách B nhận thông báo lỗi "Sản phẩm đã hết hàng trong lúc bạn đặt, vui lòng thử lại".
  - Tồn kho không bao giờ bị âm (`stock_available >= 0`).

### 6.2 Kiểm thử Security Rules (Chống can thiệp trái phép)
- [ ] Dùng Console trình duyệt cố tình gọi lệnh update giá `price = 1000` của sản phẩm → Bị Firestore Rules chặn (`PERMISSION_DENIED`).
- [ ] Khách hàng A cố tình đọc hoặc sửa đơn hàng của Khách hàng B → Bị Rules chặn.
- [ ] Khách hàng cố tình gửi lệnh đổi `role = "admin"` trên doc `users/{uid}` của mình → Bị Rules chặn.

### 6.3 Kiểm thử Giao diện Đáp ứng (Responsive Design)
- [ ] **Chế độ Màn hình Desktop (≥ 900px):**
  - [ ] Thanh điều hướng header hiển thị trọn vẹn 11 danh mục.
  - [ ] Bố cục trang chi tiết chia 2 cột cân đối: Cột trái ảnh + so sánh nhanh, Cột phải thông tin + specs + chính sách.
  - [ ] Footer hiển thị đủ 4 cột thông tin cửa hàng, chính sách, hỗ trợ.
- [ ] **Chế độ Màn hình Điện thoại / Mobile (< 900px):**
  - [ ] Bật F12 chuyển sang chế độ Device Toolbar (iPhone 14 / Pixel 7).
  - [ ] Header co gọn, danh mục cuộn ngang mượt mà, menu rút vào drawer / icon.
  - [ ] Trang chi tiết sản phẩm dồn thành 1 cột dọc cuộn mượt.
  - [ ] Nút "Thêm vào giỏ / Mua ngay" hiển thị thanh Bottom Navigation Bar ghim cố định đáy màn hình.

---

## 📝 BẢNG THEO DÕI LỖI PHÁT HIỆN KHI TEST (BUG TRACKER)

| Mã Bug | Màn hình / Tính năng | Mô tả lỗi chi tiết | Mức độ | Hướng xử lý | Trạng thái |
|:---:|:---|:---|:---:|:---|:---:|
| *BUG-01* | Trang chi tiết SP | Ảnh sản phẩm bị vỡ hoặc hiện 📦 | Cao | Đã sửa: decode base64 trực tiếp qua `Image.memory` | [x] Đã sửa |
| *BUG-02* | Header danh mục | Bị nhảy xuống hàng 2 khi màn hình thu nhỏ | Trung bình | Đã sửa: dùng `Flexible` và font chuẩn `12.5px` | [x] Đã sửa |
| *BUG-03* | Phân quyền & Route Guard | Customer gõ URL vẫn lọt vào `/seller` hoặc `/admin` | Nghiêm trọng | Đã sửa: Thay cơ chế guard bằng `RouteGuardNotifier` đồng bộ + bổ sung chốt chặn 403 trong `SellerShell` | [x] Đã sửa |
| *BUG-04* | Quản lý sản phẩm Seller | Sửa sản phẩm cũ bị crash dialog do chuỗi Base64 Data URI | Cao | Đã sửa: Bổ sung `_safeBase64Decode` xử lý prefix `data:image` + thêm Switch bật/tắt bán nhanh ngay trên bảng | [x] Đã sửa |
| *BUG-05* | Quản lý Tồn kho Seller | Thiếu giao diện hiển thị danh sách phiếu nhập kho `stock_movements` | Trung bình | Đã sửa: Thêm Tab "Lịch sử phiếu nhập xuất (stock_movements)" hiển thị realtime các phiếu | [x] Đã sửa |

---

## 🎯 KẾT LUẬN & ĐÁNH GIÁ NGHIỆM THU

- [ ] **Tổng số tiêu chí đạt:** _____ / 45 tiêu chí.
- [ ] **Đánh giá tổng thể:** Đủ điều kiện chuyển tiếp sang Giai đoạn 3 (Chatbot AI & RAG) / Báo cáo GVHD.
