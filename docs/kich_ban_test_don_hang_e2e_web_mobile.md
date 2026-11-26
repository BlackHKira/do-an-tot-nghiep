# KỊCH BẢN KIỂM THỬ ĐƠN HÀNG END-TO-END (E2E) TRÊN WEB & MOBILE
> **Dự án:** Hệ thống Thương mại Điện tử Linh kiện & Thiết bị Công nghệ **DHHShop**  
> **Sinh viên thực hiện:** Đặng Huy Hoàng — MSSV: 2251162014  
> **Giảng viên hướng dẫn:** TS. Đỗ Oanh Cường  
> **Phạm vi kiểm thử:** Toàn bộ vòng đời đơn hàng (End-to-End Order Lifecycle) trên cả **Web Desktop (≥ 960px)** và **Mobile (Android APK / Mobile Web < 600px)**, bao gồm đồng bộ thời gian thực (Realtime Firestore), giữ chỗ/trừ kho 2 tầng (`reserve` khi duyệt / `sale_online` khi giao), phân tầng phí vận chuyển 63 Tỉnh/TP (Nội thành / Ngoại thành / Liên tỉnh), Voucher, VIP Loyalty, VietQR EMVCo / SePay 4 kịch bản và Hoàn tiền.  
> **Ký hiệu đánh giá:** `[ ]` Chưa test &nbsp;|&nbsp; `[x]` Đạt (Pass) &nbsp;|&nbsp; `[!]` Lỗi (Fail)

---

## 1. CHUẨN BỊ MÔI TRƯỜNG, THIẾT BỊ & TÀI KHOẢN KIỂM THỬ

### 1.1. Môi trường & Thiết bị
| Nền tảng | Địa chỉ / Cách mở | Kích thước / Thiết bị chuẩn | Vai trò sử dụng |
|:---|:---|:---|:---|
| **Web Desktop** | - Production: `https://hddshop-bea07.web.app`<br>- Staging: URL kênh preview Firebase Hosting<br>- Local: `http://localhost:8080` | Trình duyệt Chrome / Edge (Màn hình `≥ 960px`, bố cục 2 cột Split `7:5`) | Khách hàng (Customer), Người bán (Seller), Quản trị viên (Admin) |
| **Mobile (Android / Mobile Web)** | - **Cách 1 (Thiết bị thật):** Mở URL Web trên Chrome điện thoại Android hoặc cài file APK (`flutter build apk`)<br>- **Cách 2 (Giả lập nhanh):** Bấm `F12` trên Chrome → Bật **Toggle Device Toolbar** (`Ctrl+Shift+M`) → Chọn **iPhone 14 Pro Max (430×932)** hoặc **Pixel 7 (412×915)** | Màn hình `< 600px`, giao diện 1 cột dọc + Thanh **Bottom Bar** ghim cố định ở đáy | Khách hàng đặt đơn, theo dõi tiến trình đơn hàng & quét mã VietQR |

### 1.2. Tài khoản kiểm thử chuẩn
| Vai trò | Email đăng nhập | Mật khẩu | Quyền hạn kiểm thử trong luồng đơn hàng |
|:---|:---|:---|:---|
| **Customer (Khách hàng)** | `customer@test.com` | `123456` | Chọn biến thể SP, quản lý giỏ hàng, chọn địa chỉ 63 Tỉnh/TP, áp mã giảm giá, đặt đơn COD/VietQR, hủy đơn `pending`, yêu cầu trả hàng |
| **Seller (Người bán)** | `seller@test.com` | `123456` | Nhận đơn mới realtime tại `/seller/orders`, duyệt đơn (`confirmed` — giữ chỗ kho), đóng gói (`packing`), giao hàng (`shipped`), hoàn tất (`delivered` — trừ kho thực tế), xác nhận đã nhận tiền VietQR / hoàn tiền |
| **Admin (Quản trị viên)** | `admin@test.com` | `123456` | Cấu hình bảng phí ship 63 Tỉnh/TP (`/admin/settings`), quản lý Voucher, đối soát KPI doanh thu (`/admin/dashboard`) và tra cứu Nhật ký hệ thống (`/admin/audit-logs`) |

### 1.3. Công thức chuẩn để đối chiếu số tiền đơn hàng
Khi kiểm thử ở bước Giỏ hàng (`/cart`) và Thanh toán (`/checkout`), tổng tiền thanh toán luôn tuân theo công thức:

$$\text{Tổng thanh toán} = \max\big(0,\ \text{Tạm tính} - \text{Giảm giá Hạng VIP} - \text{Giảm giá Voucher}\big) + \text{Phí vận chuyển}$$

**Bảng phí vận chuyển 4 tầng (`delivery_zones`) để đối chiếu:**
1. **Tầng 1 — Nội thành 3 TP lớn (Hà Nội, TP. Hồ Chí Minh, Đà Nẵng):** `0₫` *(Miễn phí vận chuyển)* — VD: Quận Ba Đình, Quận Cầu Giấy (HN); Quận 1, TP. Thủ Đức (TP.HCM); Quận Hải Châu (Đà Nẵng).
2. **Tầng 2 — Ngoại thành 3 TP lớn (Hà Nội, TP. Hồ Chí Minh, Đà Nẵng):** `15.000₫` — VD: Huyện Đông Anh, Gia Lâm (HN); Huyện Củ Chi, Hóc Môn (TP.HCM); Huyện Hòa Vang (Đà Nẵng).
3. **Tầng 3 — Đô thị loại I & Tỉnh vệ tinh lân cận:**
   - **Hải Phòng, Cần Thơ:** Nội thành `15.000₫` (VD: Quận Lê Chân, Quận Ninh Kiều) | Ngoại thành `25.000₫` (VD: Huyện Thủy Nguyên, Huyện Phong Điền).
   - **Bắc Ninh, Hưng Yên, Bình Dương, Đồng Nai:** `20.000₫` (Toàn tỉnh).
4. **Tầng 4 — Liên tỉnh (54 tỉnh/thành còn lại):** `35.000₫` (`delivery_fee_flat`) — VD: Nghệ An, Thanh Hóa, Cà Mau...
5. **Đặc quyền Hạng thành viên VIP:** Nếu tài khoản đạt ngưỡng miễn phí vận chuyển của hạng VIP (`tier.isFreeShipping(subtotal)`), phí vận chuyển tự động về `0₫` kèm nhãn **`Miễn phí (VIP ...)`**.

---

## 2. KỊCH BẢN E2E 01: ĐẶT ĐƠN HÀNG COD + KIỂM THỬ ĐỊA CHỈ 63 TỈNH/TP & PHÍ SHIP 4 TẦNG

> **Mục tiêu:** Kiểm tra luồng mua hàng phổ biến nhất (COD), bộ chọn cascading **Tỉnh/Thành phố → Quận/Huyện**, tự động tính phí ship Nội thành / Ngoại thành / Liên tỉnh và cơ chế `WriteBatch` tạo đơn `pending` (chưa ghi vào `inventory` ở bước khách đặt hàng).

| Bước | Nền tảng | Thao tác thực hiện chi tiết | Kết quả mong đợi (Web Desktop) | Kết quả mong đợi (Mobile) | KQ |
|:---:|:---:|:---|:---|:---|:---:|
| **1.1** | **Web & Mobile** | 1. Đăng nhập `customer@test.com`.<br>2. Tìm kiếm sản phẩm bất kỳ còn hàng (VD: *Chuột Gaming* hoặc *iPhone*).<br>3. Mở trang Chi tiết sản phẩm (`/product/{id}`).<br>4. Ghi nhớ con số **Tồn kho khả dụng** hiện tại (VD: `Còn 15 sản phẩm`). | Bố cục 2 cột: Ảnh bên trái, thông tin & nút **"Thêm vào giỏ hàng" / "Mua ngay"** bên phải. | Bố cục 1 cột dọc; thanh **Bottom Bar** ghim cố định dưới đáy màn hình chứa nút **"Thêm vào giỏ"** và **"Mua ngay"**. | [ ] |
| **1.2** | **Web & Mobile** | 1. Chọn biến thể (Màu sắc / Dung lượng) nếu có.<br>2. Bấm **"Thêm vào giỏ hàng"** với số lượng `2`.<br>3. Bấm vào biểu tượng **Giỏ hàng** để mở `/cart`. | Hiện SnackBar xác nhận, badge giỏ hàng trên Header tăng ngay lập tức. Tại `/cart`, cột phải hiển thị card **Tóm tắt đơn hàng** kèm dòng chữ xanh: *"Miễn phí nội thành HN, TP.HCM, Đà Nẵng (ngoại thành 15k, liên tỉnh 35k)"*. | Badge giỏ hàng trên Top Bar tăng ngay. Tại `/cart`, danh sách SP cuộn dọc mượt, đáy màn hình có **Mobile Cart Bottom Bar** hiển thị Tổng cộng và nút **"Mua hàng (1)"**. | [ ] |
| **1.3** | **Web & Mobile** | Tại `/cart`, bấm **"Tiến hành đặt hàng"** (Web) hoặc **"Mua hàng"** (Mobile) để sang màn hình `/checkout`. | Chuyển sang `/checkout` với Stepper 3 bước ở đầu trang (`1. Giỏ hàng` → `2. Đặt hàng & Thanh toán` → `3. Hoàn tất`) và bố cục Split `7:5`. | Chuyển sang `/checkout` dạng 1 cột dọc, các khối `1. Thông tin giao nhận hàng`, `2. Hóa đơn VAT`, `3. Phương thức thanh toán`, `Tóm tắt đơn hàng` xếp nối tiếp nhau. | [ ] |
| **1.4** | **Web & Mobile** | **Kiểm thử cascading picker Tỉnh/TP → Quận/Huyện:**<br>1. Bấm nút **"+ Thêm địa chỉ mới"** (hoặc bấm vào ô `Tỉnh / Thành phố *`).<br>2. Trong popup chọn Tỉnh/TP: gõ tìm `"hcm"` hoặc `"Hà Nội"`. | Popup hiển thị đủ 63 Tỉnh/TP; 3 thành phố **Hà Nội, TP. Hồ Chí Minh, Đà Nẵng** có badge xanh **`Free ship nội thành`**. Tìm kiếm không dấu hoạt động tức thì. | Popup hiển thị vừa khung màn hình điện thoại (`maxWidth: 440`), bàn phím ảo bật lên gõ tìm mượt, không bị tràn chiều cao. | [ ] |
| **1.5** | **Web & Mobile** | **Kiểm thử đổi Tỉnh/TP tự lọc đúng Quận/Huyện & phân biệt Nội/Ngoại thành:**<br>1. Chọn **`Hà Nội`** → Bấm ô **`Quận / Huyện *`** → Chọn **`Quận Ba Đình`** (có badge xanh `Nội thành`) → Lưu & Chọn.<br>2. Quan sát banner phí vận chuyển và dòng `Phí vận chuyển` bên Tóm tắt đơn hàng. | Banner hiện màu xanh lá:<br>**`Nội thành Hà Nội (Quận Ba Đình) — Miễn phí vận chuyển (0₫)`**. | Banner xanh lá co chữ gọn gàng trong 1–2 dòng, phí vận chuyển = `0₫`. | [ ] |
| **1.6** | **Web & Mobile** | Tiếp tục thử đổi địa chỉ sang:<br>- **TH1 (Ngoại thành TP lớn):** `Hà Nội` → `Huyện Đông Anh` (badge `Ngoại thành`).<br>- **TH2 (Vùng lân cận):** `Hải Phòng` → `Quận Lê Chân` (`Nội thành`) rồi `Huyện Thủy Nguyên` (`Ngoại thành`).<br>- **TH3 (Liên tỉnh):** `Nghệ An` → `TP. Vinh`. | - **TH1:** Banner hiện **`Ngoại thành Hà Nội (Huyện Đông Anh) — Phí vận chuyển: 15.000₫`**.<br>- **TH2:** `Lê Chân` → `15.000₫`; `Thủy Nguyên` → `25.000₫`.<br>- **TH3:** Banner hiện **`Giao hàng liên tỉnh (Nghệ An) — Phí vận chuyển ngoại tỉnh: 35.000₫`**. *(Lưu ý: Khi đổi Tỉnh từ Hà Nội sang Nghệ An, ô Quận/Huyện cũ tự động được xóa trắng để chọn lại)*. | Kết quả tính phí trên Mobile khớp 100% với Web ở cả 3 trường hợp. | [ ] |
| **1.7** | **Web & Mobile** | 1. Chọn phương thức **`Thanh toán tiền mặt khi nhận hàng (COD)`**.<br>2. Nhập ghi chú: `"Giao giờ hành chính, gọi trước 15 phút"` (`<= 250` ký tự).<br>3. Đảm bảo đã tích *"Tôi đồng ý với Quy chế hoạt động..."*.<br>4. Bấm **"Xác nhận & Đặt hàng COD →"**. | Hệ thống kiểm tra tồn kho khả dụng tầng 1 (`OrderRepository.validateStockSufficiency`), sau đó chạy **`WriteBatch` nguyên tử** với `orderId` (Idempotency Key):<br>- Tạo đơn mới với trạng thái `status: pending`, `payment_method: cod`, `payment_status: unpaid` + subcollections `items` và `history`.<br>- Xóa các món đã mua khỏi giỏ hàng (nếu mua từ Giỏ) hoặc giữ nguyên Giỏ (nếu đặt qua **Mua ngay** `mode=buy_now`).<br>- **`inventory` chưa thay đổi** ở bước `pending` (do `firestore.rules` chỉ cho `isStaff()` ghi `inventory`).<br>- Điều hướng sang trang `/order-success/{orderId}`. | Nút bấm hiện vòng xoay loading trong lúc chạy `WriteBatch` (chống bấm đúp 2 lần), sau đó chuyển mượt sang màn hình Đặt hàng thành công. | [ ] |

---

## 3. KỊCH BẢN E2E 02: ĐẶT ĐƠN VIETQR EMVCo + VOUCHER + ƯU ĐÃI VIP + HÓA ĐƠN VAT

> **Mục tiêu:** Kiểm tra luồng thanh toán chuyển khoản mã QR động chuẩn EMVCo (Napas247), áp dụng đồng thời Voucher + chiết khấu Hạng thành viên VIP và thông tin xuất hóa đơn tài chính VAT.

| Bước | Nền tảng | Thao tác thực hiện chi tiết | Kết quả mong đợi (Web Desktop) | Kết quả mong đợi (Mobile) | KQ |
|:---:|:---:|:---|:---|:---|:---:|
| **2.1** | **Web & Mobile** | 1. Thêm sản phẩm có giá trị `≥ 500.000₫` vào giỏ hàng.<br>2. Vào `/cart`, tại khối **Mã Khuyến Mãi Shop**, chọn 1 thẻ Voucher khả dụng (VD: `DHHFLASH2026` hoặc `DHHNEW50K`) hoặc gõ mã vào ô nhập rồi bấm **"Áp dụng"**. | Thẻ Voucher chuyển sang viền cam nổi bật kèm badge **`Đang dùng`**. Dòng `Giảm giá voucher` trong Tóm tắt đơn hàng trừ đúng số tiền khuyến mãi. | Danh sách Voucher hiển thị gọn trong khung; chạm vào thẻ Voucher nào thì tổng tiền ở thanh **Mobile Cart Bottom Bar** giảm ngay lập tức. | [ ] |
| **2.2** | **Web & Mobile** | Bấm sang `/checkout`:<br>1. Kiểm tra mã Voucher đã chọn ở `/cart` có được giữ nguyên sang `/checkout` không.<br>2. Bật công tắc **`2. Hóa đơn tài chính (VAT điện tử)`**.<br>3. Nhập Mã số thuế (`0101234567`), Tên công ty, Địa chỉ công ty, Email nhận hóa đơn. | Mã Voucher được đồng bộ sang `/checkout`. Khối form VAT mở rộng mượt mà; nếu bật VAT mà bỏ trống Mã số thuế hoặc Tên công ty thì bấm đặt hàng sẽ báo lỗi validate rõ ràng dưới ô đó. | Form VAT xếp dọc gọn gàng, bàn phím điện thoại chuyển đúng kiểu nhập số/email cho từng trường. | [ ] |
| **2.3** | **Web & Mobile** | 1. Chọn phương thức **`Chuyển khoản nhanh qua mã VietQR (EMVCo)`** (có nhãn `KHUYÊN DÙNG`).<br>2. Bấm **"Xác nhận & Thanh toán VietQR →"**. | Đơn hàng được tạo trên Firestore và chuyển sang màn hình `/qr-payment/{orderId}`. Hiển thị:<br>- Mã QR động chuẩn EMVCo sắc nét.<br>- Ngân hàng thụ hưởng, Số tài khoản, Chủ tài khoản.<br>- **Số tiền chính xác** đến từng đồng.<br>- **Nội dung chuyển khoản** chứa mã đơn hàng + nút **Sao chép** nhanh. | Trên Mobile, mã QR hiển thị chính giữa màn hình với kích thước chuẩn để người dùng chụp màn hình mở App Ngân hàng quét hoặc bấm nút **"Sao chép STK" / "Sao chép nội dung"** cực tiện. | [ ] |
| **2.4** | **Web & Mobile** | Tại `/qr-payment?orderId={orderId}`, kiểm chứng **4 kịch bản SePay + Hạn 15 phút** *(có thể bật `SEPAY_MOCK_MODE` trên `scripts/sepay_proxy.mjs`)*:<br>1. **Chưa CK (`unpaid`):** Bấm *"Tôi đã chuyển khoản thành công"*.<br>2. **Chuyển thiếu (`underpaid`):** Giả lập CK 40% rồi kiểm tra lại.<br>3. **Chuyển đủ / Chuyển dư (`exact` / `overpaid`):** Hoàn tất phần còn thiếu hoặc vượt.<br>4. **Quá hạn 15 phút:** Kiểm chứng đếm ngược thực tế `created_at + 15m` khi mở `/qr`, `/orders`, `/order/:id` hoặc `/seller/orders`. | - **TH1 (Chưa CK):** Chặn xác nhận giả (`customerConfirmVietQR()` không chạy), giữ `unpaid`.<br>- **TH2 (Chuyển thiếu):** Cộng dồn nhiều lần CK, tự động đổi mã QR sang **số tiền còn thiếu**.<br>- **TH3 (Đủ / Dư):** Tự chuyển `paid` + điều hướng `/order-success` (nếu chuyển dư, hiển thị thông báo hoàn tiền phần thừa + mã `traceId`).<br>- **TH4 (Quá 15 phút):** Đơn tự động chuyển `canceled` trên cả 4 màn hình. | Chuyển trang mượt mà, giữ đúng 1 nút **`← Quay lại`** / **`← Về trang chủ`**, không bị kẹt quay lại form đặt hàng cũ. | [ ] |

---

## 4. KỊCH BẢN E2E 03: XỬ LÝ ĐƠN HÀNG REALTIME 2 CHIỀU (CUSTOMER MOBILE ↔ SELLER/ADMIN WEB)

> **Mục tiêu:** Mở song song **Mobile (Tài khoản Customer)** và **Web Desktop (Tài khoản Seller hoặc Admin)** để kiểm chứng tính năng đồng bộ thời gian thực (Firestore Realtime Snapshot), biến động kho hàng (`inventory` + `stock_movements`) và tích điểm VIP (`loyalty_points`).

| Bước | Vai trò & Thiết bị | Thao tác thực hiện chi tiết | Kết quả mong đợi trên Web (Seller / Admin) | Kết quả mong đợi trên Mobile (Customer) | KQ |
|:---:|:---:|:---|:---|:---|:---:|
| **3.1** | **Seller (Web)**<br>+<br>**Customer (Mobile)** | - **Trên Mobile:** Customer mở trang Chi tiết đơn hàng vừa đặt (`/order/{orderId}`).<br>- **Trên Web:** Đăng nhập `seller@test.com` → Mở `/seller/orders` và mở thêm tab `/seller/inventory` để quan sát tồn kho sản phẩm vừa đặt. | Đơn hàng mới xuất hiện ngay đầu danh sách `/seller/orders` ở trạng thái **`Chờ xác nhận (pending)`** mà không cần F5. Tại `/seller/inventory`, **`Đang giữ chỗ (Reserved)`** vẫn giữ nguyên (do chưa giữ chỗ ở trạng thái `pending`). | Timeline đơn hàng trên Mobile đang sáng ở bước 1: **`Đặt đơn thành công`**. Nút **"Hủy đơn hàng"** vẫn đang hiển thị cho khách. | [ ] |
| **3.2** | **Seller (Web)** | Tại `/seller/orders`, bấm vào đơn hàng → Bấm nút **"Xác nhận đơn hàng"** (chuyển từ `pending` → `confirmed`). Nếu là đơn VietQR chưa đối soát tự động, bấm **"Xác nhận đã thanh toán"** (`unpaid` → `paid`). | - Kiểm tra tầng 2 (`validateReservableStock`) và đổi trạng thái đơn sang **`Đã xác nhận (confirmed)`**.<br>- Kho hàng chạy `WriteBatch`: tăng **`Đang giữ chỗ (stock_reserved +2)`**, giảm **`Khả dụng (stock_available -2)`** (`stock_on_hand` giữ nguyên).<br>- Tự động sinh 1 bản ghi giữ chỗ trong **`stock_movements`** loại **`reserve`**. | **Ngay lập tức (không cần vuốt tải lại trang):**<br>- Màn hình Mobile của Customer tự nhảy Timeline sang bước 2: **`Đã xác nhận`**.<br>- Nút *"Hủy đơn hàng"* trên Mobile tự động ẩn đi (khách không thể tự hủy khi shop đã xác nhận). | [ ] |
| **3.3** | **Seller (Web)** | Tại `/seller/orders`, bấm tiếp:<br>1. **"Đóng gói hàng"** (`confirmed` → `packing`).<br>2. **"Bàn giao vận chuyển"** (`packing` → `shipped`). | Trạng thái đơn trên bảng Seller chuyển tuần tự qua **`Đang đóng gói`** → **`Đang giao hàng`**. | Trên Mobile Customer, thanh Timeline 5 bước sáng tiếp bước 3 (**`Đang đóng gói`**) và bước 4 (**`Đang vận chuyển`**) theo thời gian thực. | [ ] |
| **3.4** | **Seller (Web)** | Tại `/seller/orders`, bấm nút **"Giao hàng thành công"** (`shipped` → `delivered`). | - Đơn chuyển sang **`Đã giao (delivered)`**; kho hàng trừ thực tế **`stock_on_hand -2`**, xả **`stock_reserved -2`** (`stock_available` giữ nguyên) và ghi `stock_movements` loại **`sale_online`**.<br>- Với đơn COD, `payment_status` tự động cập nhật thành **`paid`** và tạo `payments/{orderId}` (`codHasProof()`).<br>- Doanh thu trên `/admin/dashboard` cộng thêm giá trị đơn hàng. | - Trên Mobile Customer, Timeline hoàn tất bước màu xanh ngọc (**`Đã giao`**).<br>- Mở mục **Tài khoản (`/account`)**: Tổng chi tiêu hợp lệ & tiến độ Hạng VIP (`CustomerLoyaltyProgress`) cập nhật tự động; nút **"Yêu cầu trả hàng / hoàn tiền"** xuất hiện trong chi tiết đơn. | [ ] |

---

## 5. KỊCH BẢN E2E 04: HỦY ĐƠN HÀNG, TRẢ HÀNG & HOÀN TIỀN (CANCELLATION & REFUND E2E)

> **Mục tiêu:** Kiểm tra tính toàn vẹn dữ liệu khi đơn hàng bị hủy hoặc hoàn trả: giữ nguyên kho nếu hủy `pending`, giải phóng `stock_reserved` (`release`) nếu Seller hủy đơn đã duyệt, hoàn `stock_on_hand` + `stock_available` (`return`) nếu trả hàng sau giao, khôi phục lượt dùng Voucher, và xử lý đúng trạng thái **Chờ hoàn tiền (`needsRefund`) → `refunded`**.

| Mã TC | Tình huống kiểm thử | Các bước thực hiện (Web & Mobile) | Kết quả mong đợi & Kiểm chứng dữ liệu | KQ |
|:---:|:---|:---|:---|:---:|
| **4.1** | **Hủy đơn `pending` (chưa giữ chỗ) vs. Seller hủy đơn đã giữ chỗ** | 1. Trên **Mobile (hoặc Web)**, Customer đặt 1 đơn hàng COD mới có áp dụng mã Voucher `X` với số lượng `1` sản phẩm `A` (`inventory` chưa đổi ở bước `pending`).<br>2. Vào ngay `/order/{orderId}` khi đơn vẫn đang `pending` → Bấm **"Hủy đơn hàng"** → Chọn/nhập lý do hủy → Xác nhận.<br>3. *(Bổ sung kiểm chứng)* Đặt đơn khác để Seller duyệt `pending → confirmed` (`stock_reserved +1`, `stock_available -1`), sau đó Seller hủy đơn đó. | - **Khách tự hủy `pending`:** Đơn chuyển sang **`canceled`**, **tồn kho không đổi** (do chưa giữ chỗ) và **mở khóa Voucher** `X` để dùng lại.<br>- **Seller hủy đơn đã giữ chỗ (`confirmed`/`packing`/`shipped`):** Xả `stock_reserved -1`, hoàn `stock_available +1` và ghi `stock_movements` loại **`release`**. | [ ] |
| **4.2** | **Hủy đơn đã thanh toán VietQR (`paid`) → Quy trình Hoàn tiền** | 1. Tạo 1 đơn hàng VietQR và hoàn tất thanh toán (`payment_status: paid`).<br>2. Seller hủy đơn (kèm lý do hủy).<br>3. Quan sát trạng thái thanh toán tại `/seller/orders` và trên Mobile của Customer.<br>4. Seller chuyển khoản hoàn tiền cho khách rồi bấm nút **"Xác nhận đã hoàn tiền"** trên `/seller/orders`. | - Ngay khi đơn `paid` chuyển sang `canceled`, `payment_status` giữ nguyên `'paid'` và cờ `order.needsRefund == true` hiển thị badge cảnh báo màu cam (**`Chờ hoàn tiền`**) trên cả Web Seller và Mobile Customer.<br>- Sau khi Seller bấm **"Xác nhận đã hoàn tiền"** (`refundOrderPayment`), `payment_status` đổi sang **`refunded`** kèm `refund_reason` trên `payments/{orderId}`. | [ ] |
| **4.3** | **Khách yêu cầu Trả hàng / Hoàn tiền trong 7 ngày sau khi đã nhận (`delivered`)** | 1. Trên **Mobile Customer**, mở một đơn hàng có trạng thái **`Đã giao (delivered)`**.<br>2. Bấm nút **"Yêu cầu trả hàng / hoàn tiền"** → Nhập lý do lỗi kỹ thuật / đổi trả trong 7 ngày → Gửi yêu cầu.<br>3. Trên **Web Seller (`/seller/orders`)**, kiểm tra đơn hàng và bấm xử lý duyệt hoàn trả & hoàn tiền. | - Đơn hàng gắn `return_requested: true` (`Trả hàng • Chờ hoàn tiền`) và đồng bộ lý do của khách cho Seller.<br>- Khi Seller xác nhận hoàn tiền (`refundOrderPayment`), `payment_status` chuyển sang **`refunded`**, tự động cộng lại `stock_on_hand` & `stock_available` và ghi `stock_movements` loại **`return`**. | [ ] |

---

## 6. KỊCH BẢN E2E 05: ĐỒNG BỘ ĐA THIẾT BỊ (WEB ↔ MOBILE) & CHỐNG RACE CONDITION TỒN KHO

> **Mục tiêu:** Chứng minh hệ thống hoạt động ổn định trong môi trường thực tế khi khách hàng dùng song song cả máy tính lẫn điện thoại, hoặc khi nhiều khách hàng cùng bấm mua sản phẩm cuối cùng trong kho.

| Mã TC | Tình huống kiểm thử | Các bước thực hiện chi tiết | Kết quả mong đợi | KQ |
|:---:|:---|:---|:---|:---:|
| **5.1** | **Thêm địa chỉ trên Mobile → Đặt hàng ngay trên Web** | 1. Mở **Mobile** (đăng nhập `customer@test.com`) → Vào `/account` (hoặc `/checkout`) → Bấm **"+ Thêm địa chỉ mới"**.<br>2. Chọn `Đà Nẵng` → `Quận Hải Châu` → Nhập số nhà `"123 Bạch Đằng"` → Tick **"Đặt làm địa chỉ mặc định"** → Lưu.<br>3. Mở **Web Desktop** (cùng tài khoản `customer@test.com`) tại màn `/checkout`. | Không cần F5 trình duyệt Web: Địa chỉ mới `"123 Bạch Đằng, Quận Hải Châu, Đà Nẵng"` với badge **`MẶC ĐỊNH`** xuất hiện ngay trên danh sách Sổ địa chỉ của Web, và banner phí vận chuyển tự động hiển thị **`Nội thành Đà Nẵng (Quận Hải Châu) — Miễn phí vận chuyển (0₫)`**. | [ ] |
| **5.2** | **Kiểm soát Tranh chấp Kho 2 Tầng: Web và Mobile cùng đặt món hàng cuối cùng (`stock_available = 1`)** | 1. Seller vào `/seller/inventory` chỉnh tồn kho khả dụng của Sản phẩm `S` về đúng **`1`** (`stock_available = 1`).<br>2. **Thiết bị 1 (Web Desktop - Tài khoản Customer A):** Thêm `1` sản phẩm `S` vào giỏ, vào `/checkout` điền sẵn thông tin.<br>3. **Thiết bị 2 (Mobile - Tài khoản Customer B):** Thêm `1` sản phẩm `S` vào giỏ, vào `/checkout` điền sẵn thông tin.<br>4. Bấm nút **"Xác nhận & Đặt hàng"** trên cả Web và Mobile cùng lúc; sau đó vào Web Seller (`/seller/orders`) duyệt lần lượt 2 đơn. | Nhờ cơ chế **Chống bán lố 2 tầng (`OrderRepository.validateStockSufficiency` & `SellerRepository.validateReservableStock` + `firestore.rules`)**:<br>- Cả 2 thiết bị có thể vượt qua bước đọc ở tầng 1 và tạo đơn `pending` qua `WriteBatch` (chưa trừ `inventory`).<br>- Khi Seller duyệt đơn đầu tiên (`pending → confirmed`), `stock_reserved` tăng lên `1` và `stock_available` về `0`.<br>- Khi Seller bấm duyệt đơn thứ hai, hệ thống chặn an toàn ở tầng 2 và báo rõ không đủ tồn kho khả dụng; đồng thời bất biến `stock_reserved <= stock_on_hand` và `stock_available >= 0` trong `firestore.rules` đảm bảo tuyệt đối **không âm kho**. | [ ] |
| **5.3** | **Admin đổi cấu hình Phí vận chuyển trên Web → Mobile cập nhật tức thì** | 1. Admin đăng nhập trên **Web** → Mở `/admin/settings` → Kéo xuống mục **`4. Bảng phí vận chuyển theo Khu vực (delivery_zones)`**.<br>2. Bấm nút **"Nạp bộ khu vực chuẩn"** (hoặc sửa phí của 1 tỉnh bất kỳ, VD: thêm `Quảng Ninh` — `Toàn Tỉnh/TP` — `20.000₫` rồi bấm **Thêm vùng**).<br>3. Trên **Mobile Customer**, mở `/checkout` và chọn địa chỉ thuộc `Quảng Ninh`. | Mobile nhận cấu hình mới từ Firestore và áp dụng ngay mức phí `20.000₫` cho `Quảng Ninh` mà không cần cài lại ứng dụng. | [ ] |

---

## 7. MA TRẬN KIỂM TRA GIAO DIỆN ĐÁP ỨNG (RESPONSIVE UI/UX WEB VS MOBILE)

Khi chạy các kịch bản E2E từ 01 đến 05, kiểm tra thêm các tiêu chí hiển thị đặc thù giữa **Web Desktop** và **Mobile**:

| Khu vực giao diện | Tiêu chí đạt trên Web Desktop (`≥ 960px`) | Tiêu chí đạt trên Mobile (`< 600px`) | Đánh giá |
|:---|:---|:---|:---:|
| **Màn Giỏ hàng (`/cart`)** | Chia 2 cột: Cột trái danh sách sản phẩm + chọn tất cả; Cột phải ghim card **Mã Khuyến Mãi Shop** và **Tóm tắt đơn hàng**. | Dồn 1 cột dọc; có thanh **`_MobileCartBottomBar`** cố định dưới đáy hiển thị Tổng thanh toán + Số tiền tiết kiệm + Nút **"Mua hàng (N)"**. | [ ] |
| **Màn Đặt hàng (`/checkout`)** | Chia 2 cột tỷ lệ `7:5`: Cột trái chứa Thông tin giao nhận, Hóa đơn VAT, Phương thức thanh toán; Cột phải chứa Danh sách SP đặt mua & Tóm tắt thanh toán. | Dồn 1 cột dọc theo đúng thứ tự thao tác tự nhiên; các nút chọn địa chỉ (`Thay đổi địa chỉ nhận hàng`, `Thêm địa chỉ mới`) tự động xuống dòng bằng `Wrap`, không bị lỗi `RenderFlex overflowed`. | [ ] |
| **Dialog Chọn Tỉnh/TP & Quận/Huyện** | Hiển thị hộp thoại giữa màn hình (`maxWidth: 440px, maxHeight: 540px`), ô tìm kiếm tự động focus (`autofocus: true`), gõ phím lọc danh sách mượt. | Hộp thoại co giãn vừa khít chiều ngang màn hình điện thoại, danh sách cuộn ngón tay mượt, badge `Free ship nội thành` / `Nội thành` / `Ngoại thành` hiển thị sắc nét, không đè lên tên Quận/Huyện. | [ ] |
| **Màn Thanh toán VietQR (`/qr-payment`)** | Khung mã QR đặt cạnh bảng thông tin chuyển khoản chi tiết, dễ quét bằng điện thoại từ màn hình máy tính. | Khung mã QR căn giữa màn hình điện thoại kèm các nút **"Sao chép STK"**, **"Sao chép Số tiền"**, **"Sao chép Nội dung"** để dán trực tiếp vào App Ngân hàng trên cùng chiếc điện thoại đó. | [ ] |
| **Màn Chi tiết đơn hàng (`/orders/{id}`)** | Stepper / Timeline 5 bước hiển thị ngang trực quan, bảng sản phẩm rộng rãi kèm đầy đủ cột Đơn giá, Số lượng, Thành tiền. | Timeline và danh sách sản phẩm co gọn theo chiều dọc, các nút thao tác (**"Hủy đơn hàng"**, **"Mua lại"**, **"Yêu cầu trả hàng"**) có diện tích chạm lớn (`≥ 44px`), dễ bấm bằng ngón cái. | [ ] |

---

## 8. BẢNG GHI NHẬN KẾT QUẢ CHẠY TEST THỰC TẾ (TEST EXECUTION LOG)

| Lần chạy | Ngày test | Người test | Thiết bị Web | Thiết bị Mobile | Tổng số bước Pass / Tổng số bước | Ghi chú / Mã đơn hàng đã tạo khi test |
|:---:|:---:|:---|:---|:---|:---:|:---|
| **Lần 1** | ..../..../2026 | Đặng Huy Hoàng | Chrome Desktop (Windows) | Android / Chrome DevTools Mobile | ..... / 24 | Mã đơn COD: `#.............`<br>Mã đơn VietQR: `#.............` |
| **Lần 2** | ..../..../2026 | .................... | ............................... | ........................................... | ..... / 24 | ...................................................... |
