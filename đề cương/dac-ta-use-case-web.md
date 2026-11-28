# ĐẶC TẢ USE CASE TOÀN DIỆN ỨNG DỤNG WEB — DHHSHOP

> **Đề tài:** Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)  
> **Sinh viên thực hiện:** Đặng Huy Hoàng — MSSV: 2251162014 — Lớp: 64HTTT2  
> **Giảng viên hướng dẫn:** TS. Đỗ Oanh Cường  
> **Phạm vi tài liệu:** Toàn bộ phân hệ Web (`Customer Storefront`, `Seller Panel`, `Admin Panel`) đối chiếu trực tiếp với mã nguồn Flutter Web (`C:\code\do-an-tot-nghiep`) và `firestore.rules`.

---

## MỤC LỤC

1. [Tổng quan Tác nhân & Phân quyền Web](#1-tổng-quan-tác-nhân--phân-quyền-web)
2. [Sơ đồ Use Case Tổng quan theo Phân hệ](#2-sơ-đồ-use-case-tổng-quan-theo-phân-hệ)
3. [Bảng Tổng hợp & Ma trận Ánh xạ Use Case – Route – Collection](#3-bảng-tổng-hợp--ma-trận-ánh-xạ-use-case--route--collection)
4. [Đặc tả Chi tiết Use Case](#4-đặc-tả-chi-tiết-use-case)
   - [Nhóm A: Xác thực, Phân quyền & Điều hướng Hệ thống (UC-01 → UC-04)](#nhóm-a--xác-thực-phân-quyền--điều-hướng-hệ-thống)
   - [Nhóm B: Cửa hàng Công khai & Catalog Sản phẩm (UC-05 → UC-09)](#nhóm-b--cửa-hàng-công-khai--catalog-sản-phẩm)
   - [Nhóm C: Tài khoản, Giỏ hàng, Thanh toán & Đơn hàng Khách hàng (UC-10 → UC-14)](#nhóm-c--tài-khoản-giỏ-hàng-thanh-toán--đơn-hàng-khách-hàng)
   - [Nhóm D: Phân hệ Người bán — Seller Panel (UC-15 → UC-18)](#nhóm-d--phân-hệ-người-bán--seller-panel)
   - [Nhóm E: Phân hệ Quản trị Hệ thống — Admin Panel (UC-19 → UC-26)](#nhóm-e--phân-hệ-quản-trị-hệ-thống--admin-panel)
5. [Quy tắc Nghiệp vụ & Bất biến Cốt lõi Toàn Web](#5-quy-tắc-nghiệp-vụ--bất-biến-cốt-lõi-toàn-web)

---

## 1. Tổng quan Tác nhân & Phân quyền Web

| Tác nhân | Mã vai trò (`users/{uid}.role`) | Phạm vi truy cập Web (`router.dart` & `RouteGuardPolicy`) | Ghi chú |
|---|---|---|---|
| **Khách vãng lai (Guest)** | Chưa đăng nhập (`signedOut`) | `/`, `/category`, `/product/:productId`, `/cart` (local), `/info/:topic`, `/chat`, `/login`, `/reset-password` | Bị chặn và điều hướng về `/login` nếu truy cập route riêng tư (`/checkout`, `/qr`, `/orders`, `/account`, `/seller/*`, `/admin/*`). |
| **Khách hàng (Customer)** | `customer` | Toàn bộ storefront công khai + `/account`, `/checkout`, `/qr`, `/order-success`, `/orders`, `/order/:orderId` | Đọc dữ liệu đơn hàng, địa chỉ, giỏ hàng thuộc chính `uid` của mình; không vào được `/seller/*` hay `/admin/*`. |
| **Người bán (Seller)** | `seller` | Storefront + `/seller/dashboard`, `/seller/orders`, `/seller/products`, `/seller/inventory`, `/seller/revenue` | Vận hành bán hàng, kho, đơn hàng và doanh thu; bị chặn truy cập `/admin/*` và `/checkout` (tránh tự đặt đơn). |
| **Quản trị viên (Admin)** | `admin` | Toàn bộ `/seller/*` + `/admin/dashboard`, `/admin/users`, `/admin/categories`, `/admin/invoices`, `/admin/stores`, `/admin/break-glass`, `/admin/content`, `/admin/settings`, `/admin/audit-logs` | Có quyền tối cao (`SellerShell` & `RouteGuardPolicy` mở cả panel Seller và Admin); mọi thao tác nhạy cảm ghi nhận vào `audit_logs`. |
| **Hệ thống (System)** | Firebase Auth / Firestore / Router | Đồng bộ realtime `snapshots()`, Route Guard kiểm tra trạng thái đăng nhập/vai trò, kiểm tra bất biến ở `firestore.rules` | Đóng vai trò tác nhân phụ đảm bảo giữ chỗ kho atomic, chặn âm kho và chống nâng quyền trái phép. |

---

## 2. Sơ đồ Use Case Tổng quan theo Phân hệ

```mermaid
flowchart LR
    Guest([Khách vãng lai])
    Customer([Khách hàng])
    Seller([Người bán])
    Admin([Quản trị viên])

    subgraph Auth ["Nhóm A: Xác thực & Phân quyền"]
        UC01["UC-01: Đăng ký tài khoản"]
        UC02["UC-02: Đăng nhập & Ghi nhớ phiên"]
        UC03["UC-03: Quên & Đặt lại mật khẩu"]
        UC04["UC-04: Đăng xuất & Bảo vệ Route Guard"]
    end

    subgraph Public ["Nhóm B: Storefront & Catalog Công khai"]
        UC05["UC-05: Xem Trang chủ & Showcase"]
        UC06["UC-06: Duyệt Danh mục & Tìm kiếm SP"]
        UC07["UC-07: Xem Chi tiết SP, Biến thể & Thêm giỏ"]
        UC08["UC-08: Xem Trang Thông tin & Tuyển dụng"]
        UC09["UC-09: Truy cập Trợ lý mua sắm (/chat)"]
    end

    subgraph Buyer ["Nhóm C: Tài khoản, Giỏ hàng & Mua hàng"]
        UC10["UC-10: Hồ sơ, Hạng thành viên & Sổ địa chỉ"]
        UC11["UC-11: Quản lý Giỏ hàng & Chọn Voucher"]
        UC12["UC-12: Đặt hàng Checkout & Xuất HĐ VAT"]
        UC13["UC-13: Thanh toán VietQR EMVCo"]
        UC14["UC-14: Theo dõi & Huỷ đơn hàng"]
    end

    subgraph SellerMod ["Nhóm D: Phân hệ Người bán (/seller)"]
        UC15["UC-15: Xử lý Đơn hàng, Thu COD & Duyệt VietQR"]
        UC16["UC-16: Quản lý Sản phẩm, Biến thể & CSV"]
        UC17["UC-17: Quản lý Tồn kho & Phiếu Kho"]
        UC18["UC-18: Quản lý Doanh thu & Xuất Báo cáo"]
    end

    subgraph AdminMod ["Nhóm E: Quản trị Hệ thống (/admin)"]
        UC19["UC-19: Dashboard Tổng quan"]
        UC20["UC-20: Người dùng, Phân quyền & Hồ sơ 360°"]
        UC21["UC-21: Quản lý Danh mục Sản phẩm"]
        UC22["UC-22: Quản lý Hoá đơn VAT & Kế toán"]
        UC23["UC-23: Quản lý Cửa hàng / Chi nhánh"]
        UC24["UC-24: Can thiệp Ngoại lệ Break-Glass"]
        UC25["UC-25: Tuyển dụng & Nội dung Footer"]
        UC26["UC-26: Cấu hình Cửa hàng, Vùng ship & Audit Log"]
    end

    Guest --> UC01 & UC02 & UC03 & UC05 & UC06 & UC07 & UC08 & UC09 & UC11
    Customer --> UC02 & UC04 & UC05 & UC06 & UC07 & UC08 & UC09 & UC10 & UC11 & UC12 & UC13 & UC14
    Seller --> UC02 & UC04 & UC15 & UC16 & UC17 & UC18 & UC19
    Admin --> UC02 & UC04 & UC15 & UC16 & UC17 & UC18 & UC19 & UC20 & UC21 & UC22 & UC23 & UC24 & UC25 & UC26
```

---

## 3. Bảng Tổng hợp & Ma trận Ánh xạ Use Case – Route – Collection

| Mã UC | Tên Use Case | Tác nhân chính | Route Web | File màn hình chính (`lib/`) | Collections Firestore chính |
|---|---|---|---|---|---|
| **UC-01** | Đăng ký tài khoản mới | Khách vãng lai | `/login` | `features/auth/register_form.dart` | `users/{uid}` |
| **UC-02** | Đăng nhập & Ghi nhớ tài khoản | Tất cả vai trò | `/login` | `features/auth/login_form.dart` | `users/{uid}` (+ `SharedPreferences`) |
| **UC-03** | Quên mật khẩu & Đặt lại mật khẩu | Khách vãng lai, Tất cả | `/login`, `/reset-password` | `forgot_password_dialog.dart`, `reset_password_screen.dart` | Firebase Auth (`oobCode`) |
| **UC-04** | Đăng xuất & Bảo vệ Route Guard | Tất cả người dùng đã ĐN | Mọi route | `core/router.dart`, `route_guard_policy.dart`, `seller_shell.dart` | `users/{uid}.role` |
| **UC-05** | Xem Trang chủ & Showcase Danh mục | Khách vãng lai, Customer | `/` | `features/catalog/home_screen.dart` | `categories`, `products`, `inventory`, `settings/store` |
| **UC-06** | Duyệt Danh mục & Tìm kiếm Sản phẩm | Khách vãng lai, Customer | `/category` | `features/catalog/category_screen.dart`, `category_drawer.dart` | `categories`, `products`, `inventory` |
| **UC-07** | Xem Chi tiết SP, Biến thể & Thêm giỏ | Khách vãng lai, Customer | `/product/:productId` | `features/catalog/product_detail_screen.dart` | `products`, `products/{id}/specs`, `inventory` |
| **UC-08** | Xem Trang Thông tin & Tuyển dụng | Khách vãng lai, Tất cả | `/info/:topic` | `features/info/info_screen.dart`, `models/info_topic.dart` | `careers`, `settings/store` |
| **UC-09** | Truy cập Trợ lý mua sắm (`/chat`) | Khách vãng lai, Customer | `/chat` | `features/shell/chat_fab.dart`, `features/chat/chat_screen.dart` | — *(đang giữ khung chuyển hướng bước 4)* |
| **UC-10** | Quản lý Hồ sơ, Hạng TV & Sổ địa chỉ | Customer | `/account` | `features/account/account_screen.dart`, `address_form.dart` | `users/{uid}`, `users/{uid}/addresses`, `orders` |
| **UC-11** | Quản lý Giỏ hàng & Chọn Voucher | Khách vãng lai, Customer | `/cart` | `features/cart/cart_screen.dart`, `cart_controller.dart` | `users/{uid}/carts/active/items`, `products`, `inventory` |
| **UC-12** | Đặt hàng Checkout & Xuất HĐ VAT | Customer | `/checkout`, `/order-success` | `features/cart/checkout_screen.dart`, `order_success_screen.dart` | `orders`, `items`, `history`, `payments`, `inventory`, `stock_movements`, `delivery_zones` |
| **UC-13** | Thanh toán Chuyển khoản VietQR | Customer | `/qr` | `features/cart/qr_payment_screen.dart`, `core/vietqr.dart` | `orders/{orderId}`, `settings/store` |
| **UC-14** | Theo dõi Lịch sử & Huỷ Đơn hàng | Customer | `/orders`, `/order/:orderId` | `features/orders/orders_screen.dart`, `order_detail_screen.dart` | `orders`, `items`, `history`, `inventory`, `stock_movements` |
| **UC-15** | Xử lý Đơn hàng, Thu COD & Duyệt VietQR | Seller, Admin | `/seller/orders` | `features/seller/seller_orders_screen.dart`, `seller_order_detail_dialog.dart` | `orders`, `history`, `payments`, `inventory`, `stock_movements` |
| **UC-16** | Quản lý Sản phẩm, Biến thể & CSV | Seller, Admin | `/seller/products` | `features/seller/seller_products_screen.dart`, `seller_product_form_dialog.dart` | `products`, `specs`, `inventory`, `categories`, `stock_movements` |
| **UC-17** | Quản lý Tồn kho & Phiếu Kho | Seller, Admin | `/seller/inventory` | `features/seller/seller_inventory_screen.dart`, `seller_movements_tab.dart` | `inventory`, `stock_movements`, `products`, `categories` |
| **UC-18** | Quản lý Doanh thu & Xuất Báo cáo CSV | Seller, Admin | `/seller/revenue` | `features/seller/seller_revenue_screen.dart`, `order_revenue_detail_dialog.dart` | `orders`, `revenue_calculator.dart` |
| **UC-19** | Xem Dashboard Tổng quan | Admin, Seller | `/admin/dashboard`, `/seller/dashboard` | `features/admin/admin_dashboard_screen.dart` | `orders`, `products`, `inventory` |
| **UC-20** | Quản lý Người dùng, Quyền & Hồ sơ 360° | Admin | `/admin/users` | `features/admin/admin_users_screen.dart`, `customer_360_dialog.dart` | `users`, `addresses`, `orders`, `audit_logs` |
| **UC-21** | Quản lý Danh mục Sản phẩm | Admin | `/admin/categories` | `features/admin/admin_categories_screen.dart`, `category_products_dialog.dart` | `categories`, `products`, `audit_logs` |
| **UC-22** | Quản lý Hoá đơn VAT & Kế toán | Admin | `/admin/invoices` | `features/admin/admin_invoices_screen.dart` | `orders`, `audit_logs` |
| **UC-23** | Quản lý Cửa hàng / Chi nhánh | Admin | `/admin/stores` | `features/admin/admin_stores_screen.dart` | `stores`, `audit_logs` |
| **UC-24** | Can thiệp Ngoại lệ Break-Glass | Admin | `/admin/break-glass` | `features/admin/admin_break_glass_screen.dart` | `products`, `inventory`, `stock_movements`, `orders`, `history`, `audit_logs` |
| **UC-25** | Quản trị Tuyển dụng & Nội dung Footer | Admin | `/admin/content` | `features/admin/admin_content_screen.dart` | `careers`, `settings/store`, `audit_logs` |
| **UC-26** | Cấu hình Hệ thống, Vùng ship & Audit Logs | Admin | `/admin/settings`, `/admin/audit-logs` | `admin_settings_screen.dart`, `admin_audit_logs_screen.dart` | `settings/store`, `delivery_zones`, `audit_logs` |

---

## 4. Đặc tả Chi tiết Use Case

### Nhóm A — Xác thực, Phân quyền & Điều hướng Hệ thống

#### UC-01: Đăng ký tài khoản mới
- **Tác nhân:** Khách vãng lai
- **Route / Màn hình:** `/login` (tab **Đăng ký** — `AuthScreen` / `RegisterForm`)
- **Mô tả:** Cho phép khách hàng tạo tài khoản mới trên nền tảng Web DHHShop bằng Email và Mật khẩu.
- **Điều kiện tiên quyết:** Người dùng đang ở trạng thái chưa đăng nhập và thiết bị có kết nối Internet.
- **Điều kiện đầu ra:** Tài khoản được tạo trên Firebase Authentication; bản ghi hồ sơ `users/{uid}` được ghi lên Firestore với `role: 'customer'`, `is_active: true`; phiên tự động đăng nhập và chuyển về trang chủ `/`.
- **Luồng chính:**
  1. Người dùng truy cập `/login` và chọn chế độ **Đăng ký**.
  2. Nhập **Họ tên**, **Số điện thoại**, **Email**, **Mật khẩu** (tối thiểu 6 ký tự) và **Xác nhận mật khẩu**.
  3. Bấm nút **Đăng ký tài khoản**.
  4. Hệ thống kiểm tra hợp lệ form phía client → gọi Firebase Auth tạo user → ghi document `users/{uid}` (`display_name`, `phone`, `email`, `role: 'customer'`, `is_active: true`, `created_at`).
  5. `RouteGuardNotifier` nhận snapshot `users/{uid}` và điều hướng người dùng về `/` (hoặc trang đang chờ).
- **Luồng thay thế / Ngoại lệ:**
  - *Email sai định dạng / mật khẩu < 6 ký tự / xác nhận mật khẩu không khớp / bỏ trống họ tên hoặc SĐT:* Hiển thị lỗi validate ngay dưới từng ô nhập.
  - *Email đã tồn tại (`email-already-in-use`):* Hiển thị hộp báo lỗi `AuthErrorBox` bằng tiếng Việt dễ hiểu.
- **Quy tắc nghiệp vụ:**
  - Mọi tài khoản tự đăng ký qua Web luôn có vai trò mặc định là `customer`. Security Rules cấm người dùng tự gán `role: 'seller'` hoặc `'admin'` khi tạo/cập nhật tài khoản của chính mình.

---

#### UC-02: Đăng nhập, Ghi nhớ tài khoản & Phục hồi phiên
- **Tác nhân:** Tất cả người dùng (Khách hàng, Người bán, Quản trị viên)
- **Route / Màn hình:** `/login` (`LoginForm`)
- **Mô tả:** Xác thực người dùng bằng Email/Mật khẩu, tuỳ chọn ghi nhớ Email đăng nhập trên trình duyệt Web và tự động khôi phục phiên khi tải lại trang (`F5`).
- **Điều kiện tiên quyết:** Tài khoản đã tồn tại và đang hoạt động (`is_active == true`).
- **Điều kiện đầu ra:** Xác thực thành công; `RouteGuardNotifier` đọc `users/{uid}.role` và điều hướng về đúng màn hình theo vai trò.
- **Luồng chính:**
  1. Người dùng mở `/login`. Nếu trước đó đã bật **Ghi nhớ tài khoản**, ô Email tự điền sẵn từ `SharedPreferences`.
  2. Người dùng nhập Email, Mật khẩu, có thể bật/tắt checkbox **Ghi nhớ tài khoản** (`remember_account`).
  3. Bấm **Đăng nhập**.
  4. Hệ thống gọi Firebase Auth đăng nhập, lưu hoặc xoá email ghi nhớ trong `SharedPreferences`, đồng thời khôi phục giỏ hàng từ `users/{uid}/carts/active` (`cartHydratorProvider`).
  5. Khi tải lại trình duyệt (`F5`), Firebase Auth + `RouteGuardNotifier` giữ trạng thái chờ `unknown` đến khi đọc xong `users/{uid}` rồi mới quyết định điều hướng, tránh nháy màn hình.
- **Luồng thay thế / Ngoại lệ:**
  - *Sai mật khẩu hoặc không tìm thấy tài khoản:* Báo lỗi chung không tiết lộ sự tồn tại của email.
  - *Tài khoản bị Admin khoá (`is_active == false`):* Thông báo tài khoản đang bị vô hiệu hoá và không cho thao tác nghiệp vụ.

---

#### UC-03: Quên mật khẩu & Đặt lại mật khẩu qua Email Link
- **Tác nhân:** Tất cả người dùng chưa nhớ mật khẩu
- **Route / Màn hình:** Dialog tại `/login` (`ForgotPasswordDialog`) và màn hình `/reset-password` (`ResetPasswordScreen`)
- **Mô tả:** Gửi liên kết đặt lại mật khẩu qua Firebase Auth và xử lý mã xác thực `oobCode` khi người dùng bấm liên kết từ email (hỗ trợ cả Web hash routing).
- **Điều kiện tiên quyết:** Email đã đăng ký trên hệ thống.
- **Điều kiện đầu ra:** Mật khẩu mới được cập nhật lên Firebase Auth và người dùng có thể đăng nhập lại.
- **Luồng chính:**
  1. Tại màn `/login`, người dùng bấm **Quên mật khẩu?**.
  2. Trong `ForgotPasswordDialog`, nhập Email và bấm gửi → hệ thống gọi `sendPasswordResetEmail(email)` và chuyển sang màn hình xác nhận đã gửi (`_SentView`).
  3. Người dùng mở liên kết reset từ email có tham số `?oobCode=...&mode=resetPassword`.
  4. Tại `routerProvider`, hệ thống tự đọc `Uri.base.queryParameters['oobCode']` trên Web và điều hướng tới `/reset-password?oobCode=...`.
  5. Người dùng nhập mật khẩu mới, xác nhận mật khẩu → hệ thống gọi `confirmPasswordReset` hoàn tất đổi mật khẩu.
- **Luồng thay thế / Ngoại lệ:**
  - *`oobCode` hết hạn hoặc không hợp lệ:* Hiển thị thông báo yêu cầu gửi lại email đặt lại mật khẩu mới.

---

#### UC-04: Đăng xuất & Bảo vệ Tuyến đường (Route Guard)
- **Tác nhân:** Người dùng đã đăng nhập, Hệ thống (`RouteGuardPolicy`, `SellerShell`)
- **Route / Màn hình:** Toàn bộ hệ thống (`/account`, `/seller/*`, `/admin/*`, nút đăng xuất trên header/sidebar)
- **Mô tả:** Đăng xuất an toàn phiên làm việc và chặn truy cập trái phép qua URL trực tiếp.
- **Luồng chính (Đăng xuất):**
  1. Người dùng bấm **Đăng xuất** tại `AccountScreen`, `WebTopBar` hoặc sidebar `SellerShell`.
  2. Xác nhận dialog (tại trang Khách hàng/Header) → hệ thống gọi `firebaseAuth.signOut()`, xoá state giỏ hàng local (`cartProvider.clear()`), đưa về `/login` hoặc `/`.
- **Luồng bảo vệ tuyến đường (Route Guard):**
  1. Khi người dùng gõ URL trực tiếp (ví dụ `/checkout`, `/orders`, `/seller/products`, `/admin/users`), `RouteGuardPolicy.redirect(...)` đối chiếu trạng thái `RouteGuardDecision`.
  2. Nếu chưa đăng nhập và vào route riêng tư/phân quyền → chuyển về `/login`.
  3. Nếu `customer` cố vào `/seller/*` hoặc `/admin/*` → chuyển về `/`.
  4. Nếu `seller` cố vào `/admin/*` hoặc `/checkout` → chuyển về `/seller`.
  5. Nếu `admin` vào `/seller/*` hoặc `/admin/*` → cho phép truy cập đầy đủ; nếu vào `/checkout` (màn mua hàng của khách) → điều hướng về `/`.
  6. Tại `SellerShell`, kiểm tra bổ sung hồ sơ người dùng trực tiếp từ Firestore để hiển thị màn **Từ chối truy cập (403)** nếu sai quyền.

---

### Nhóm B — Cửa hàng Công khai & Catalog Sản phẩm

#### UC-05: Xem Trang chủ & Khám phá Showcase Danh mục
- **Tác nhân:** Khách vãng lai, Customer
- **Route / Màn hình:** `/` (`HomeScreen` bọc trong `CustomerShell`)
- **Mô tả:** Hiển thị trang mặt tiền cửa hàng với thanh tìm kiếm, thanh danh mục ngang, banner Flash Sale, dải cam kết dịch vụ, khối sản phẩm nổi bật theo từng danh mục và chân trang động.
- **Luồng chính:**
  1. Người dùng truy cập `/` trên Web Desktop hoặc Mobile.
  2. `CustomerShell` hiển thị `WebTopBar` + `AppHeader` (logo `DHHShop`, 11 danh mục điều hướng, ô tìm kiếm, hotline từ `settings/store`, nút Giỏ hàng kèm badge số lượng, nút Tài khoản/Đăng nhập). Trên màn hình hẹp `< 900px`, danh mục rút gọn vào `CategoryDrawer`.
  3. `HomeScreen` nạp danh sách `activeCategoriesProvider` (`is_active == true`, sắp xếp theo `sort_order`), hiển thị banner khuyến mãi, dải tin cậy (`_TrustRow`), banner kêu gọi đăng nhập/xem tài khoản (`_AccountCallToAction`), các khối `_CategoryRow` (kèm nút **XEM TẤT CẢ →** và `ProductCard` vuông 1:1 kèm giá/tồn kho realtime) và `WebFooter`.
- **Luồng thay thế / Ngoại lệ:**
  - *Danh mục trống hoặc lỗi mạng:* Hiển thị `CatalogErrorBox` kèm nút thử lại (`ref.invalidate(categoriesProvider)`).

---

#### UC-06: Duyệt theo Danh mục, Tìm kiếm & Lọc Sản phẩm
- **Tác nhân:** Khách vãng lai, Customer
- **Route / Màn hình:** `/category?cat={categoryId}&q={keyword}` (`CategoryScreen`)
- **Mô tả:** Xem toàn bộ sản phẩm đang mở bán theo danh mục hoặc tìm kiếm theo từ khoá (bỏ dấu tiếng Việt / prefix & keyword match).
- **Điều kiện tiên quyết:** Không bắt buộc đăng nhập.
- **Luồng chính:**
  1. Người dùng bấm vào danh mục trên thanh header, trong `CategoryDrawer`, nút **XEM TẤT CẢ →**, hoặc gõ từ khoá vào ô tìm kiếm trên header / trang danh mục.
  2. Hệ thống cập nhật query params `cat` và `q` (có debounce 350ms khi gõ trực tiếp tại `CategoryScreen`).
  3. Hiển thị lưới `ProductCard` kèm ảnh, tên, giá niêm yết, chip trạng thái tồn kho (`Còn hàng` / `Sắp hết` / `Hết hàng`) và nút **Thêm vào giỏ** nhanh.
- **Luồng thay thế / Ngoại lệ:**
  - *Không tìm thấy sản phẩm khớp:* Hiển thị trạng thái rỗng kèm nút quay lại xem tất cả sản phẩm.
- **Quy tắc nghiệp vụ:**
  - Sản phẩm tạm ẩn (`is_available == false` hoặc có `deleted_at`) không hiển thị ở storefront công khai; sản phẩm hết hàng (`stock_available <= 0`) vẫn hiển thị để khách theo dõi nhưng bị vô hiệu hoá thao tác thêm giỏ.

---

#### UC-07: Xem Chi tiết Sản phẩm, Chọn Biến thể Tuỳ chọn & Thêm vào Giỏ
- **Tác nhân:** Khách vãng lai, Customer
- **Route / Màn hình:** `/product/:productId` (`ProductDetailScreen`)
- **Mô tả:** Xem đầy đủ thư viện ảnh, chọn các nhóm biến thể cấu hình/màu sắc (tự động đổi ảnh và cộng chênh lệch giá), đọc thông số kỹ thuật, mô tả Markdown, kiểm tra tồn kho realtime và thêm vào giỏ hoặc mua ngay.
- **Điều kiện tiên quyết:** Sản phẩm tồn tại trên collection `products`.
- **Điều kiện đầu ra:** Sản phẩm (kèm mã biến thể `cartKey` nếu có chọn biến thể) được thêm vào `cartProvider` (và đồng bộ Firestore `users/{uid}/carts/active/items` nếu đã đăng nhập).
- **Luồng chính:**
  1. Người dùng chọn một sản phẩm từ trang chủ hoặc trang danh mục để mở `/product/:productId`.
  2. Màn hình chia 2 cột trên Desktop (1 cột + thanh mua hàng cố định trên Mobile), hiển thị Breadcrumb (`Trang chủ › Danh mục › Tên SP`).
  3. **Cột ảnh:** Hiển thị ảnh chính vuông 1:1 (hỗ trợ cả URL HTTPS và Base64) và dải thumbnail các ảnh trong album; bấm thumbnail nào thì ảnh chính chuyển sang ảnh đó.
  4. **Bộ chọn biến thể (`ProductOptionGroup`):** Nếu sản phẩm có nhóm tuỳ chọn (ví dụ: *Màu sắc*, *RAM/SSD*, *Dung lượng*), hiển thị dạng chip để người dùng chọn:
     - Lựa chọn nào có `imageData` riêng sẽ tự động đổi ảnh hiển thị chính.
     - Lựa chọn có `priceDiff != 0` sẽ tự động cộng/trừ vào đơn giá hiển thị và giá trong giỏ.
  5. **Thông tin & Thông số:** Hiển thị tồn kho khả dụng realtime (`inventory/{id}`), bảng `product_specs`, khối mô tả Markdown đã sanitize (`flutter_markdown_plus`) và khối chính sách bảo hành/đổi trả.
  6. Chọn số lượng (`quantityProvider`, ≥ 1 và ≤ `stock_available`) → bấm **Thêm vào giỏ hàng** hoặc **Mua ngay** (thêm vào giỏ và điều hướng sang `/checkout`).
- **Luồng thay thế / Ngoại lệ:**
  - *`stock_available <= 0` hoặc `is_available == false`:* Vô hiệu hoá nút **Thêm vào giỏ hàng** và **Mua ngay**.
  - *Sản phẩm không tồn tại:* Hiển thị `AppEmptyState` với nút **Về trang chủ**.
- **Quy tắc nghiệp vụ:**
  - Các tổ hợp biến thể khác nhau của cùng 1 sản phẩm được mã hoá thành `cartKey` dạng `{productId}::{opt1}={val1}&...` để tách thành dòng riêng trong giỏ hàng.

---

#### UC-08: Xem Hệ thống Trang Thông tin, Chính sách & Tuyển dụng
- **Tác nhân:** Khách vãng lai, Tất cả người dùng
- **Route / Màn hình:** `/info` (mặc định chuyển sang `/info/about`), `/info/:topic` (`InfoScreen`)
- **Mô tả:** Cung cấp 7 trang thông tin chính thức của cửa hàng: Giới thiệu (`about`), Tuyển dụng (`careers`), Liên hệ (`contact`), Chính sách bảo hành (`warranty`), Đổi trả 7 ngày (`return7`), Hướng dẫn thanh toán (`payguide`), Tra cứu đơn hàng (`track`).
- **Luồng chính:**
  1. Người dùng bấm các liên kết trên `WebTopBar` hoặc `WebFooter` để mở `/info/:topic`.
  2. Hệ thống hiển thị Breadcrumb, nội dung chi tiết từng chủ đề, danh sách điều hướng nhanh giữa 7 chủ đề và nút CTA tương ứng (về trang chủ, mở danh mục, gọi hotline, mở chat, đi tới đơn hàng...).
  3. Riêng chủ đề **Tuyển dụng (`/info/careers`)**: Đọc dữ liệu realtime từ collection `careers` trên Firestore (do Admin quản lý ở UC-25), hiển thị các tin đang tuyển kèm mức lương, mô tả, checklist yêu cầu và hộp thoại **Ứng tuyển nhanh**.
  4. Riêng chủ đề **Tra cứu đơn hàng (`/info/track`)**: Cho phép nhập mã đơn/đi nhanh đến lịch sử đơn hàng `/orders`.

---

#### UC-09: Truy cập Trợ lý mua sắm (`/chat`)
- **Tác nhân:** Khách vãng lai, Customer
- **Route / Màn hình:** `/chat` (`ChatFab` → `ChatScreen`)
- **Mô tả:** Cung cấp điểm vào cố định (nút nổi `ChatFab` ở góc dưới bên phải mọi màn hình khách hàng trong `CustomerShell` và liên kết CTA từ `/info`).
- **Trạng thái hiện thực trong mã nguồn Web hiện tại:**
  - Nút nổi `ChatFab` và route `/chat` đã được cấu hình trong `router.dart` và `customer_shell.dart`.
  - Màn hình `ChatScreen` (`lib/features/chat/chat_screen.dart`) hiện đang đặt khung giữ chỗ (`'Trợ lý mua sắm — chưa dựng (bước 4)'`); giao diện hội thoại LLM/RAG đầy đủ (lưu `chat_conversations/{convId}/messages`, sinh embedding + cosine similarity trên catalog + fallback rule-based + rate limit 20 tin/phút) thuộc thiết kế giai đoạn chatbot theo `de-tai-tong-the.md` và `firestore.rules`.

---

### Nhóm C — Tài khoản, Giỏ hàng, Thanh toán & Đơn hàng Khách hàng

#### UC-10: Quản lý Hồ sơ Cá nhân, Hạng Thành viên & Sổ Địa chỉ Giao hàng
- **Tác nhân:** Customer (đã đăng nhập)
- **Route / Màn hình:** `/account` (`AccountScreen`, `address_form.dart`)
- **Mô tả:** Xem thông tin tài khoản, theo dõi tiến độ thăng hạng thành viên (5 hạng), chỉnh sửa hồ sơ cá nhân và quản lý sổ địa chỉ nhận hàng.
- **Điều kiện tiên quyết:** Người dùng đã đăng nhập (`RouteGuardPolicy` bảo vệ `/account`).
- **Luồng chính:**
  1. Khách truy cập `/account` từ thanh `WebTopBar`.
  2. **Khối Hạng Thành viên (`CustomerTier`):** Hệ thống tổng hợp tổng chi tiêu hợp lệ và số đơn từ `myOrdersProvider` (hoặc áp dụng `tier_override` nếu Admin thiết lập) để hiển thị hạng hiện tại, thanh tiến trình lên hạng kế tiếp và quyền lợi giảm giá/miễn phí giao hàng:
     - `Khách mới`: Freeship đơn từ 5.000.000₫.
     - `Thành viên` (≥ 1 đơn): Giảm thêm 0.5% (tối đa 50.000₫), freeship đơn từ 3.000.000₫.
     - `Hạng Bạc` (≥ 5.000.000₫): Giảm thêm 1% (tối đa 150.000₫), freeship đơn từ 2.000.000₫.
     - `Hạng Vàng` (≥ 20.000.000₫): Giảm thêm 2% (tối đa 400.000₫), freeship mọi đơn.
     - `VIP Kim Cương` (≥ 50.000.000₫): Giảm thêm 3% (tối đa 1.000.000₫), freeship mọi đơn & ưu tiên xử lý.
  3. **Sửa hồ sơ cá nhân:** Bấm nút chỉnh sửa → cập nhật `display_name`, `phone` trên `users/{uid}`.
  4. **Quản lý Sổ địa chỉ (`users/{uid}/addresses/{addrId}`):** Thêm mới, sửa, xoá địa chỉ (hoặc chọn 1 địa chỉ làm mặc định `is_default`).
- **Quy tắc nghiệp vụ:**
  - Security Rules chỉ cho phép chủ sở hữu `request.auth.uid == uid` đọc/ghi subcollection `addresses` của chính mình và không được tự ý sửa trường `role` hoặc `tier_override`.

---

#### UC-11: Quản lý Giỏ hàng Nhóm Sản phẩm – Biến thể & Chọn Voucher
- **Tác nhân:** Khách vãng lai (local), Customer (đồng bộ Firestore)
- **Route / Màn hình:** `/cart` (`CartScreen`, `CartController`)
- **Mô tả:** Xem giỏ hàng được gom nhóm theo sản phẩm cha – biến thể con, kiểm soát tồn kho realtime, chọn dòng cần thanh toán, áp dụng mã giảm giá dạng ô chọn và chuyển sang bước đặt hàng.
- **Điều kiện tiên quyết:** Không bắt buộc ĐN để thêm/xem giỏ tạm; bắt buộc ĐN để đồng bộ Firestore và bấm sang `/checkout`.
- **Luồng chính:**
  1. Khách mở `/cart` từ icon Giỏ hàng trên header.
  2. Hệ thống gom các `CartLine` cùng `productId` thành các `CartProductGroup` (mỗi dòng giữ biến thể `selectedOptionsSummary`, ảnh riêng biến thể nếu có, đơn giá `price + priceDiff`, tồn khả dụng realtime).
  3. Khách thao tác:
     - Tick/bỏ tick từng biến thể con, tick chọn cả nhóm sản phẩm cha, hoặc tick **Chọn tất cả** (`cart-select-all-checkbox`).
     - Tăng/giảm số lượng (`+` / `-`), xoá từng dòng hoặc bấm **Xoá hàng loạt** các mục đã chọn (`cart-bulk-delete-button`).
  4. **Chọn Mã giảm giá / Voucher (`_buildVoucherCard`):** Khách nhấn chọn trực tiếp trên các ô voucher khả dụng (`kAvailableShopVouchers`: `DHHFLASH2026` giảm 100.000₫ mọi đơn; `DHHTECH250K` giảm 250.000₫ đơn từ 10Tr; `DHHPRO500K` giảm 500.000₫ đơn từ 25Tr; `DHHVIP1TR` giảm 1.000.000₫ đơn từ 50Tr) hoặc bấm **Gỡ mã**.
  5. Bảng Tóm tắt đơn hàng (cột phải Desktop / thanh đáy Mobile) tự động tính: Tạm tính các mục đã chọn, Giảm giá Voucher, Chiết khấu Hạng thành viên, Ước tính phí giao hàng và Tổng thanh toán.
  6. Bấm **Tiến hành đặt hàng** → chuyển sang `/checkout`.
- **Luồng thay thế / Ngoại lệ:**
  - *Số lượng trong giỏ vượt quá `stock_available` hoặc sản phẩm hết hàng:* Dòng sản phẩm cảnh báo đỏ; nút cộng bị chặn vượt tồn và dòng hết hàng không được phép tích chọn thanh toán.
  - *Chọn voucher có ngưỡng tối thiểu chưa đạt:* Hiển thị SnackBar báo còn thiếu bao nhiêu tiền để mở khoá voucher đó.

---

#### UC-12: Đặt hàng Checkout, Yêu cầu Hoá đơn VAT & Idempotency
- **Tác nhân:** Customer (đã đăng nhập), Hệ thống (Firestore Transaction)
- **Route / Màn hình:** `/checkout` → `/order-success` hoặc `/qr` (`CheckoutScreen`, `OrderRepository.placeOrder`)
- **Mô tả:** Kiểm tra danh sách sản phẩm đã chọn từ giỏ, điền/chọn địa chỉ nhận hàng, tính phí vận chuyển theo vùng, nhập yêu cầu xuất hoá đơn VAT (tuỳ chọn), chọn phương thức thanh toán (COD hoặc VietQR) và tạo đơn hàng an toàn qua Firestore Transaction.
- **Điều kiện tiên quyết:** Khách hàng đã đăng nhập (`role: customer`) và có ít nhất 1 sản phẩm hợp lệ được chọn mua.
- **Điều kiện đầu ra:** Đơn hàng được tạo ở trạng thái `status: 'pending'`, `payment_status: 'unpaid'`; kho được **giữ chỗ** (`stock_reserved += qty`, `stock_available -= qty`); các sản phẩm đã mua bị xoá khỏi giỏ.
- **Luồng chính:**
  1. Khách truy cập `/checkout`. Hệ thống nạp sẵn họ tên/SĐT từ `users/{uid}`, sổ địa chỉ từ `users/{uid}/addresses` và danh sách vùng giao từ `delivery_zones`.
  2. Khách chọn địa chỉ từ sổ địa chỉ hoặc nhập mới (có tuỳ chọn **Lưu vào sổ địa chỉ**). Chọn quận/huyện/vùng giao hàng để hệ thống tính `delivery_fee` (fallback về `settings/store.delivery_fee_flat`, hoặc 0đ nếu đạt ngưỡng miễn phí ship theo `CustomerTier`).
  3. Nếu cần xuất **Hoá đơn VAT**, khách bật công tắc yêu cầu và nhập **Mã số thuế**, **Tên công ty**, **Địa chỉ công ty**, **Email nhận hoá đơn**.
  4. Chọn phương thức thanh toán: **Thanh toán khi nhận hàng (COD)** hoặc **Chuyển khoản ngân hàng (VietQR)**, đồng ý điều khoản và bấm **Đặt hàng ngay**.
  5. Hệ thống thực hiện **Firestore Transaction**:
     - Đọc lại `inventory/{productId}` của từng mặt hàng để kiểm tra `stock_available >= quantity`.
     - Giữ chỗ tồn kho: `stock_reserved += qty`, `stock_available -= qty` (giữ nguyên `stock_on_hand`), đồng thời ghi phiếu `stock_movements` loại `reserve`.
     - Ghi document `orders/{idempotencyKey}` với giá snapshot, `discount`, `voucher_code`, thông tin giao hàng, thông tin VAT (nếu có), `payment_method`, `status: 'pending'`, `payment_status: 'unpaid'`.
     - Ghi subcollection `orders/{id}/items/{productId}`, `orders/{id}/history/{auto}` và `payments/{id}`.
     - Xoá các mặt hàng đã đặt khỏi giỏ hàng.
  6. Điều hướng: nếu chọn **COD** → `/order-success?orderId=...`; nếu chọn **VietQR** → `/qr?orderId=...`.
- **Luồng thay thế / Ngoại lệ:**
  - *Sản phẩm hết hàng hoặc vừa bị khách khác mua mất trước khi transaction commit:* Transaction rollback toàn bộ — **không tạo đơn, không trừ/giữ kho**, báo lỗi để khách điều chỉnh lại giỏ.
  - *Bấm nút đặt hàng nhiều lần liên tiếp:* `idempotencyKey` dùng làm docID của `orders` nên không bao giờ phát sinh 2 đơn trùng lặp.

---

#### UC-13: Thanh toán Chuyển khoản VietQR EMVCo
- **Tác nhân:** Customer
- **Route / Màn hình:** `/qr?orderId={orderId}` (`QrPaymentScreen`, `core/vietqr.dart`)
- **Mô tả:** Sinh mã QR chuẩn VietQR / EMVCo tự động điền số tiền và nội dung chuyển khoản là mã đơn hàng, hỗ trợ tải ảnh QR, sao chép thông tin 1-click, đếm ngược hiệu lực 15 phút và ghi nhận khách báo đã chuyển khoản.
- **Điều kiện tiên quyết:** Đơn hàng hợp lệ thuộc về khách đang đăng nhập và có phương thức thanh toán `bank_transfer`.
- **Điều kiện đầu ra:** Nếu khách bấm xác nhận đã chuyển, trường `customer_marked_paid_at` được ghi nhận trên đơn hàng và chuyển tới `/order-success`.
- **Luồng chính:**
  1. Sau khi tạo đơn VietQR tại `/checkout`, khách được chuyển sang `/qr?orderId=...`.
  2. Hệ thống đọc cấu hình ngân hàng nhận tiền công khai từ `settings/store` (`bank_bin`, `bank_account_no`, `bank_account_name`) và số tiền đơn `order.total` để render ảnh QR VietQR kèm đồng hồ đếm ngược 15 phút (`900s`).
  3. Khách có thể sao chép nhanh Số tài khoản, Số tiền, Nội dung chuyển khoản (mã đơn `shortCode`), hoặc bấm tải ảnh QR (`VietQR_{shortCode}.png`).
  4. Sau khi chuyển khoản trên app ngân hàng, khách bấm **Tôi đã chuyển khoản thành công**.
  5. Hệ thống cập nhật `customer_marked_paid_at` trên `orders/{orderId}` (và tuỳ chọn mã tham chiếu giao dịch nếu có) → chuyển sang `/order-success`.
- **Luồng thay thế / Ngoại lệ:**
  - *Hết 15 phút đếm ngược:* Khách bấm **Gia hạn mã QR** (`_resetTimer`) để đặt lại bộ đếm 15 phút.
- **Quy tắc nghiệp vụ:**
  - Nút **"Tôi đã chuyển khoản"** chỉ ghi nhận thông báo từ phía khách (`customer_marked_paid_at`); khách **không được phép** tự đổi `payment_status` thành `paid` (chỉ Seller/Admin thực hiện sau khi đối soát sao kê ở UC-15).

---

#### UC-14: Theo dõi Danh sách, Lịch sử Trạng thái & Huỷ Đơn hàng
- **Tác nhân:** Customer
- **Route / Màn hình:** `/orders` (`OrdersScreen`) và `/order/:orderId` (`OrderDetailScreen`)
- **Mô tả:** Xem danh sách đơn hàng cá nhân theo trạng thái, xem chi tiết tiến trình xử lý, thông tin VAT và huỷ đơn hàng khi còn hợp lệ.
- **Điều kiện tiên quyết:** Đã đăng nhập; chỉ xem được đơn hàng có `order.user_id == uid`.
- **Luồng chính:**
  1. Tại `/orders`, khách lọc đơn qua các tab trạng thái (`Tất cả`, `Chờ duyệt`, `Đang xử lý`, `Đang giao`, `Hoàn tất`, `Đã huỷ`) và xem thẻ đơn cập nhật realtime.
  2. Bấm vào một đơn để mở `/order/:orderId`: hiển thị timeline các mốc `pending → confirmed → packing → shipped → delivered → completed`, danh sách sản phẩm đã snapshot giá/biến thể, địa chỉ nhận, trạng thái thanh toán (`Chưa thanh toán` / `Đã thanh toán` / `Đã hoàn tiền`), và trạng thái hoá đơn VAT (nếu có yêu cầu).
  3. **Huỷ đơn hàng:** Nếu đơn đang ở trạng thái `pending`, nút **Huỷ đơn hàng** được mở. Khách bấm huỷ và bắt buộc nhập **Lý do huỷ đơn**.
  4. Hệ thống chạy Transaction: chuyển `orders/{id}.status = 'canceled'`, ghi `cancel_reason` + `canceled_by`, hoàn trả tồn kho giữ chỗ (`stock_reserved -= qty`, `stock_available += qty`), ghi `stock_movements` loại `release` và ghi lịch sử `orders/{id}/history`.
- **Luồng thay thế / Ngoại lệ:**
  - *Đơn đã được Seller xác nhận (`confirmed` trở đi):* Khách không tự huỷ được; nút huỷ ẩn/vô hiệu hoá và cần liên hệ cửa hàng.
  - *Không nhập lý do huỷ:* Form validate và Firestore Rules đều chặn thao tác huỷ.

---

### Nhóm D — Phân hệ Người bán (`Seller Panel`)

#### UC-15: Xử lý Đơn hàng Realtime, Thu COD & Xác nhận Thanh toán VietQR
- **Tác nhân:** Seller, Admin
- **Route / Màn hình:** `/seller/orders` (`SellerOrdersScreen`, `SellerOrderCard`, `SellerOrderDetailDialog`)
- **Mô tả:** Tiếp nhận đơn hàng mới theo thời gian thực, lọc theo thời gian/trạng thái/từ khoá, thực hiện duyệt đơn (chốt trừ tồn thực tế), đóng gói, giao hàng, thu tiền mặt COD, đối soát thanh toán VietQR hoặc huỷ đơn.
- **Điều kiện tiên quyết:** Đã đăng nhập với `role == 'seller'` hoặc `'admin'`.
- **Luồng chính:**
  1. Seller mở `/seller/orders` (tự động nhận stream `sellerOrdersStreamProvider` realtime).
  2. Lọc đơn bằng thanh preset thời gian (`Tất cả`, `Hôm nay`, `7 ngày qua`, `30 ngày qua`, `Tuỳ chỉnh ngày`), chip trạng thái và ô tìm kiếm theo mã đơn / tên khách / SĐT.
  3. Bấm **Chi tiết** trên `SellerOrderCard` để mở `SellerOrderDetailDialog` (xem sản phẩm, biến thể, địa chỉ, ghi chú, lịch sử trạng thái, thông tin VAT).
  4. **Quy trình chuyển trạng thái một chiều:**
     - **Xác nhận đơn (`pending → confirmed`):** Với đơn VietQR bắt buộc `payment_status == 'paid'` trước khi duyệt; với đơn COD có thể duyệt thẳng. Transaction thực hiện: `stock_reserved -= qty`, `stock_on_hand -= qty`, ghi `stock_movements` loại `sale_online`.
     - **Đóng gói (`confirmed → packing`) → Giao hàng (`packing → shipped`) → Giao thành công (`shipped → delivered`):** Khi `delivered` với đơn COD, ghi nhận số tiền COD đã thu (`cod_collected_amount`, `collected_by`, `collected_at`), cập nhật `payment_status = 'paid'` và tự động hoàn tất (`completed`).
  5. **Xác nhận thanh toán VietQR (`confirmBankTransferPayment`):** Với đơn chuyển khoản, Seller kiểm tra app ngân hàng đối chiếu số tiền + mã đơn → bấm **Xác nhận đã nhận tiền** → ghi `payments/{orderId}` và `payment_status = 'paid'` (mỗi đơn chỉ xác nhận 1 lần).
  6. **Huỷ đơn bởi nhân viên (`cancelOrderByStaff`):** Nhập lý do bắt buộc → giải phóng tồn kho (hoàn `stock_reserved` nếu chưa `confirmed`, hoặc nhập trả `return` vào `stock_on_hand` nếu đã `confirmed` trở đi) và đánh dấu `payment_status = 'refunded'` nếu đơn đã thu tiền.

---

#### UC-16: Quản lý Sản phẩm, Album Ảnh, Thông số, Biến thể & Import/Export CSV
- **Tác nhân:** Seller, Admin
- **Route / Màn hình:** `/seller/products` (`SellerProductsScreen`, `SellerProductFormDialog`, `SellerProductDetailDialog`, `ImportProductsDialog`, `SellerCategoryManagerDialog`)
- **Mô tả:** Quản lý toàn bộ danh mục sản phẩm của cửa hàng: xem/lọc, thêm/sửa chi tiết 3 tab (Thông tin & Ảnh, Thông số kỹ thuật, Biến thể tuỳ chọn), điều chỉnh kho nhanh, bật/tắt kinh doanh hoặc xoá hàng loạt, nhập/xuất CSV.
- **Điều kiện tiên quyết:** Đã đăng nhập với `role == 'seller'` hoặc `'admin'`.
- **Luồng chính:**
  1. Hiển thị danh sách sản phẩm (`SellerResponsiveTable` trên Desktop ≥ 760px; danh sách thẻ đầy đủ thao tác trên Mobile < 760px), thanh lọc trạng thái (`Tất cả`, `Đang mở bán`, `Đang tạm ẩn`, `Hết hàng`, `Sắp hết hàng`), lọc danh mục và tìm theo tên/SKU.
  2. **Thêm / Sửa sản phẩm (`SellerProductFormDialog`):** Giao diện 3 tab cố định bằng `IndexedStack` (không tự chuyển tab khi vuốt ngang):
     - *Tab 1 — Thông tin & Ảnh:* Tên SP, Mã SKU (có nút tạo tự động, làm slug docID), Danh mục, Giá niêm yết, Tồn kho khởi tạo (khi tạo mới), công tắc mở bán, Album 1–9 ảnh (nhập URL, dán Base64 có trình chẩn đoán lỗi định dạng, hoặc **Tải ảnh từ máy** tự nén tối ưu dung lượng) và Mô tả Markdown.
     - *Tab 2 — Thông số kỹ thuật:* Danh sách cặp tên – giá trị lưu xuống `products/{id}/specs/{key}`.
     - *Tab 3 — Biến thể tuỳ chọn (`SellerOptionGroupsEditor`):* Tạo/sửa các nhóm biến thể (hoặc chọn preset mẫu như Màu sắc, Dung lượng), nhập chênh lệch giá (`+đ`) và ảnh riêng cho từng lựa chọn.
  3. **Thao tác nhanh & Hàng loạt:** Bật/tắt `is_available` ngay trên dòng/thẻ; mở dialog sửa tồn nhanh (`showSellerQuickStockDialog`); chọn nhiều dòng để **Mở bán hàng loạt**, **Tạm ẩn hàng loạt** hoặc **Xoá hàng loạt**.
  4. **Xuất / Nhập Excel (CSV) & Quản lý Danh mục nhanh:** Bấm **Xuất Excel** để tải CSV danh sách sản phẩm; bấm **Nhập Excel** để tải file mẫu `Mau_Nhap_San_Pham.csv`, chọn file CSV hoặc dán dữ liệu để nhập nhiều sản phẩm một lần; mở dialog **Danh mục** để thêm/sửa nhanh danh mục.
- **Luồng thay thế / Ngoại lệ:**
  - *Trùng mã SKU khi tạo mới:* Chặn lưu để tránh ghi đè dữ liệu ảnh và specs cũ.
  - *Chuỗi Base64 bị cắt cụt hoặc URL sai định dạng:* Hiển thị thông báo chẩn đoán lỗi cụ thể (`diagnoseBase64Error` / `instantiateImageCodec`).
- **Quy tắc nghiệp vụ:**
  - Thông tin sản phẩm (`products`) và số lượng tồn kho (`inventory`) tách biệt thành 2 collection độc lập về quyền bảo mật.

---

#### UC-17: Quản lý Tồn kho, Bù kho Nhanh & Lịch sử Phiếu Nhập/Xuất
- **Tác nhân:** Seller, Admin
- **Route / Màn hình:** `/seller/inventory` (`SellerInventoryScreen`, `SellerMovementsTab`, `seller_inventory_dialogs.dart`)
- **Mô tả:** Giám sát 3 chỉ số tồn kho (`On-hand`, `Reserved`, `Available`), xử lý cảnh báo sắp hết/hết hàng, nhập/điều chỉnh kho có lý do kiểm toán, bù kho nhanh hàng loạt, nhập kho bằng CSV và tra cứu lịch sử phiếu nhập xuất.
- **Luồng chính:**
  1. Hiển thị 4 thẻ KPI (tương tác bấm để lọc nhanh): Tổng mã SP, Còn hàng an toàn, Đang có đặt giữ, Sắp hết / Hết hàng.
  2. **Tab 1 — Tồn kho mặt hàng:** Hiển thị bảng (Desktop) hoặc thẻ 3 cột chỉ số (Mobile < 760px). Bấm **Điều chỉnh kho** trên từng sản phẩm để chọn loại phiếu (Nhập kho +, Xuất/Điều chỉnh -) kèm lý do bắt buộc → chạy Transaction cập nhật `inventory/{id}` và ghi phiếu `stock_movements`.
  3. **Bù nhanh hàng sắp hết (`showSellerAutoRestockDialog`):** Chọn nâng lên định mức an toàn hoặc cộng cố định (+N cái/mã) cho toàn bộ mặt hàng sắp hết/hết hàng trong 1 đợt batch.
  4. **Nhập kho CSV (`showSellerInventoryCsvImportDialog`):** Tải/dán danh sách `SKU, Số lượng (+/-), Ghi chú` để nhập kho hàng loạt.
  5. **Tab 2 — Lịch sử phiếu nhập xuất (`SellerMovementsTab`):** Hiển thị realtime các phiếu `purchase`, `reserve`, `sale_online`, `adjustment`, `return`, `release` kèm dấu vết người thực hiện và thời gian; hỗ trợ xuất báo cáo tồn kho CSV.
- **Quy tắc nghiệp vụ:**
  - Bất biến Rules bắt buộc: `Δstock_available == Δstock_on_hand - Δstock_reserved`; mọi bản ghi `stock_movements` là **chỉ ghi thêm (append-only)**, không cho sửa hoặc xoá.

---

#### UC-18: Quản lý Doanh thu, Đối soát Thanh toán & Xuất Báo cáo Excel/CSV
- **Tác nhân:** Seller, Admin
- **Route / Màn hình:** `/seller/revenue` (`SellerRevenueScreen`, `OrderRevenueDetailDialog`, `RevenueCalculator`)
- **Mô tả:** Theo dõi và đối soát doanh thu bán hàng từ các đơn hợp lệ (loại trừ đơn đã huỷ), phân tách doanh thu đã thu tiền và chờ thanh toán giữa hai kênh COD và VietQR, xuất báo cáo CSV.
- **Luồng chính:**
  1. Seller chọn bộ lọc thời gian (`Tất cả`, `Hôm nay`, `7 ngày qua`, `30 ngày qua`, `Tuỳ chỉnh`), lọc phương thức thanh toán và từ khoá tìm kiếm.
  2. Hệ thống tính toán bằng `RevenueCalculator` và hiển thị 4 thẻ KPI: Doanh thu thực thu (`paid`), Chờ thanh toán (`unpaid`), Doanh thu COD, Doanh thu VietQR.
  3. Chuyển đổi giữa 3 tab: **Đã thu tiền**, **Chờ thanh toán**, **Tất cả đơn**.
  4. Bấm **Chi tiết** trên một đơn (hoặc trên thẻ mobile) để mở `OrderRevenueDetailDialog` xem phân rã tiền hàng, giảm giá, phí ship, trạng thái đối soát.
  5. Bấm **Xuất Excel (.csv)** để tải báo cáo doanh thu tương ứng với tập đơn đang lọc.

---

### Nhóm E — Phân hệ Quản trị Hệ thống (`Admin Panel`)

#### UC-19: Dashboard Tổng quan Điều hành
- **Tác nhân:** Admin, Seller
- **Route / Màn hình:** `/admin/dashboard` và `/seller/dashboard` (`AdminDashboardScreen`)
- **Mô tả:** Cung cấp bức tranh vận hành theo thời gian thực toàn cửa hàng: doanh thu, tăng trưởng đơn hàng, phân bổ trạng thái đơn, top sản phẩm bán chạy và cảnh báo tồn kho thấp.
- **Luồng chính:**
  1. Người vận hành mở trang Dashboard (`/admin/dashboard` hoặc `/seller/dashboard`).
  2. Chọn khung thời gian phân tích; hệ thống tổng hợp dữ liệu realtime từ `orders`, `products` và `inventory`.
  3. Hiển thị các khối: KPI tài chính (tổng doanh thu, tổng đơn, giá trị trung bình), biểu đồ doanh thu (`_RevenueChartCard`), đường ống đơn hàng theo trạng thái (`pending` → `completed`), Top sản phẩm bán chạy, Danh sách sản phẩm sắp hết kho và Đơn hàng gần đây.

---

#### UC-20: Quản lý Người dùng, Phân quyền & Hồ sơ Khách hàng 360°
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/users` (`AdminUsersScreen`, `AdminCustomer360Dialog`)
- **Mô tả:** Quản trị danh sách tài khoản toàn hệ thống, tìm kiếm/lọc theo vai trò, thay đổi phân quyền, khoá/mở khoá tài khoản, xem bức tranh toàn diện Khách hàng 360° và ghi đè hạng thành viên.
- **Điều kiện tiên quyết:** Đã đăng nhập với `role == 'admin'`.
- **Luồng chính:**
  1. Admin xem danh sách tài khoản trên `users` kèm thống kê tổng đơn và tổng chi tiêu hợp lệ của từng khách.
  2. Lọc theo vai trò (`Tất cả`, `Customer`, `Seller`, `Admin`) hoặc tìm theo Email, Tên, SĐT.
  3. **Đổi vai trò (`changeUserRole`):** Chọn tài khoản và chọn vai trò mới (`customer` / `seller` / `admin`) → kiểm tra phân cấp quyền hợp lệ và ghi `audit_logs`.
  4. **Khoá / Mở khoá tài khoản (`toggleUserActive`):** Chuyển đổi `is_active` (true ↔ false) kèm ghi nhận lý do vào `audit_logs`.
  5. **Hồ sơ Khách hàng 360° (`AdminCustomer360Dialog`):** Bấm icon 360° trên dòng người dùng để xem toàn bộ:
     - Chỉ số KPI cá nhân (Tổng đơn, Đơn hoàn tất, Tổng chi tiêu, Hạng thành viên hiện tại).
     - Chức năng **Ghi đè hạng thành viên (`updateUserTierOverride`)** giúp Admin nâng/hạ hạng đặc cách cho khách hàng kèm ghi log.
     - Sổ địa chỉ nhận hàng đã lưu của khách (`users/{uid}/addresses`).
     - Toàn bộ lịch sử đơn hàng của khách hàng đó.
- **Quy tắc nghiệp vụ:**
  - Kiểm tra phân cấp bảo mật (`_verifyAdminHierarchyPermission`): không cho phép thao tác trái phân cấp hoặc tự hạ quyền mất kiểm soát; mọi thay đổi quyền/hạng/trạng thái đều lưu vào `audit_logs`.

---

#### UC-21: Quản lý Danh mục Sản phẩm & Thao tác Sản phẩm trong Danh mục
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/categories` (`AdminCategoriesScreen`, `CategoryProductsManagerDialog`)
- **Mô tả:** Quản trị cấu trúc danh mục sản phẩm của cửa hàng và điều phối nhanh các sản phẩm bên trong từng danh mục.
- **Luồng chính:**
  1. Hiển thị danh sách danh mục (`categories`) kèm biểu tượng, thứ tự sắp xếp `sort_order`, số lượng sản phẩm trực thuộc và trạng thái `Hoạt động / Đang ẩn`.
  2. **Thêm / Sửa danh mục (`saveCategoryAdmin`):** Nhập tên danh mục, icon, thứ tự hiển thị và trạng thái → lưu Firestore và ghi `audit_logs`.
  3. **Bật / Tắt hiển thị (`toggleCategoryActive`):** Ẩn/hiện nhanh danh mục trên storefront.
  4. **Xoá danh mục kèm di chuyển sản phẩm (`migrateProductsAndDeleteCategory`):** Nếu danh mục còn sản phẩm, bắt buộc chọn danh mục đích để chuyển toàn bộ sản phẩm sang trước khi xoá danh mục cũ.
  5. **Quản lý sản phẩm trong danh mục (`CategoryProductsManagerDialog`):** Xem danh sách sản phẩm thuộc danh mục đó (bảng Desktop / thẻ Mobile < 760px), sửa giá nhanh (`quickUpdateProductPrice`), chuyển nhiều sản phẩm sang danh mục khác (`moveSelectedProductsCategory`), bật/tắt trạng thái hoặc xoá vĩnh viễn sản phẩm.

---

#### UC-22: Quản lý Hoá đơn VAT & Kế toán
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/invoices` (`AdminInvoicesScreen`)
- **Mô tả:** Tập hợp và theo dõi các đơn hàng có yêu cầu xuất hoá đơn giá trị gia tăng (VAT) từ bước Checkout, hỗ trợ sao chép thông tin thuế nhanh và đánh dấu trạng thái xuất hoá đơn.
- **Luồng chính:**
  1. Hệ thống lọc toàn bộ đơn hàng có cờ yêu cầu xuất hoá đơn VAT (`vatInfo != null`).
  2. Admin lọc theo tab trạng thái: **Tất cả**, **Chờ xuất HĐ**, **Đã xuất HĐ**, hoặc tìm theo Mã đơn, Mã số thuế (MST), Tên công ty, Email nhận HĐ.
  3. Trên từng thẻ `_VatOrderCard`, hiển thị mã đơn, tổng tiền thanh toán, MST, Tên doanh nghiệp, Địa chỉ công ty, Email nhận HĐ kèm nút **Copy 1-click** cho từng trường thuế.
  4. **Đánh dấu đã xuất hoá đơn (`markVatInvoiceIssued`):** Bấm xác nhận → nhập Số hoá đơn / ghi chú kế toán → cập nhật trạng thái đã xuất và ghi `audit_logs`.
  5. **Thu hồi trạng thái xuất HĐ (`revertVatInvoiceIssued`):** Trường hợp nhập nhầm hoặc cần xuất lại hoá đơn điều chỉnh, Admin thu hồi trạng thái về chờ xuất kèm ghi `audit_logs`.

---

#### UC-23: Quản lý Cửa hàng / Chi nhánh
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/stores` (`AdminStoresScreen`)
- **Mô tả:** Quản lý danh sách các cửa hàng / chi nhánh hệ thống (thông tin liên hệ, địa chỉ, người quản lý, trạng thái mở cửa / tạm dừng / thùng rác).
- **Luồng chính:**
  1. Hiển thị danh sách chi nhánh dưới dạng lưới thẻ responsive (`stores`) với bộ lọc: `Tất cả`, `Đang mở cửa`, `Tạm dừng`, `Thùng rác` và thanh tìm kiếm.
  2. Nếu chưa có cửa hàng nào, cung cấp nút khởi tạo dữ liệu chi nhánh mẫu (`seedInitialStoresIfEmpty`).
  3. **Thêm / Chỉnh sửa chi nhánh (`saveStore`):** Nhập tên chi nhánh, mã chi nhánh, địa chỉ, SĐT, quản lý, trạng thái hoạt động → lưu `stores/{id}` và ghi `audit_logs`.
  4. **Xoá mềm & Khôi phục (`deleteStore` / `restoreStore`):** Đưa chi nhánh vào Thùng rác (`deleted_at`) hoặc khôi phục lại trạng thái trước đó.

---

#### UC-24: Can thiệp Ngoại lệ Break-Glass Khẩn cấp
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/break-glass` (`AdminBreakGlassScreen`)
- **Mô tả:** Kênh can thiệp đặc quyền xử lý sự cố vận hành khẩn cấp vượt qua các luồng thông thường (đổi giá gấp, sửa tồn kho thực tế, cưỡng chế chuyển/hoàn trạng thái đơn hàng) với cơ chế bắt buộc ghi lý do kiểm toán bất biến.
- **Điều kiện tiên quyết:** `role == 'admin'`.
- **Luồng chính:**
  1. Admin mở `/admin/break-glass` và chọn 1 trong 3 nghiệp vụ (giao diện 2 cột trên Desktop / xếp dọc trên Mobile):
     - **Tab 1 — Cưỡng chế Giá Sản phẩm (`overrideProductPrice`):** Chọn sản phẩm → nhập giá mới (đã format hàng nghìn, chặn ký tự chữ) + lý do → cập nhật giá trực tiếp.
     - **Tab 2 — Cưỡng chế Tồn kho (`overrideInventoryStock`):** Chọn sản phẩm → nhập trực tiếp số lượng `stock_on_hand` mới + lý do → Transaction đồng bộ `stock_available` và ghi phiếu điều chỉnh vào `stock_movements`.
     - **Tab 3 — Can thiệp Trạng thái Đơn (`overrideOrderStatus`):** Chọn đơn hàng bất kỳ → chọn trạng thái đích (cho phép cả chuyển ngược hoặc huỷ ngoại lệ khi quy trình bình thường bị kẹt) + lý do bắt buộc → cập nhật đơn, điều chỉnh kho tương ứng và ghi `orders/{id}/history`.
  2. Mọi thao tác Break-Glass đều yêu cầu **Lý do can thiệp** khác rỗng và tự động ghi vết đầy đủ vào `audit_logs` (gồm actor, action, target, dữ liệu trước/sau).

---

#### UC-25: Quản trị Tuyển dụng & Nội dung Chân trang Website
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/content` (`AdminContentScreen`)
- **Mô tả:** Quản trị tin tuyển dụng hiển thị tại `/info/careers` và biên tập nội dung giới thiệu, cam kết, các mục chân trang (`WebFooter`) hiển thị trên toàn storefront khách hàng.
- **Luồng chính:**
  1. **Tab 1 — Tin Tuyển Dụng (`careers`):**
     - Xem danh sách các vị trí đang tuyển / đã đóng.
     - Thêm mới hoặc chỉnh sửa tin (`_CareerFormDialog`): Vị trí tuyển dụng, mức lương, mô tả công việc, danh sách yêu cầu ứng viên (hỗ trợ gắn tiền tố `[x]` để hiển thị dấu đỏ `✗` hoặc mặc định dấu xanh `✓`), trạng thái (`active` / `closed`).
     - Bật/tắt trạng thái hoặc xoá tin tuyển dụng (`toggleCareerStatus`, `deleteCareer`), cập nhật realtime lên trang `/info/careers`.
  2. **Tab 2 — Giới thiệu & Chân trang (Footer) (`settings/store`):**
     - Chỉnh sửa nội dung giới thiệu cửa hàng, cam kết bảo hành, dòng bản quyền Copyright, bật/tắt khối bản đồ địa chỉ & badge cam kết trên `WebFooter` → lưu cập nhật lên Firestore và ghi `audit_logs`.

---

#### UC-26: Cấu hình Hệ thống Cửa hàng, Vùng giao hàng & Nhật ký Audit Logs
- **Tác nhân:** Admin
- **Route / Màn hình:** `/admin/settings` (`AdminSettingsScreen`) và `/admin/audit-logs` (`AdminAuditLogsScreen`)
- **Mô tả:** Thiết lập thông số vận hành toàn cửa hàng (thông tin shop, giờ mở cửa, phí ship mặc định, tài khoản VietQR nhận tiền, vùng giao hàng) và tra cứu toàn bộ nhật ký kiểm toán hệ thống.
- **Luồng chính:**
  1. **Cấu hình Cửa hàng (`/admin/settings`):**
     - Cập nhật tên cửa hàng, SĐT/Hotline, địa chỉ, giờ mở cửa, phí giao hàng mặc định `delivery_fee_flat`.
     - Cập nhật thông tin ngân hàng nhận tiền VietQR (`bank_bin`, `bank_account_no`, `bank_account_name`) phục vụ dựng mã QR thanh toán ở UC-13.
     - **Quản lý Vùng giao hàng (`delivery_zones`):** Thêm/sửa/ẩn/xoá phí giao hàng riêng theo từng Thành phố – Quận/Huyện.
  2. **Tra cứu Nhật ký Kiểm toán (`/admin/audit-logs`):**
     - Đọc luồng `auditLogsStream` từ collection `audit_logs` (chỉ Admin có quyền đọc, không ai được sửa/xoá).
     - Lọc theo nhóm hành động (Phân quyền, Sản phẩm/Danh mục, Kho hàng, Đơn hàng, Hoá đơn VAT, Cấu hình, Break-Glass), tìm kiếm theo ID/Actor/Lý do và sắp xếp mới nhất/cũ nhất.
     - Bấm vào từng dòng log để mở hộp thoại **Chi Tiết Bản Ghi Kiểm Toán** xem đầy đủ UID người thực hiện, email, thời gian, đối tượng và payload thay đổi.

---

## 5. Quy tắc Nghiệp vụ & Bất biến Cốt lõi Toàn Web

1. **Vòng đời Trạng thái Đơn hàng (`orders/{id}.status`):**
   ```text
   pending ──▶ confirmed ──▶ packing ──▶ shipped ──▶ delivered ──▶ completed
      │            │           │           │
      └────────────┴───────────┴───────────┴──▶ canceled (bắt buộc có cancel_reason & canceled_by)
   ```
   - `payment_status` tách bạch hoàn toàn khỏi `status`, nhận 3 giá trị: `unpaid | paid | refunded`.
   - Quy trình thông thường không cho phép chuyển ngược trạng thái; trường hợp ngoại lệ bắt buộc đi qua **UC-24 (Break-Glass)** kèm lý do kiểm toán.

2. **Bất biến Tồn kho Chống bán quá tồn (`inventory/{productId}`):**
   - Luôn duy trì: `stock_available = stock_on_hand - stock_reserved` với mọi giá trị `>= 0`.
   - Khi khách đặt hàng (UC-12): **chỉ giữ chỗ** (`stock_reserved += qty`, `stock_available -= qty`).
   - Khi Seller duyệt đơn `confirmed` (UC-15): **trừ kho thực tế** (`stock_on_hand -= qty`, `stock_reserved -= qty`).
   - Khi huỷ đơn (UC-14 / UC-15): **nhả giữ chỗ** (`release`) hoặc **nhập hoàn trả** (`return`) tương ứng.
   - Mọi thay đổi tồn kho đều bắt buộc ghi bản ghi bất biến tại `stock_movements`.

3. **Bảo mật Phân quyền & Kiểm toán (`firestore.rules`):**
   - Quyền truy cập được đồng bộ nhất quán ở cả tầng giao diện (`RouteGuardPolicy`, `SellerShell`) lẫn tầng cơ sở dữ liệu (`firestore.rules` đọc trực tiếp `users/{request.auth.uid}.role`).
   - Toàn bộ hành động quản trị quan trọng trên Admin Panel đều phải gọi qua cơ chế audited batch của `AdminRepository` để ghi nhận không thể chối bỏ vào `audit_logs`.

4. **Đáp ứng Đa thiết bị (Responsive Web Desktop & Mobile):**
   - Giao diện Storefront, Seller Panel và Admin Panel tự động thích nghi cho cả màn hình Desktop (`>= 760px` / `>= 900px`) và màn hình Mobile trình duyệt (`390px–450px`): chuyển bảng dữ liệu rộng sang dạng thẻ (card list) đầy đủ thao tác, rút gọn thanh điều hướng vào `Drawer`, và co giãn dialog/phân trang không tràn khung hình.

