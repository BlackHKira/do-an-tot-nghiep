# FORM RÀ SOÁT ĐỀ CƯƠNG BÁO CÁO ĐỒ ÁN TỐT NGHIỆP: HỆ THỐNG USE CASE & YÊU CẦU PHI CHỨC NĂNG

> **Mục đích sử dụng:** Biểu mẫu học thuật dùng để rà soát toàn bộ **26 Use Case (`UC-01` → `UC-26`)** và **16 Yêu cầu Phi chức năng (`NFR-01` → `NFR-16`)** giữa Sinh viên thực hiện và Giảng viên hướng dẫn (**TS. Đỗ Oanh Cường**), bảo đảm đề cương báo cáo phản ánh đúng **100% mã nguồn thực tế** trên Web & Mobile, phân cấp hợp lý độ sâu trình bày và có đủ bằng chứng thực nghiệm chứng minh cho từng tiêu chí.  
> **Hình thức:** Ma trận Đặc tả — Truy vết — Minh chứng — Nhận xét GVHD *(không phải checklist)*.

---

## PHẦN 1: THÔNG TIN ĐỀ TÀI & NGUYÊN TẮC RÀ SOÁT TRÌNH BÀY BÁO CÁO

### 1.1. Thông tin hành chính chuẩn
- **Trường:** Trường Đại học Thủy lợi — **Khoa / Bộ môn:** Công nghệ Thông tin — Hệ thống Thông tin
- **Tên đề tài:** *Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng*
- **Sinh viên thực hiện:** Đặng Huy Hoàng — **Lớp:** `64HTTT2` — **MSSV:** `2251162014`
- **Giảng viên hướng dẫn:** TS. Đỗ Oanh Cường (`cuongdo@tlu.edu.vn`)
- **Nền tảng mục tiêu:** Đa nền tảng **Single Codebase Flutter** — Web Desktop (`>= 900px`), Mobile Web / Android APK (`< 600px`) trên hạ tầng **Firebase Spark** + **Google Gemini API** + **SePay / VietQR EMVCo**

### 1.2. Nguyên tắc phân cấp trình bày Use Case & NFR trong quyển Báo cáo
Để báo cáo súc tích, không bị dàn trải quá dài mà vẫn làm nổi bật trọng tâm kỹ thuật khi bảo vệ trước Hội đồng:
1. **Đối với 26 Use Case (`UC-01` → `UC-26`):**
   - **Nhóm 6 UC cốt lõi (viết Bảng Đặc tả chi tiết đầy đủ** gồm *Tác nhân, Tiền điều kiện, Hậu điều kiện, Luồng sự kiện chính, Luồng ngoại lệ & Sơ đồ Sequence/Activity*): **`UC-07`**, **`UC-09`**, **`UC-12`**, **`UC-13`**, **`UC-15`**, **`UC-24`**.
   - **Nhóm 20 UC còn lại (trình bày dạng Bảng tổng hợp theo phân hệ** kèm mô tả ngắn gọn và ảnh chụp giao diện minh họa).
2. **Đối với 16 Yêu cầu Phi chức năng (`NFR-01` → `NFR-16`):**
   - Phân nhóm theo chuẩn **ISO/IEC 25010** (Hiệu năng, Bảo mật, Toàn vẹn dữ liệu & Độ tin cậy, Tương thích & UX, Khả năng bảo trì & DevSecOps).
   - Mỗi NFR bắt buộc gắn kèm: **Ngưỡng mục tiêu** → **Cơ chế cài đặt thực tế trong code** → **Số liệu thực nghiệm chứng minh** (hoặc giải trình đánh đổi trên gói Firebase Spark & lộ trình nâng cấp Blaze).

---

## PHẦN 2: BIỂU MẪU RÀ SOÁT HỆ THỐNG 26 USE CASE (`UC-01` → `UC-26`)

> **Quy ước thống nhất mã UC:** Toàn bộ quyển Báo cáo sử dụng **1 bộ mã chuẩn duy nhất `UC-01` → `UC-26`** bao phủ cả **Web Desktop** và **Mobile (Android APK / Mobile Web)**.

### 2.1. Nhóm A — Xác thực, Phân quyền & Bảo vệ Tuyến đường (`UC-01` → `UC-04`)
| Mã UC | Tên Use Case & Tác nhân | Mức độ viết | Nội dung nghiệp vụ cốt lõi cần trình bày | Sơ đồ / Minh họa đề xuất | Vị trí trong Báo cáo | Ghi chú rà soát GVHD |
|:---:|:---|:---:|:---|:---|:---|:---|
| **UC-01** | **Đăng ký tài khoản mới**<br>*(Khách vãng lai)* | Bảng tổng hợp | Đăng ký bằng Email/Mật khẩu qua Firebase Auth; `firestore.rules` cưỡng chế `role == 'customer'`, `is_active == true`, `created_at == now()` để chặn tự nâng quyền ngay lúc tạo tài khoản. | Use Case Nhóm A + Ảnh form Đăng ký Web/Mobile | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-02** | **Đăng nhập & Ghi nhớ phiên**<br>*(Guest, Customer, Seller, Admin)* | Bảng tổng hợp | Xác thực qua Firebase Auth, đồng bộ hồ sơ `users/{uid}` realtime, lưu trạng thái *Remember Me* qua `SharedPreferences`, điều hướng về trang chủ hoặc panel đúng vai trò. | Ảnh form Đăng nhập nền sáng Stitch Minimal | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-03** | **Quên mật khẩu & Đặt lại mật khẩu**<br>*(Mọi vai trò)* | Bảng tổng hợp | Gửi email khôi phục mật khẩu từ hộp thoại `ForgotPasswordDialog`; xác thực mã `oobCode` hợp lệ/hết hạn tại màn `/reset-password` và cập nhật mật khẩu mới. | Ảnh hộp thoại Quên MK & màn `/reset-password` | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-04** | **Đăng xuất & Bảo vệ Route Guard**<br>*(Người dùng đã ĐN)* | Bảng tổng hợp | `RouteGuardPolicy` + `RouteGuardNotifier` kiểm tra trạng thái đăng nhập và `requiredRole` trước khi vào `/account`, `/checkout`, `/orders`, `/seller/*`, `/admin/*`; tự động chuyển hướng khi sai quyền hoặc đang tải phiên. | Sơ đồ luồng Route Guard | Ch.2 (2.2), Ch.3 (3.1–3.2) | |

### 2.2. Nhóm B — Cửa hàng Công khai, Catalog, Thu cũ Đổi mới & Chatbot AI (`UC-05` → `UC-09`)
| Mã UC | Tên Use Case & Tác nhân | Mức độ viết | Nội dung nghiệp vụ cốt lõi cần trình bày | Sơ đồ / Minh họa đề xuất | Vị trí trong Báo cáo | Ghi chú rà soát GVHD |
|:---:|:---|:---:|:---|:---|:---|:---|
| **UC-05** | **Xem Trang chủ & Showcase Danh mục**<br>*(Guest, Customer)* | Bảng tổng hợp | Hiển thị Hero Flash Sale, dải danh mục động (`activeCategoriesProvider`), dải sản phẩm nổi bật ghép tồn kho realtime từ `inventory` và thông tin cửa hàng từ `settings/store`. | Ảnh Trang chủ Web Desktop & Mobile | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-06** | **Duyệt Danh mục, Tìm kiếm & Lọc SP**<br>*(Guest, Customer)* | Bảng tổng hợp | Duyệt 200+ SP theo danh mục (`/category?cat=...`), tìm kiếm tiếng Việt không dấu (`normalizeSearch`), lọc theo khoảng giá/tình trạng kho, giữ lịch sử stack điều hướng để bấm 1 nút `← Quay lại` mượt mà. | Ảnh màn `/category` Web & Drawer Mobile | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-07** | **Xem Chi tiết SP, Biến thể & Định giá Thu cũ Đổi mới**<br>*(Guest, Customer)* | **Đặc tả chi tiết** | Xem thông số kỹ thuật (`specs`), bảng so sánh, chọn biến thể `options` (đổi ảnh & giá động), kiểm tra tồn kho khả dụng; **Định giá Thu cũ Đổi mới 3 bước** (24 thiết bị mẫu, trợ giá tối đa `2.500.000₫`, lưu phiếu định giá `tradeInProvider` tính số tiền bù lên đời trực tiếp trên trang chi tiết SP); bấm *Thêm vào giỏ* hoặc *Mua ngay*. | Activity Diagram Chọn SP & Thu cũ + Ảnh màn `/product/:id` & Dialog Thu cũ 3 bước | Ch.2 (2.2, 2.3), Ch.3 (3.2) | |
| **UC-08** | **Xem Hệ thống Trang Thông tin & Tuyển dụng**<br>*(Mọi vai trò)* | Bảng tổng hợp | Xem 7 chủ đề tĩnh (`/info/:topic`: Giới thiệu, Tuyển dụng đọc từ `careers`, Liên hệ, Bảo hành, Đổi trả 7 ngày, Thanh toán, Tra cứu đơn) đồng bộ động từ `StoreSettings`. | Ảnh màn `/info/careers` & Footer đồng nhất | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-09** | **Tư vấn Mua sắm qua Trợ lý AI Chatbot (Gemini + RAG)**<br>*(Guest, Customer)* | **Đặc tả chi tiết** | Trợ lý AI dạng khung nổi (`ChatPanel`) trên Web và toàn màn hình (`/chat`) trên Mobile; `RagKnowledgeService` trích xuất tối đa 100 SP + thông số + tồn kho realtime làm ngữ cảnh; `GeminiChatService` dùng System Prompt chống ảo giác, xử lý `HTTP 429` bằng Multi-Model Failover + Local RAG Fallback, hiển thị thẻ SP tương tác bấm mở thẳng `/product/:id`. | Sequence Diagram Chatbot RAG + Ảnh khung chat kèm thẻ gợi ý SP | Ch.2 (2.2, 2.3), Ch.3 (3.5) | |

### 2.3. Nhóm C — Tài khoản, Sổ địa chỉ 63 Tỉnh/TP, Giỏ hàng, Checkout & Đơn hàng (`UC-10` → `UC-14`)
| Mã UC | Tên Use Case & Tác nhân | Mức độ viết | Nội dung nghiệp vụ cốt lõi cần trình bày | Sơ đồ / Minh họa đề xuất | Vị trí trong Báo cáo | Ghi chú rà soát GVHD |
|:---:|:---|:---:|:---|:---|:---|:---|
| **UC-10** | **Quản lý Hồ sơ, Hạng VIP & Sổ địa chỉ 63 Tỉnh/TP**<br>*(Customer)* | Bảng tổng hợp | Cập nhật hồ sơ, xem tiến độ 4 hạng thành viên VIP (`CustomerLoyaltyProgress` tính tự động từ đơn hợp lệ); **Sổ địa chỉ Cascading 63 Tỉnh/TP → 706 Quận/Huyện** (`VnLocations`, tìm không dấu, tự xóa quận cũ khi đổi tỉnh, phân loại `Nội thành`/`Ngoại thành`). | Ảnh màn `/account` & Dialog Cascading 63 Tỉnh/TP | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-11** | **Quản lý Giỏ hàng, Tách biệt Mua ngay & Voucher**<br>*(Guest, Customer)* | Bảng tổng hợp | Gom nhóm biến thể bằng khóa tổ hợp `cartKey`, chọn/bỏ chọn dòng hàng còn tồn, áp dụng Voucher (giới hạn 1 lần/TK); **tách biệt hoàn toàn luồng Mua ngay (`buyNowItemProvider`, `/checkout?mode=buy_now`)** để không cộng dồn hay làm mất sản phẩm đang có trong Giỏ. | Ảnh `/cart` Desktop 2 cột & Mobile Sticky Bottom Bar | Ch.2 (2.2), Ch.3 (3.2) | |
| **UC-12** | **Đặt hàng Checkout, Phí ship 4 tầng & Hóa đơn VAT**<br>*(Customer)* | **Đặc tả chi tiết** | Khớp phí ship 4 tầng (`0₫` / `15.000₫` / `20.000₫–25.000₫` / `35.000₫` + miễn phí VIP); validate Hóa đơn VAT điện tử; kiểm tra tồn kho tầng 1 (`validateStockSufficiency`) và chạy **`WriteBatch` nguyên tử** với Idempotency Key `orderId` tạo `orders/{id}` (`pending`, `unpaid`) + `items` + `history` + xóa các dòng đã mua khỏi giỏ (`clearFromCart: !isBuyNowMode`); **chưa ghi vào `inventory` ở trạng thái `pending`**. | Sequence Diagram Đặt hàng WriteBatch + Ảnh `/checkout` Web 7:5 & Mobile 1 cột | Ch.2 (2.2, 2.3), Ch.3 (3.2) | |
| **UC-13** | **Thanh toán VietQR EMVCo & Đối soát SePay 4 kịch bản**<br>*(Customer)* | **Đặc tả chi tiết** | Sinh mã QR động chuẩn Napas 24/7 (`VietQrHelper`); đếm ngược thời hạn **15 phút** từ `created_at` (tự động hủy quá hạn trên 4 màn hình `/qr`, `/orders`, `/order/:id`, `/seller/orders`); đối soát SePay qua Proxy (`scripts/sepay_proxy.mjs` + `SepayService`) xử lý đủ 4 kịch bản: *Chưa CK (chặn bấm giả)*, *Chuyển thiếu (cộng dồn & tự đổi QR sang số tiền còn thiếu)*, *Chuyển đủ*, *Chuyển dư (cảnh báo hoàn tiền thừa + `traceId`)*. | Sequence Diagram Đối soát SePay 4 kịch bản + Ảnh `/qr` Web & Mobile | Ch.2 (2.2, 2.3), Ch.3 (3.2) | |
| **UC-14** | **Theo dõi Tiến trình, Hủy đơn & Trả hàng 7 ngày**<br>*(Customer)* | Bảng tổng hợp | Theo dõi Timeline 5–6 bước realtime; khách tự hủy đơn `pending` (bắt buộc nhập lý do, tồn kho không đổi, mở khóa Voucher); hủy đơn đã `paid` hiển thị cờ `needsRefund` (*Chờ hoàn tiền*); gửi yêu cầu trả hàng trong **7 ngày** sau `delivered` (`return_requested`). | State Diagram Vòng đời Đơn hàng + Ảnh `/orders` & `/order/:id` | Ch.2 (2.2, 2.3), Ch.3 (3.2) | |

### 2.4. Nhóm D — Phân hệ Người bán (`Seller Panel`: `UC-15` → `UC-18`)
| Mã UC | Tên Use Case & Tác nhân | Mức độ viết | Nội dung nghiệp vụ cốt lõi cần trình bày | Sơ đồ / Minh họa đề xuất | Vị trí trong Báo cáo | Ghi chú rà soát GVHD |
|:---:|:---|:---:|:---|:---|:---|:---|
| **UC-15** | **Xử lý Đơn hàng Realtime, Giữ chỗ/Trừ kho & Hoàn tiền**<br>*(Seller, Admin)* | **Đặc tả chi tiết** | Nhận đơn `pending` realtime; duyệt `pending → confirmed` chạy kiểm tra tầng 2 (`validateReservableStock`) mới giữ chỗ (`stock_reserved +Q`, `stock_available -Q`, `reserve`); chuyển `packing → shipped → delivered` mới trừ thực tế (`stock_on_hand -Q`, `stock_reserved -Q`, `sale_online`) và tự tạo `payments` `paid` cho COD (`codHasProof()`); hủy đơn đã giữ chỗ (`release`) và xác nhận hoàn tiền (`refunded` + `return` nếu trả hàng sau giao). | Activity Diagram Xử lý Đơn Seller + Ảnh `/seller/orders` | Ch.2 (2.2, 2.3), Ch.3 (3.3) | |
| **UC-16** | **Quản lý Sản phẩm, Biến thể & Import CSV**<br>*(Seller, Admin)* | Bảng tổng hợp | CRUD sản phẩm tách biệt khỏi `inventory`, nén ảnh Base64 (`<= 700KB`) + bộ nhớ đệm LRU (`Base64ImageCache`), cấu hình thông số `specs`, nhóm biến thể `options` và nhập hàng loạt từ CSV. | Ảnh `/seller/products` & Form thêm/sửa SP | Ch.2 (2.2), Ch.3 (3.3) | |
| **UC-17** | **Quản lý Tồn kho, Phiếu kho & Maker-Checker**<br>*(Seller, Admin)* | Bảng tổng hợp | Nhập kho, điều chỉnh tồn kho kèm lý do bắt buộc ghi vào `stock_movements` bất biến; áp dụng **Maker-Checker** gắn cờ `requires_admin_review` khi điều chỉnh lớn (`|Δ| >= 20` hoặc giảm kho) và trần `withinSellerDeltaCap()` (`<= 200` trong `firestore.rules`). | Ảnh `/seller/inventory` & Tab `stock_movements` | Ch.2 (2.2), Ch.3 (3.3) | |
| **UC-18** | **Quản lý Doanh thu & Xuất Báo cáo CSV**<br>*(Seller, Admin)* | Bảng tổng hợp | Thống kê doanh thu theo khoảng thời gian, lọc đơn đã thanh toán/hoàn tất (`revenue_calculator.dart`), xem chi tiết từng đơn doanh thu và xuất file CSV (`csv_exporter`). | Ảnh `/seller/revenue` | Ch.2 (2.2), Ch.3 (3.3) | |

### 2.5. Nhóm E — Phân hệ Quản trị Hệ thống (`Admin Panel`: `UC-19` → `UC-26`)
| Mã UC | Tên Use Case & Tác nhân | Mức độ viết | Nội dung nghiệp vụ cốt lõi cần trình bày | Sơ đồ / Minh họa đề xuất | Vị trí trong Báo cáo | Ghi chú rà soát GVHD |
|:---:|:---|:---:|:---|:---|:---|:---|
| **UC-19** | **Xem Dashboard Tổng quan KPI & System Overview**<br>*(Admin, Seller)* | Bảng tổng hợp | Tổng hợp KPI doanh thu, đơn hàng theo trạng thái, cảnh báo tồn kho thấp/đơn chờ xử lý và tổng quan vận hành toàn hệ thống realtime. | Ảnh `/admin/dashboard` | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-20** | **Quản lý Người dùng, Phân quyền & Customer 360°**<br>*(Admin)* | Bảng tổng hợp | Xem hồ sơ tổng hợp **Customer 360°** (thông tin, địa chỉ, lịch sử đơn, hạng VIP), đổi vai trò `customer`/`seller`/`admin` và khóa/mở khóa tài khoản; bảo vệ Root Admin (`isRootAdminDoc`) ở tầng `firestore.rules`. | Ảnh `/admin/users` & Dialog Customer 360° | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-21** | **Quản lý Danh mục Sản phẩm**<br>*(Admin)* | Bảng tổng hợp | Tạo, sửa, sắp xếp `sort_order`, bật/tắt `is_active` và xem danh sách sản phẩm thuộc từng danh mục. | Ảnh `/admin/categories` | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-22** | **Quản lý Hóa đơn VAT & Kế toán**<br>*(Admin)* | Bảng tổng hợp | Tra cứu các đơn hàng có yêu cầu xuất hóa đơn GTGT điện tử (`InvoiceInfo`: MST, tên công ty, địa chỉ, email), đối soát trạng thái phát hành và ghi nhận `audit_logs`. | Ảnh `/admin/invoices` | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-23** | **Quản lý Cửa hàng / Chi nhánh**<br>*(Admin)* | Bảng tổng hợp | Quản lý danh sách chi nhánh cửa hàng (`stores`), địa chỉ, hotline, trạng thái hoạt động phục vụ vận hành và hiển thị. | Ảnh `/admin/stores` | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-24** | **Can thiệp Ngoại lệ Break-Glass (`DEFCON-1`)**<br>*(Admin)* | **Đặc tả chi tiết** | Cho phép Admin xử lý tình huống khẩn cấp (sửa giá SP có định dạng hàng nghìn, điều chỉnh tồn kho không bị giới hạn trần Seller, cưỡng chế chuyển trạng thái đơn ngoại lệ); mọi thao tác bắt buộc ghi vết vào `audit_logs` bất biến kèm `Diff Payload`. | Activity Diagram Break-Glass + Ảnh `/admin/break-glass` | Ch.2 (2.2, 2.3), Ch.3 (3.4) | |
| **UC-25** | **Quản trị Tuyển dụng & Nội dung Footer**<br>*(Admin)* | Bảng tổng hợp | Biên tập, đăng tải tin tuyển dụng (`careers`) và chỉnh sửa nội dung chính sách/liên hệ hiển thị đồng bộ trên Footer và `/info/:topic`. | Ảnh `/admin/content` | Ch.2 (2.2), Ch.3 (3.4) | |
| **UC-26** | **Cấu hình Cửa hàng 6 khối, Vùng ship & Audit Logs**<br>*(Admin)* | Bảng tổng hợp | Cấu hình thông tin shop, tài khoản VietQR, AI Chatbot, bộ nạp **14 vùng ship chuẩn (`delivery_zones`)**; tra cứu nhật ký kiểm toán bất biến `audit_logs` theo hành động/thời gian. | Ảnh `/admin/settings` & `/admin/audit-logs` | Ch.2 (2.2), Ch.3 (3.4) | |

---

## PHẦN 3: BIỂU MẪU RÀ SOÁT 16 YÊU CẦU PHI CHỨC NĂNG (`NFR-01` → `NFR-16`)

> **Chuẩn phân loại:** Sắp xếp theo 5 nhóm chất lượng phần mềm **ISO/IEC 25010**, tách bạch giữa **phần đã kiểm chứng bằng số liệu** và **đánh đổi kiến trúc trên gói Firebase Spark**.

### 3.1. Nhóm 1 — Hiệu năng & Tối ưu tải (`Performance Efficiency`)
| Mã NFR | Tên & Ngưỡng mục tiêu | Giải pháp kỹ thuật cài đặt thực tế | Bằng chứng kiểm chứng (Số liệu thực nghiệm) | Vị trí trong Báo cáo | Ghi chú GVHD |
|:---:|:---|:---|:---|:---|:---|
| **NFR-01** | **Tốc độ tải Catalog & Phản hồi Firestore**<br>*(Mục tiêu: `< 2s` tải trang & `< 300ms` truy vấn)* | Tải trước dữ liệu cần thiết, tách ảnh sang `ProductImage` riêng, đánh 10 chỉ mục phức hợp (`firestore.indexes.json`), giới hạn query `.limit(...)`. | Đo tải đồng thời **10 → 30 → 50 VU**: Hosting & Firestore đạt **100% thành công**, độ trễ trung vị `p50` Firestore đạt **`127–132 ms`**. | Ch.1 (1.3), Ch.4 (4.4) | |
| **NFR-02** | **Tốc độ phản hồi AI Chatbot**<br>*(Mục tiêu: `3–5s` / lượt hỏi)* | `RagKnowledgeService` trích lọc ngữ cảnh gọn (`limit: 100` SP); gọi trực tiếp Gemini REST API kèm cơ chế timeout & Multi-Model Failover. | Kiểm thử tích hợp `test/ai_chatbox_integration_test.dart` & `test/chat_panel_test.dart` (6/6 ca pass). | Ch.1 (1.4), Ch.3 (3.5) | |
| **NFR-15** | **Tối ưu tải ban đầu Flutter Web**<br>*(Mục tiêu: Giảm bundle Storefront & `< 100ms` phản hồi đầu)* | **`DeferredRouteLoader`** tách 15 màn Seller/Admin khỏi bundle khách; **Branded Instant Splash** (`web/index.html`) hiển thị tức thì; **ETag `Cache-Control`** (`firebase.json`) + **LRU Cache** giải mã ảnh Base64. | `lib/core/widgets/deferred_route_loader.dart` + `test/image_cache_helper_test.dart` (5/5 ca pass) + `flutter build web --pwa-strategy=none`. | Ch.2 (2.5), Ch.3 (3.1) | |

### 3.2. Nhóm 2 — Bảo mật & An toàn dữ liệu (`Security`)
| Mã NFR | Tên & Ngưỡng mục tiêu | Giải pháp kỹ thuật cài đặt thực tế | Bằng chứng kiểm chứng (Số liệu thực nghiệm) | Vị trí trong Báo cáo | Ghi chú GVHD |
|:---:|:---|:---|:---|:---|:---|
| **NFR-05** | **Bảo mật Zero-Trust tầng Server (`firestore.rules`)**<br>*(Không phụ thuộc ẩn/hiện nút UI)* | Viết chặt `firestore.rules` (`rules_version = '2'`) với ngoặc đơn tường minh: kiểm tra `role` trực tiếp từ `users/{uid}`, tách `products`/`inventory`, khóa `audit_logs`/`stock_movements` bất biến, bảo vệ Super-Admin gốc (`isRootAdminDoc`), giới hạn `settings/sepay_feed` cho `signedIn()`. | **49/49 ca test bảo mật pass** trên Firebase Local Emulator (`tests/firestore.rules.test.mjs`). | Ch.2 (2.4), Ch.3 (3.3.1–3.3.4), Ch.4 (4.2) | |
| **NFR-07** | **Chống lỗi hiển thị & Tiêm mã độc (XSS / Markdown)** | Làm sạch chuỗi đầu vào bằng `sanitizeMarkdown` (`lib/core/markdown.dart`) và giới hạn độ dài trường ghi chú (`<= 250` ký tự), lý do hủy/trả (`<= 500` ký tự) ở cả Client và `firestore.rules`. | `test/markdown_test.dart` (**14/14 ca pass**, đạt **100% coverage** tệp `markdown.dart`). | Ch.2 (2.4), Ch.4 (4.2) | |
| **NFR-10** | **Quản lý Bí mật (Secrets) & Bảo mật API Key** | - **Tách biệt `secrets/integrations`:** Lưu khóa tích hợp nhạy cảm ở `secrets/integrations` với `allow read, write: if isAdmin();` trong `firestore.rules` (chặn hoàn toàn Guest/Customer/Seller, chỉ Admin đọc/ghi trên trang cấu hình hoặc Admin SDK/Proxy), tách khỏi `settings/store` & `settings/chatbot` và khóa `settings/sepay_feed` chỉ cho `signedIn()`.<br>- **Giảm thiểu rủi ro:** Tách Proxy `scripts/sepay_proxy.mjs` đọc `secrets/integrations` và giữ `SEPAY_API_KEY` phía server (`hasProxyConfigured`), mask thông tin sao kê trên `sepay_feed`, che khóa `_obscureSepay`, giới hạn Referrer/Package Name+SHA-1 cho `GEMINI_API_KEY`, xóa `FIREBASE_SERVICE_ACCOUNT` bằng `trap` trong `scripts/deploy.sh`.<br>- **Lộ trình Blaze:** Nâng cấp Cloud Functions + Secret Manager đọc trực tiếp `secrets/integrations`. | Đã kiểm chứng `SepayService` gọi Proxy không cần token client + `node --check scripts/sepay_proxy.mjs` + `test/sepay_payment_verification_test.dart` (**11/11 ca pass**) + Rules chặn client đọc/ghi `secrets/integrations` & chặn Guest đọc `settings/sepay_feed`. | Ch.3 (3.3.5), Ch.4 (4.5) | |
| **NFR-16** | **Kiểm soát Bảo mật Web & Chất lượng Code (DevSecOps)** | Bổ sung bộ **OWASP Security Headers** trong `firebase.json` (`X-Content-Type-Options: nosniff`, `X-Frame-Options: SAMEORIGIN`, `Referrer-Policy`, `Permissions-Policy`, `HSTS`, `CORP`, `COOP`, `CSP` kèm `frame-ancestors`/`form-action`/`base-uri`); thiết lập workflow **Sonar (`sonar.yml`)** và **OWASP ZAP Full Active Scan (`zap.yml`)**. | Báo cáo Coverage thực tế từ `lcov.info`: **`137` tệp thực thi (`154` tệp Dart `< 1.000` LOC), `11.874 / 20.833` dòng = `57.00%`** (Storefront `68%–85%`), kèm báo cáo HTML/MD trực quan. | Ch.3 (3.6), Ch.4 (4.2) | |

### 3.3. Nhóm 3 — Toàn vẹn dữ liệu & Độ tin cậy (`Reliability & Data Integrity`)
| Mã NFR | Tên & Ngưỡng mục tiêu | Giải pháp kỹ thuật cài đặt thực tế | Bằng chứng kiểm chứng (Số liệu thực nghiệm) | Vị trí trong Báo cáo | Ghi chú GVHD |
|:---:|:---|:---|:---|:---|:---|
| **NFR-04** | **Chống bán vượt tồn kho & Toàn vẹn Kho**<br>*(Tuyệt đối không âm kho)* | Bảo vệ 2 tầng: (1) `OrderRepository.validateStockSufficiency` lúc đặt đơn; (2) `SellerRepository.validateReservableStock` lúc duyệt `confirmed` + bất biến `Δavailable == Δon_hand − Δreserved` & `stock_reserved <= stock_on_hand` trong `firestore.rules` + Maker-Checker (`requires_admin_review` khi `\|Δ\| >= 20`). | Unit test `sepay_payment_verification_test.dart` + Emulator Rules `inventory` (5/5 ca pass) + Kịch bản `E2E-05`. | Ch.2 (2.4), Ch.3 (3.3), Ch.4 (4.3) | |
| **NFR-08** | **Tính Lũy đẳng (Idempotency) & Chống thao tác kép** | Sinh `orderId` duy nhất 1 lần khi mở `/checkout` để chống tạo đơn trùng khi bấm đúp; khóa nút khi đang gửi; `payments/{orderId}` dùng `docID == orderId`; `customerConfirmVietQR()` khóa chuyển trạng thái đơn và chỉ cho phép sửa `['payment_status', 'updated_at']` *(đánh đổi có kiểm soát trên Spark do không có Cloud Functions Webhook, bù trừ bằng kiểm soát đối soát của Seller trước khi duyệt đơn)*. | `OrderRepository.newOrderId()` + `firestore.rules` (`payments/{orderId}`, `customerConfirmVietQR`, `validOrder`) + `E2E-01`, `E2E-02`. | Ch.2 (2.4), Ch.3 (3.2) | |
| **NFR-09** | **Kiểm soát Tải & Xử lý Quá giới hạn Chatbot (Rate Limit 429)** | Khóa gửi tuần tự khi AI đang phản hồi (`isSending`), giới hạn ngữ cảnh RAG (`limit: 100` SP), bắt lỗi `HTTP 429` từ Gemini API để tự động **Multi-Model Failover** sang model dự phòng và chuyển mượt sang **Local RAG Fallback** *(không giới hạn cứng 20 tin/phút ở client để tránh gián đoạn phiên tư vấn)*. | `GeminiChatService` (`lib/features/chat/gemini_chat_service.dart`) + `test/ai_chatbox_integration_test.dart` (4/4 ca pass). | Ch.3 (3.5), Ch.4 (4.2) | |
| **NFR-11** | **Nhất quán Thời gian UTC & Hạn thanh toán 15 phút** | Toàn bộ mốc thời gian lưu `FieldValue.serverTimestamp()` (UTC) trên Firestore; đổi múi giờ địa phương ở tầng hiển thị; tính hạn VietQR **15 phút** theo `created_at + 15m` đồng bộ trên 4 màn hình (`/qr`, `/orders`, `/order/:id`, `/seller/orders`). | `Order.vietQrPaymentWindow` + `test/sepay_payment_verification_test.dart` + `test/order_refund_flow_test.dart` (19/19 ca pass). | Ch.2 (2.4), Ch.3 (3.2) | |
| **NFR-14** | **Khả năng Chịu lỗi & Tự phục hồi Kết nối** | Cloud Firestore SDK tự động reconnect và đồng bộ lại snapshot realtime; SePay kiểm tra `apiReachable` chống sự cố mạng; Chatbot tự động fallback nội bộ khi mất mạng hoặc hết quota API. | `SepayPaymentCheckResult.apiReachable` + `test/ai_chatbox_integration_test.dart`. | Ch.3 (3.2, 3.5) | |

### 3.4. Nhóm 4 — Tính tương thích & Trải nghiệm người dùng (`Compatibility & Usability`)
| Mã NFR | Tên & Ngưỡng mục tiêu | Giải pháp kỹ thuật cài đặt thực tế | Bằng chứng kiểm chứng (Số liệu thực nghiệm) | Vị trí trong Báo cáo | Ghi chú GVHD |
|:---:|:---|:---|:---|:---|:---|
| **NFR-03** | **Đa nền tảng Single Codebase & Responsive Web/Mobile** | 1 mã nguồn Flutter chạy cho Web Desktop (`>= 900px`, bố cục 2 cột) và Mobile (`< 600px` / Android APK, 1 cột + Bottom Bar); Conditional Imports (`_web.dart` vs `_stub.dart`); thống nhất đúng **1 nút `← Quay lại` / `← Về trang chủ`** trên mọi màn con. | `test/mobile_responsive_test.dart` (12/12 ca), `test/customer_mobile_ui_test.dart` (10/10 ca), kiểm thử thực tế trên `Medium_Phone_API_37.0` (`emulator-5554`). | Ch.1 (1.3), Ch.2 (2.5), Ch.4 (4.3) | |
| **NFR-12** | **Truy cập Công khai không bắt buộc Đăng nhập** | Mở quyền `allow read: if true` cho `categories`, `products`, `specs`, `inventory`, `careers`, `delivery_zones`, `settings/*` để khách vãng lai tự do duyệt sản phẩm, định giá thu cũ và hỏi Chatbot trước khi cần đăng nhập ở bước thanh toán. | `firestore.rules` (`products`, `categories`, `inventory`) + `tests/firestore.rules.test.mjs`. | Ch.2 (2.1), Ch.3 (3.3) | |

### 3.5. Nhóm 5 — Khả năng bảo trì, Kinh tế & Vận hành (`Maintainability & DevOps`)
| Mã NFR | Tên & Ngưỡng mục tiêu | Giải pháp kỹ thuật cài đặt thực tế | Bằng chứng kiểm chứng (Số liệu thực nghiệm) | Vị trí trong Báo cáo | Ghi chú GVHD |
|:---:|:---|:---|:---|:---|:---|
| **NFR-06** | **Tối ưu Chi phí Vận hành 0₫ (Firebase Spark & Free Tier)** | Thiết kế toàn bộ kiến trúc chạy trên **Firebase Spark miễn phí** (Hosting + Auth + Firestore + Rules, không cần Blaze Cloud Functions), dùng ảnh Base64 nén `<= 700KB` thay Storage trả phí, dùng Gemini Free Tier & SePay API v2. | Tài liệu phân tích hạn mức Spark (`50k` reads / `20k` writes / ngày, `1GB` storage, `10GB/tháng` Hosting) và khả năng mở rộng. | Ch.1 (1.5), Ch.4 (4.4) | |
| **NFR-13** | **Kiểm thử Tự động Đa tầng & CI/CD Song song theo Tag** | 3 tầng tự động: Dart Unit/Widget/Integration (`flutter test --concurrency=4`), Firestore Security Rules Emulator (`npm run test:rules:emulator`), và E2E Web↔Mobile 5 kịch bản; pipeline `.github/workflows/cicd.yml` chạy song song (`rules`, `test`, `build`, `build-apk`) → `Auto CD` cho cả `stag_*` và `prod_*`. | **369 ca kiểm thử tự động (0 skipped)** (**320/320 ca Flutter + 49/49 ca Rules Emulator**), `dart analyze` 0 lỗi, `lcov.info` **57.00%** (`137` tệp thực thi). | Ch.3 (3.6), Ch.4 (4.1–4.3) | |

---

## PHẦN 4: MA TRẬN TRUY VẾT (`USE CASE ↔ NFR ↔ CHƯƠNG BÁO CÁO`) & GHI NHẬN Ý KIẾN GVHD

### 4.1. Ma trận Truy vết Nhanh phục vụ Rà soát với GVHD
| Phân hệ / Nhóm Use Case | Các NFR ràng buộc trực tiếp | Vị trí trình bày trong Báo cáo ĐATN | Minh chứng kỹ thuật đối chiếu |
|:---|:---|:---|:---|
| **Nhóm A (`UC-01` → `UC-04`)** — Xác thực & Route Guard | `NFR-05`, `NFR-03`, `NFR-13` | Ch.2 (2.2), Ch.3 (3.1, 3.2), Ch.4 (4.2) | `firestore.rules` (`users`), `route_guard_policy_test.dart` (13 ca), `auth_*_test.dart` (37 ca) |
| **Nhóm B (`UC-05` → `UC-09`)** — Catalog, Thu cũ Đổi mới & Chatbot RAG | `NFR-01`, `NFR-02`, `NFR-07`, `NFR-09`, `NFR-12`, `NFR-14`, `NFR-15` | Ch.2 (2.2, 2.3), Ch.3 (3.2, 3.5), Ch.4 (4.2, 4.4) | `trade_in_estimator_test.dart` (4 ca), `ai_chatbox_integration_test.dart` (4 ca), `markdown_test.dart` (14 ca), Load test 10–50 VU |
| **Nhóm C (`UC-10` → `UC-14`)** — Địa chỉ 63 Tỉnh/TP, Giỏ/Mua ngay, Checkout, VietQR/SePay | `NFR-03`, `NFR-04`, `NFR-08`, `NFR-10`, `NFR-11`, `NFR-14` | Ch.2 (2.2–2.5), Ch.3 (3.2, 3.3.5), Ch.4 (4.2, 4.3) | `delivery_zones_and_locations_test.dart` (10 ca), `sepay_payment_verification_test.dart` (11 ca), `order_refund_flow_test.dart` (19 ca), `E2E-01..05` |
| **Nhóm D (`UC-15` → `UC-18`)** — Seller Panel (Đơn hàng, Kho, Maker-Checker) | `NFR-04`, `NFR-05`, `NFR-08`, `NFR-11`, `NFR-15` | Ch.2 (2.2, 2.3), Ch.3 (3.3), Ch.4 (4.2, 4.3) | `firestore.rules` (`inventory`, `stock_movements`, `payments`), `mobile_responsive_test.dart`, `E2E-03..05` |
| **Nhóm E (`UC-19` → `UC-26`)** — Admin Panel, Break-Glass & Vận hành | `NFR-05`, `NFR-06`, `NFR-10`, `NFR-13`, `NFR-15`, `NFR-16` | Ch.2 (2.2, 2.4), Ch.3 (3.3.5, 3.4, 3.6), Ch.4 (4.2, 4.4) | `admin_break_glass_test.dart`, `admin_*_test.dart` (22 ca), `tests/firestore.rules.test.mjs` (49 ca), Sonar (`57.00%`), OWASP ZAP |

### 4.2. Bảng Ghi nhận Ý kiến Rà soát của Giảng viên Hướng dẫn (TS. Đỗ Oanh Cường)
| Ngày rà soát | Nội dung đang rà soát (`UC` / `NFR` / Chương) | Ý kiến góp ý / Yêu cầu điều chỉnh của GVHD | Phương án chỉnh sửa đã thống nhất |
|:---:|:---|:---|:---|
| ..../..../2026 | | | |
| ..../..../2026 | | | |
| ..../..../2026 | | | |
