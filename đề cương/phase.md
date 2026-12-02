# KẾ HOẠCH THỰC HIỆN — ỨNG DỤNG TMĐT ĐA NỀN TẢNG BẰNG FLUTTER + AI CHATBOT (CLOUD & LLM API)

> Nguồn đặc tả chi tiết: `de-tai-tong-the.md`.
> Cập nhật: 30/09/2026.
> Thời gian thực hiện: **24/09/2026 – 07/01/2027**.

---

## 1. Tổng quan

| Hạng mục | Giá trị |
|---|---|
| Tên đề tài | **Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng (Sử dụng Cloud & LLM API)** |
| Tên ứng dụng | **DHHShop** |
| Dart package | `do_an_tot_nghiem` · Firebase project `hddshop-bea07` |
| Project Firebase | `hddshop-bea07` (gói Spark — miễn phí) |
| Nền tảng phát hành | Android (APK) + Web — một mã nguồn Flutter duy nhất, đặt ở **thư mục gốc repo** (không có thư mục con `client/`) |
| Mã nguồn | `do-an-tot-nghiep` (public) — tài liệu đặc tả ở thư mục `đồ án` |

**Nguyên tắc xuyên suốt:** ưu tiên một MVP chạy được hết luồng nghiệp vụ (catalog → kho → đơn → thanh toán → giao hàng) hơn là nhồi thật nhiều công nghệ vào nhưng không tính năng nào chạy nổi.

---

## 2. Công nghệ đã chọn

| Hạng mục | Lựa chọn |
|---|---|
| Frontend | **Flutter (Dart)** — một mã nguồn cho Android + Web |
| State management | Riverpod |
| Routing | go_router |
| Backend | **Firebase (gói Spark miễn phí)**: Authentication · Firestore + **Security Rules** — không deploy Cloud Functions / Storage ở production |
| Database | **Cloud Firestore** (NoSQL document — collections / subcollections) |
| Logic nghiệp vụ | **Flutter client-side** (Firestore transaction + Security Rules validate) · Cloud Functions chỉ dùng trên Emulator để dev/test |
| Authentication | Firebase Auth (email/password) + trường `role` trên `users/{uid}` |
| Realtime | Firestore snapshot listeners (tự reconnect + resync) |
| Ảnh sản phẩm | **base64 nén trong Firestore** (~200–300 KB/doc) — gói Spark không có Cloud Storage |
| Hosting web | Firebase Hosting (bản build Flutter Web release) |
| LLM chat | **Gemini REST** gọi thẳng từ app (key qua `--dart-define`, không nhúng vào mã nguồn) |
| Embedding / RAG | Gemini text-embedding — vector lưu Firestore, **cosine similarity tính app-level trong client** |
| Thanh toán | COD + **VietQR** (payload EMVCo dựng client-side bằng Dart, render `qr_flutter`) — Seller xác nhận `paid` thủ công |
| Dev + Test | **Firebase Emulator Suite** (Auth / Firestore / Functions) + `flutter test` |
| CI/CD | **GitHub Actions** — analyze/test + Emulator tests → build Web + APK |
| Seed dữ liệu | Script local dùng Firebase Admin SDK (`scripts/seed_production.mjs`) |
| Hạ tầng không dùng | Docker, PostgreSQL, Redis, Kubernetes, Terraform, tự quản server |

---

## 3. Các quyết định thiết kế

Mỗi quyết định dưới đây đều có một lý do kỹ thuật cụ thể — đây là những chỗ hội đồng review hay đặt câu hỏi.

### 3.1 Dùng Firebase serverless thay vì tự vận hành server

Đề tài hướng theo hướng đề cương tối giản hướng Cloud. Toàn bộ backend chạy trên Firebase (Auth, Firestore, Hosting) nên **không phải thuê, cấu hình hay vận hành máy chủ nào**. Đổi lại, không có tầng server tự do kiểm soát, nên **Security Rules phải chặt và kiểm thử kỹ** (mục 5.2).

### 3.2 Ba vai trò: `admin` / `seller` / `customer`

Cửa hàng **tự giao** trong phạm vi MVP, không thuê đơn vị vận chuyển:

- **Không có vai trò shipper** — thêm shipper sẽ kéo theo bảng phân công đơn, bàn giao đơn, bằng chứng giao hàng: nhiều màn hình cho một quy trình không tồn tại ngoài đời thực.
- **Không có vai trò viewer** — cửa hàng quy mô nhỏ không có chỗ cho "xem nhưng không sửa". Cần xem thì dùng `admin`, cần thao tác vận hành thì dùng `seller`.

### 3.3 Trường `role` trên `users/{uid}`, không dùng custom claims

`role` đọc bằng `get()` trong Security Rules. Lý do:

- Custom claims phải đồng bộ token qua Admin SDK — việc mà gói Spark không hỗ trợ ở production.
- Client cũng đọc thẳng doc `users/{uid}` cho RouteGuard và điều kiện hiển thị. Cả hai cùng **một nguồn sự thật duy nhất**, không có nguy cơ lệch dữ liệu giữa Rules và giao diện.

### 3.4 Tách `inventory` khỏi `products` — bắt buộc về mặt bảo mật

Đây là quyết định quan trọng nhất về mô hình dữ liệu.

Nếu đặt tồn kho trong doc `products`:

- Seller cần quyền ghi `products` để sửa tên / giá / ảnh → Security Rules buộc phải cho seller ghi **toàn bộ document**.
- Hệ quả: seller cũng tự set `stock` tuỳ ý, tạo hàng giả.

Tách `inventory/{productId}` ra thành collection riêng cho phép khoá đúng: `products` chỉ chứa thông tin mô tả, còn `inventory` là dữ liệu tồn kho với bất biến hiệu riêng.

### 3.5 Không có trường `store_id`

MVP chỉ quản lý **một cửa hàng**. Trường `store_id` ở mọi doc sẽ chỉ mang một giá trị hằng số — vô nghĩa và làm docID dài thêm không cần thiết. Vì vậy docID rút gọn: `inventory/{productId}`, `orders/{idempotencyKey}`.

Khi mở rộng đa cửa hàng, sẽ thêm lại `store_id` vào docID và thêm `users/{uid}/store_members`.

### 3.6 Ảnh sản phẩm lưu dạng base64 trong Firestore

Gói Spark không có Cloud Storage, nên ảnh lưu trực tiếp trong doc `products.image_data`, đã nén. Giới hạn Firestore là **1 MB/doc** — nén xuống ~200–300 KB là thoải mái.

Không có ảnh bằng chứng giao hàng vì không có shipper.

### 3.7 Logic nghiệp vụ chạy client-side, Security Rules chịu trách nhiệm validate

Gói Spark không cho deploy Cloud Functions ở production, nên toàn bộ nghiệp vụ chuyển về **Firestore transaction phía client + Security Rules**. Đây là đánh đổi có chủ đích: Rules phải chặt, và mọi ràng buộc nghiệp vụ đều phải có phép thử Emulator đi kèm (mục 5.2).

### 3.8 docID deterministic chống trùng

Firestore không có ràng buộc `UNIQUE` như SQL. Quy ước:

| Ràng buộc SQL | Cách hiện thực trên Firestore |
|---|---|
| `unique(email)` | Firebase Auth |
| `unique(city, district)` trên vùng giao | docID = `{city}_{district}` |
| `unique(product_id)` trên tồn kho | docID = `{productId}` |
| `unique(user_id) WHERE status='active'` (1 giỏ active) | doc cố định `carts/active` |
| `unique(idempotency_key)` trên đơn | docID = `{idempotencyKey}` |
| `unique(order_id)` trên thanh toán | docID = `orderId` → tự chặn double-confirm |

Toàn bộ thời gian dùng **Firestore Timestamp (UTC)**, chỉ định dạng `Asia/Ho_Chi_Minh` ở tầng hiển thị.

---

## 4. Kiến trúc hệ thống

```text
┌──────────────────────────────────────────────────┐
│   Flutter (Dart) — Android + Web SPA             │
│  Customer Storefront (catalog / giỏ / đơn)       │
│  + Chatbot · Seller · Admin · Dashboard · Audit  │
│  Realtime: Firestore snapshot listeners          │
│  Logic nghiệp vụ: transaction client-side        │
│  + validate + sanitize + RAG (cosine + Gemini)  │
└───────┬─────────────────────────┬───────────────┘
        │ Firebase SDK            │ snapshot listener
┌───────▼─────────────────────────▼───────────────┐
│            Firebase (gói Spark — miễn phí)        │
│  ┌──────────┬────────────────────┐              │
│  │ Auth     │ Firestore          │              │
│  │ email/pw │ data + Rules       │              │
│  │ + role   │ (validate + RBAC)  │              │
│  └──────────┴────────────────────┘              │
│  ┌──────────┐                                   │
│  │ Hosting  │  (bản build Flutter Web)          │
│  └──────────┘                                   │
└───────┬─────────────────────────────────────────┘
        ▼
  Gemini REST (chat + embedding, gọi trực tiếp từ app)
  GitHub Actions (CI: test → build Web + APK)
  VietQR (payload EMVCo dựng client-side bằng Dart)
```

**Môi trường dev/test — Firebase Emulator Suite (local)**

| Emulator | Dùng để |
|---|---|
| `emulator:auth` | Firebase Auth |
| `emulator:firestore` | Firestore + Security Rules — **kiểm thử Rules bắt buộc chạy ở đây** |
| `emulator:functions` | Cloud Functions local (`ping`, `seedDemoData`) — chỉ dev/test, không deploy |
| `emulator:hosting` | phục vụ bản build Flutter Web |

**Môi trường demo — Firebase `hddshop-bea07`**

| Dịch vụ | Vai trò |
|---|---|
| Firebase Hosting | bản build Flutter Web public |
| Cloud Firestore | toàn bộ dữ liệu + Security Rules |
| Firebase Auth | đăng ký / đăng nhập, `role` lưu ở `users/{uid}.role` |
| Gemini REST | chatbot + embedding (key qua `--dart-define`) |
| GitHub Actions | CI: kiểm thử → build |

---

## 5. Kế hoạch triển khai — 5 giai đoạn

| Giai đoạn | Nội dung | Thời gian | Công | Trạng thái |
|---|---|---|---|---|
| **GĐ1** | Nền tảng Flutter + Authentication | 26/09 – 27/09/2026 | 2 | ✅ xong |
| **GĐ2** | Firestore model + Security Rules + Catalog | 28/09 – 04/10/2026 | 3 | 🔄 đang làm |
| **GĐ3** | Kho + Giỏ hàng + Đơn + Thanh toán | 05/10 – 01/11/2026 | 9 | ⬜ chưa bắt đầu |
| **GĐ4** | Realtime + Chatbot RAG | 02/11 – 29/11/2026 | 7 | ⬜ chưa bắt đầu |
| **GĐ5** | Dashboard + Kiểm thử + CI/CD + Giám sát vận hành | 30/11 – 20/12/2026 | 6 | ⬜ chưa bắt đầu |

Tổng công của kế hoạch: **27 công** (GĐ1 2 · GĐ2 3 · GĐ3 9 · GĐ4 7 · GĐ5 6), rải trên 15 tuần làm cuối tuần và ngày rảnh. Mỗi tiểu mục được đánh số `GĐ x.y` và ghi kèm công ước tính.

---

### GĐ1 — Nền tảng Flutter + Authentication ✅

**GĐ 1.1 Môi trường phát triển** · 0,5 công

- Flutter SDK + Android SDK — `flutter doctor` sạch (Android + Web)
- Firebase CLI · `flutterfire configure` sinh `lib/firebase_options.dart` cho project `hddshop-bea07`
- Khởi tạo Emulator Suite (Auth, Firestore, Functions) — **không khởi tạo Storage** (gói Spark không có)
- Node.js LTS cho phần script Node.js
- Mật khẩu: JDK 21 bắt buộc, xem mục 7.7

**GĐ 1.2 Ứng dụng Flutter** · 0,5 công

- Một codebase phát hành cho cả Android và Web (build Web bằng `-d chrome`, không có `windows/`), đặt ở thư mục gốc repo
- Riverpod quản lý state · go_router định tuyến
- Data layer dùng **Firebase SDK** (`core/auth/firestore`) — không dùng lớp HTTP trung gian

**GĐ 1.3 Authentication & RBAC** · 1 công

- Đăng ký / đăng nhập email-password qua `firebase_auth`
- `role` mặc định `customer` khi đăng ký; client tạo hồ sơ `users/{uid}` ngay sau khi đăng ký
- Splash kiểm tra trạng thái phiên · RouteGuard chuyển hướng theo `role`
- Firebase Console: đã bật phương thức **Email/Password** trên `hddshop-bea07`

**Tiêu chí hoàn thành:** đăng ký / đăng nhập chạy thật trên Emulator · `flutter analyze` 0 lỗi.

**Tổng GĐ1: 2 công** (26/09 – 27/09/2026 — cả hai ngày đều là cuối tuần).

---

### GĐ2 — Firestore model + Security Rules + Catalog 🔄 đang làm

**GĐ 2.1 Mô hình dữ liệu — 18 entity / 6 nhóm A–F** · 0,5 công

18 entity tổ chức thành **6 nhóm A–F** (đặc tả `§12`), docID deterministic chống trùng:

| Nhóm | Entity |
|---|---|
| A — Định danh, phân quyền, cấu hình | `users` · `settings/store` · `delivery_zones` · `users/{uid}/addresses` |
| B — Catalog điện tử | `categories` · `products` · `products/{id}/specs` |
| C — Kho chung | `inventory` · `stock_movements` |
| D — Giỏ hàng & đơn online | `users/{uid}/carts/active` (+`items`) · `orders` (+`items`, `history`) |
| E — Thanh toán | `payments` |
| F — Chatbot & audit | `chat_conversations` (+`messages`) · `audit_logs` |

**GĐ 2.2 Security Rules — phân quyền theo role** · 0,5 công

`firestore.rules` là **tầng kiểm soát truy cập và validate duy nhất** ở production (do mục 3.7). Phần phân quyền:

- Helper `role()` đọc `users/{uid}.role` bằng `get()` → phân nhánh `isCustomer` / `isSeller` / `isAdmin` / `isStaff`
- `validRole()` chỉ chấp nhận đúng 3 giá trị `customer` / `seller` / `admin`
- Đọc công khai: `products`, `inventory` · Dữ liệu riêng: `orders`, `payments`, `chat` theo chủ sở hữu + vai trò
- `users/{uid}`: khách chỉ sửa hồ sơ của chính mình và không tự đổi `role`; chỉ Admin mới gán role được
- `match /{document=**}` chặn mặc định — truy cập phải được cho phép tường minh

**GĐ 2.3 Security Rules — bất biến tồn kho & chặn field lọt** · 0,5 công

- **Chặn field tồn lọt vào doc `products`** — cơ chế bảo vệ tương ứng mục 3.4
- **Kiểm bất biến hiệu** trong `inventory`: `Δstock_available == Δstock_on_hand − Δstock_reserved`
- Mọi biến động tồn phải kèm `stock_movements` với `reason` + `actor_id`, không sửa/xoá được

**Giới hạn đã biết — cần nói rõ trong báo cáo:** Security Rules chỉ kiểm được **quan hệ giữa các con số**, không kiểm được con số có thật hay không. Tài khoản `seller` vẫn ghi thẳng `stock_on_hand` được — vì điều chỉnh tồn vốn là việc hợp lệ của họ. Lớp bảo vệ thật sự nằm ở:

1. Nhật ký `stock_movements` bắt buộc có `reason` + `actor`, không sửa/xoá được
2. `audit_logs` cho phép Admin đối chiếu lại toàn bộ thao tác nhạy cảm

Muốn chặn tuyệt đối thì phải có Cloud Functions kiểm lại — rời gói Spark, ghi như hướng nâng cấp.

**GĐ 2.4 Security Rules — đơn, thanh toán, chat, audit** · 0,5 công

- Huỷ đơn bắt buộc có `cancel_reason` + `canceled_by`
- `payments` docID = orderId nên tự chặn double-confirm; COD bắt buộc có `cod_collected_amount` + `collected_by` + `collected_at`
- Đơn không chuyển ngược trạng thái (máy trạng thái 6 bước, xem GĐ 3.6)
- `chat_messages` tối đa 4000 ký tự, không sửa sau khi gửi
- `audit_logs` không sửa, không xoá — kể cả Admin

**GĐ 2.5 Kiểm thử Security Rules — 144 phép thử** · 0,5 công

Bộ phép thử `test/rules.test.mjs` dùng `@firebase/rules-unit-testing` chạy trên Emulator Suite. Mỗi phép thử ghi rõ **ai được** và **ai không được** — nếu Rules nới quá tay, phép thử sẽ đỏ chứ không im lặng.

Kết quả hiện tại: **144 phép thử** (58 `canDo` + 86 `cantDo`), đạt 144. Các ràng buộc quan trọng đã kiểm: khách không tự nâng quyền · khách không đọc/ghi được dữ liệu người khác · seller không nâng quyền được · bơm `stock_available` bị chặn bằng bất biến hiệu · thanh toán kép bị chặn · đơn không chuyển ngược trạng thái · `audit_logs` không sửa/xoá được kể cả admin.

**GĐ 2.6 Composite index + seed dữ liệu production** · 0,25 công

- 10 composite index khai báo trong `firestore.indexes.json`, deploy kèm `--only firestore:indexes`
- Script local dùng Firebase Admin SDK (`scripts/seed_production.mjs`): cấu hình `settings/store` (VietQR) + `delivery_zones` + tài khoản demo cho 3 vai trò + catalog ~20 sản phẩm + tồn kho. Có phương án dự phòng import JSON qua Firebase Console.

**GĐ 2.7 Catalog + ảnh base64** · 0,25 công

- CRUD danh mục / sản phẩm **client-side**: validate + sanitize XSS trước khi ghi; Rules kiểm vai trò seller
- **Ảnh sản phẩm base64 nén** lưu ở `products.image_data` (gói Spark không có Storage, giới hạn 1 MB/doc)
- Storefront: lưới sản phẩm + chi tiết thông số + tìm kiếm (normalize + prefix match) + **tồn kho realtime**
- Màn hình seller: CRUD sản phẩm, chọn ảnh, nén trước khi ghi

**Tiêu chí hoàn thành:** CRUD chạy thật trên production · 144/144 phép thử Rules đạt · `flutter analyze` 0 lỗi.

**Tổng GĐ2: 3 công** (28/09 – 04/10/2026 — ba ngày rảnh T2–T4 cộng thêm cuối
tuần 03–04/10 dành cho phần trượt).

---

### GĐ3 — Kho + Giỏ hàng + Đơn + Thanh toán ⬜

**GĐ 3.1 Kho — cấu trúc `inventory`** · 0,5 công

`inventory/{productId}` (docID = productId) với ba trường tồn:

| Trường | Ý nghĩa |
|---|---|
| `stock_on_hand` | Tồn thực có trong kho |
| `stock_reserved` | Đã giữ chỗ cho đơn chưa xác nhận |
| `stock_available` | Có thể bán = `stock_on_hand` − `stock_reserved` |

Tách `inventory` khỏi `products` là bắt buộc về mặt bảo mật (mục 3.4). Trường tồn **không** được ghi vào doc `products`.

**GĐ 3.2 Kho — vòng đời tồn bằng transaction** · 1,5 công

Mọi thay đổi tồn chạy bằng **Firestore transaction phía client**, tuân thủ chu trình ba bước:

```text
reserve  (ngay khi khách đặt, đơn ở pending)
   ↓
deduct   (khi Seller xác nhận đơn)
   ↓
release  (khi huỷ đơn / hết hạn 30' chưa xác nhận tiền)
```

- `reserve` kiểm tra `stock_available >= qty` trước khi ghi — chống bán quá số lượng khả dụng (oversell)
- Vòng đời này là **hạt nhân chống oversell** của cả đồ án: không có Cloud Functions nên transaction phía client là lớp bảo vệ duy nhất
- Listener `inventory` → số tồn trên storefront sống theo thời gian thực

**GĐ 3.3 Kho — `stock_movements` & điều chỉnh tồn** · 0,5 công

- Mọi biến động đều ghi `stock_movements` với `reason` + `actor_id`, không sửa/xoá được
- Do Rules không chặn được seller ghi thẳng `stock_on_hand` (xem GĐ 2.3), nhật ký này là lớp đối chiếu lại
- Màn hình Admin xem lịch sử biến động tồn

**GĐ 3.4 Giỏ hàng** · 1 công

- Một giỏ active mỗi khách: `users/{uid}/carts/active` + `items/{productId}` (docID = productId chống trùng item)
- Sổ địa chỉ `users/{uid}/addresses` để chọn nơi giao
- Tính phí giao theo vùng: `delivery_zones` (theo vùng) + `settings/store.delivery_fee_flat` (flat)

**GĐ 3.5 Checkout — transaction tạo đơn** · 1,5 công

`createOrder` chạy **một transaction client-side** gộp nhiều thao tác:

1. Giữ chỗ tồn (`reserve`) — đọc rồi ghi `inventory` trong cùng transaction
2. Tạo đơn với **docID = `{idempotencyKey}`** → bấm "Đặt" hai lần không tạo hai đơn
3. Ghi `order_items` snapshot — đơn không phụ thuộc sản phẩm còn tồn hay không
4. Tính phí giao từ `delivery_zones` + `settings/store.delivery_fee_flat`
5. Tạo bản ghi `payments` ở trạng thái `unpaid`

**GĐ 3.6 Đơn online — máy trạng thái 6 bước** · 1 công

```text
pending → confirmed → packing → shipped → delivered → completed
   │          │                                    │
   └──────────┴────────── canceled (bắt buộc có lý do) ─────┘
```

| Trạng thái | Ý nghĩa | Ai chuyển |
|---|---|---|
| `pending` | Vừa đặt; nếu chọn QR ngân hàng thì chờ khách chuyển khoản | Khách tạo |
| `confirmed` | Cửa hàng xác nhận nhận đơn | Seller |
| `packing` | Đang đóng gói | Seller |
| `shipped` | Hàng rời cửa hàng, trên đường tới khách | Seller |
| `delivered` | Khách đã nhận; với COD là đã thu tiền tại chỗ | Seller |
| `completed` | `delivered` + đã `paid` thì tự hoàn tất | Hệ thống / Seller |
| `canceled` | Huỷ, **bắt buộc có lý do**; release tồn | Khách (trước `confirmed`) / Seller |

`payment_status` là trường riêng, độc lập với `status` của đơn. Đơn ở `shipped` chỉ thoát qua `delivered` hoặc `canceled`. Cửa hàng **tự giao** nên không có trạng thái giao thất bại — hệ quả trực tiếp của việc không thuê đơn vị vận chuyển.

**GĐ 3.7 Đơn — lịch sử trạng thái & huỷ có lý do** · 0,5 công

- Mọi chuyển trạng thái ghi vào subcollection `order_status_histories` (actor, thời gian, lý do)
- Huỷ đơn bắt buộc có `cancel_reason` + `canceled_by` — Rules chặn nếu thiếu
- Huỷ đơn đã trả tiền thì `payment_status = refunded` (xem GĐ 3.9)

**GĐ 3.8 Thanh toán COD** · 1 công

- Tiền thu tại điểm giao, **không đi qua hệ thống**
- Seller bấm "Đã giao & thu tiền" → ghi `cod_collected_amount` + `collected_by` + `collected_at` **trong cùng transaction** với bước `delivered`
- Rules bắt buộc có đủ ba trường `cod_collected_*` khi ghi COD
- Không có bước đối soát riêng vì tiền không đi qua hệ thống

**GĐ 3.9 Thanh toán VietQR + chống double-confirm** · 1,5 công

- Payload EMVCo dựng **client-side bằng Dart** (BIN / số tài khoản / tên lấy từ `settings/store`, amount, content = mã đơn) → render bằng `qr_flutter`
- Khách quét → chuyển khoản → bấm "Tôi đã chuyển" đặt cờ `customer_marked_paid_at`
- Seller **mở app ngân hàng đối soát** rồi xác nhận `paid` (ghi `payment_confirmed_by`) — **không có webhook ngân hàng**
- Đơn **không xác nhận trước khi `paid`** (trừ COD) — tránh đóng gói đơn chưa ra tiền
- **Chống double-confirm:** `payments` docID = orderId nên mỗi đơn chỉ có một bản ghi; xác nhận hai lần sẽ bị Rules chặn
- **Hoàn tiền (refund)** ở mức MVP chỉ ghi nhận `payment_status = refunded`, Seller chuyển khoản thủ công rồi set trạng thái
- Dashboard doanh thu tách riêng **COD / QR ngân hàng**

**Tiêu chí hoàn thành:** chạy thật 1 đơn COD + 1 đơn VietQR trên production · bấm "Đặt" hai lần chỉ sinh một đơn · không bao giờ bán quá `stock_available` · huỷ đơn trả đủ tồn về kho.

**Tổng GĐ3: 9 công** (01/10 – 31/10/2026 — 9 ngày cuối tuần). Đây là giai đoạn nặng nhất, cần giữ đúng thứ tự các tiểu mục vì GĐ 3.2 là tiền đề của 3.5.

---

### GĐ4 — Realtime + Chatbot RAG ⬜

**GĐ 4.1 Realtime — cơ chế listener** · 0,5 công

Realtime chạy qua **Firestore snapshot listeners** — không dùng dịch vụ WebSocket trả phí, không tự host. Tận dụng cơ chế **reconnect + snapshot resync** sẵn có của SDK, nên khi mạng chập chờn app tự đồng bộ lại mà không cần viết code retry.

**GĐ 4.2 Realtime — bốn luồng listener** · 1 công

| Luồng | Ai nghe |
|---|---|
| `orders/{id}` | khách đặt đơn (chủ sở hữu) |
| `orders` lọc theo `status` | seller / admin |
| `inventory` | công khai (số tồn storefront) |
| `chat_conversations/{id}/messages` | chủ hội thoại |

**GĐ 4.3 Realtime — quyền nghe theo chủ sở hữu + vai trò** · 0,5 công

- `inventory` là **public read** — tồn kho công khai, khách chưa đăng nhập vẫn nhận được
- Đơn / chat là **private theo owner + role** — Security Rules chặn listener của người lạ, không chỉ chặn đọc tay
- Kiểm thử chéo: đổi trạng thái đơn trên web thì màn hình seller cập nhật, và ngược lại

**GĐ 4.4 Chatbot — luồng RAG tổng thể** · 1 công

Chatbot tư vấn là **điểm nhấn của đồ án** (tên đề tài). Luồng xử lý một câu hỏi:

1. Câu hỏi → **embedding Gemini REST** (`text-embedding`)
2. Tìm **top-k** theo cosine similarity trong client
3. Dựng system prompt + ngữ cảnh catalog lấy từ kết quả tìm được
4. Gọi **Gemini chat REST** sinh câu trả lời
5. Ghi `chat_messages` kèm `sources`, `tokens_used`, `is_from_fallback`

**GĐ 4.5 Chatbot — embedding + cosine similarity ở client** · 1,5 công

- Embedding lưu thành mảng trong Firestore, **cosine tính ở tầng app** — thay cho `pgvector` vì Firestore không có kiểu vector
- Chỉ embedding catalog (tên / mô tả / thông số), không embedding lịch sử chat
- Phải lọc theo `stock_available > 0` để không trả lời về món đã hết hàng

**GĐ 4.6 Chatbot — system prompt, guardrail, nguồn** · 1 công

- **Cấm bịa** giá / thông số / tồn — mọi con số phải lấy từ ngữ cảnh đưa vào, không để LLM tự sinh
- Chatbot **chỉ tư vấn, không tạo đơn, không thanh toán**
- Trả kèm **nguồn sản phẩm** để người dùng đối chiếu được
- `tokens_used` ghi lại để theo dõi chi phí

**GĐ 4.7 Chatbot — fallback, rate limit, cap token** · 1 công

- **fallback rule-based** dựng sẵn — khi thiếu key hoặc API lỗi vẫn demo được, đây là điểm ăn điểm khi bảo vệ đồ án
- **cap token** cho cả request lẫn response
- **rate limit 20 tin nhắn/phút/người dùng**
- Baseline rule-based xây ở GĐ 4.4 trước khi bật RAG — nếu thiếu thời gian thì dừng ở đây vẫn có tính năng

**GĐ 4.8 Bảo mật `GEMINI_API_KEY`** · 0,5 công

- Truyền qua `--dart-define`, **không hardcode, không commit, không log**; CI dùng GitHub Actions secrets

**Cần nói rõ trong báo cáo — đây là giới hạn thật, không phải lựa chọn:** key **chắc chắn lộ trong bản build** (Web: bundle JS; Android: lấy được từ APK/DEX) vì không có tầng proxy nào. Giới hạn thiệt hại bằng khoá key giới hạn đúng Generative Language API + quota + cảnh báo ngân sách, dùng **key riêng cho demo để thu hồi được**. Bản production cần Cloud Functions làm proxy.

**Tiêu chí hoàn thành:** chatbot trả lời đúng giá / tồn lấy từ catalog, có trích nguồn · tắt `GEMINI_API_KEY` thì fallback rule-based vẫn trả lời được · đổi đơn trên một thiết bị thì thiết bị khác cập nhật realtime.

**Tổng GĐ4: 7 công** (01/11 – 30/11/2026 — 9 ngày cuối tuần, còn dư để san bù nếu GĐ3 trượt).

---

### GĐ5 — Dashboard + Kiểm thử + CI/CD + Giám sát vận hành ⬜

**GĐ 5.1 Dashboard & Audit UI** · 1,5 công

Thống kê doanh thu theo phương thức thanh toán (COD / QR) · sản phẩm bán chạy · tồn kho thấp · đơn đang xử lý. Đọc Firestore và tổng hợp tại client. Kèm màn hình xem `audit_logs`.

Dashboard là **công cụ chứng minh luận điểm ở GĐ 2.3** — đó là nơi lịch sử biến động tồn và thao tác nhạy cảm được Admin đối chiếu lại. Nếu thiếu thời gian thì giữ tối thiểu: doanh thu + sản phẩm bán chạy + tồn thấp.

**GĐ 5.2 Kiểm thử tự động** · 1 công

- `flutter test` — unit / widget test
- Emulator Suite cho Security Rules: state machine đơn · chống bán quá tồn · chống double-confirm thanh toán · RBAC · fallback chatbot

**GĐ 5.3 CI — GitHub Actions** · 1 công

Workflow `.github/workflows/cicd.yml`, chạy mỗi lần push hoặc đẩy tag:

1. setup Flutter + Node
2. `flutter analyze`
3. `flutter test`
4. `firebase emulators:exec` chạy phép thử Security Rules
5. build **Web release** + **APK release** (lưu artifact)

**GĐ 5.4 CD — Firebase deploy** · 0,5 công

`firebase deploy --only hosting` + `--only firestore:rules` + `--only firestore:indexes`. Không deploy Functions.

Deploy **luôn kèm rules và indexes** — thiếu hai cái này thì production chạy sai so với Emulator.

**GĐ 5.5 Giám sát vận hành — phương án dự phòng** · 1 công

- **Firebase Crashlytics** — lỗi runtime kèm stack trace, thiết bị, phiên bản
- **Firebase Performance Monitoring** — độ trễ `submitOrder`, truy vấn Firestore thiếu index

CI trả lời *"code còn đúng không"*, giám sát trả lời *"app có chạy được trên máy thật không"*. Đây cũng chính là phần "cảnh báo ngân sách" mà mục 7.4 đã nêu là cần — chuyển từ ghi trong báo cáo sang chạy thật.

Không thêm hạ tầng: cùng project `hddshop-bea07`, SDK cài ở client, **không cần Cloud Functions** nên không mâu thuẫn kiến trúc serverless ở §10.

Ràng buộc bắt buộc: **không log PII** (họ tên, số điện thoại, địa chỉ, mã đơn) vào exception hay breadcrumb — chỉ ghi `userId` đã băm và mã lỗi nghiệp vụ.

Điều kiện dễ sót: Crashlytics cần `google-services.json` cho Android, phải bổ sung cấu hình này chứ không chỉ thêm dòng `pubspec.yaml`; và chỉ bắt lỗi trên **bản release** (bản debug không gửi lên) nên phải build APK release, cài lên thiết bị thật rồi mới xác nhận được trên console.

> **Phương án dự phòng — làm sau phần lõi:** nếu GĐ3 kéo dài thì mục này bị cắt trước, giữ nguyên phần Dashboard + kiểm thử + CI/CD. Khi đó báo cáo ghi rõ: đã chọn Crashlytics, đã phân tích phạm vi giới hạn, chưa tích hợp do ưu tiên lõi nghiệp vụ.

**GĐ 5.6 Bàn giao — dữ liệu, tài khoản, kịch bản demo** · 1 công

- Chạy `seed_production.mjs` dựng lại dữ liệu từ đầu: `settings/store` + `delivery_zones` + 3 tài khoản demo + catalog + tồn kho
- 3 tài khoản demo dùng khi trình bày: `admin@demo.com` · `seller@demo.com` · `customer@demo.com`
- Dọn tài khoản demo cũ không còn dùng ở cả Firestore **và** Firebase Authentication (xoá doc Firestore không tự xoá user)
- Viết lại kịch bản demo theo đúng thứ đã chạy được, có mật khẩu để giáo viên tự đăng nhập

**Tiêu chí hoàn thành:** CI xanh · deploy được lên Hosting · dashboard ra đúng số so với Firestore · người khác chạy được `seed_production.mjs` để dựng lại dữ liệu mà không cần bạn.

**Tổng GĐ5: 6 công** (01/12 – 20/12/2026 — 6 ngày cuối tuần). Ưu tiên cắt theo thứ tự: 5.5 trước, rồi 5.4.

---

## 6. Mốc tiến độ

Kế hoạch chạy **song song với việc học**, dồn vào cuối tuần và các ngày rảnh trong tuần — **không chia theo ngày full-time**. Lịch trải dài **15 tuần** (21/09/2026 → 03/01/2027), tổng **27 công**, mỗi tuần có đúng 2 ngày cuối tuần.

### 6.1 Bảng theo tuần

| Tuần | Khoảng ngày | Cuối tuần | Công | Nội dung | Trạng thái |
|---|---|---|---|---|---|
| W1 | 21–27/09 | 2 | 2 | Chuẩn bị 24–25/09 · **GĐ 1.1–1.3** môi trường · Auth · RBAC | ✅ |
| W2 | 28/09–04/10 | 2 | 3 | **GĐ 2.1–2.7** data model · Rules · seed · catalog (T2–T4) | 🔄 |
| W3 | 05–11/10 | 2 | 2 | **GĐ 3.1–3.2** cấu trúc kho · transaction reserve/deduct/release | ⬜ |
| W4 | 12–18/10 | 2 | 2 | **GĐ 3.3–3.4** stock_movements · giỏ hàng + sổ địa chỉ | ⬜ |
| W5 | 19–25/10 | 2 | 2,5 | **GĐ 3.5–3.6** checkout + phí giao · máy trạng thái đơn | ⬜ |
| W6 | 26/10–01/11 | 2 | 2,5 | **GĐ 3.7–3.9** lịch sử đơn · COD · VietQR | ⬜ |
| W7 | 02–08/11 | 2 | 2 | **GĐ 4.1–4.3** listener · 4 luồng · quyền nghe theo role | ⬜ |
| W8 | 09–15/11 | 2 | 2 | **GĐ 4.4–4.5** luồng RAG · embedding + cosine similarity | ⬜ |
| W9 | 16–22/11 | 2 | 2 | **GĐ 4.6–4.7** guardrail · nguồn sản phẩm · fallback | ⬜ |
| W10 | 23–29/11 | 2 | 1 | **GĐ 4.8** bảo mật key · rà soát toàn GĐ4 | ⬜ |
| W11 | 30/11–06/12 | 2 | 2 | **GĐ 5.1–5.2** dashboard + audit · kiểm thử tự động | ⬜ |
| W12 | 07–13/12 | 2 | 2 | **GĐ 5.3–5.4** CI GitHub Actions · CD firebase deploy | ⬜ |
| W13 | 14–20/12 | 2 | 2 | **GĐ 5.5** giám sát *(dự phòng)* · **GĐ 5.6** bàn giao | ⬜ |
| W14 | 21–27/12 | 2 | — | **Buffer** — lỗi phát sinh, dự phòng trượt tiến độ | ⬜ |
| W15 | 28/12–03/01 | 2 | — | **Buffer** — review GVHD, chỉnh báo cáo | ⬜ |
| — | 04–07/01 | 0 | — | **Buffer** — kịch bản demo + nộp báo cáo | ⬜ |

**Hai tuần nặng nhất là W5 và W6 (2,5 công).** Vượt quá 2 ngày cuối tuần nên phải dùng thêm **một ngày rảnh trong tuần** — đúng như W2 đã làm được khi hoàn thành GĐ2 trong ba ngày T2–T4.

### 6.2 Bảng theo tháng

Bảng tuần ở trên cho thấy chi tiết từng tuần. Bảng dưới thu gọn theo tháng để xem nhanh cả kế hoạch:

| Tháng | Khoảng ngày | Công | Cuối tuần | Nội dung | Trạng thái |
|---|---|---|---|---|---|
| 09/2026 | 24–30/09 | 5 | 2 | Chuẩn bị tài liệu · **GĐ1** nền tảng + Auth · **GĐ2** data model + Rules + catalog | ✅ xong |
| 10/2026 | 01–31/10 | **9** | 9 | **GĐ3** kho transaction · giỏ hàng + checkout · máy trạng thái đơn · COD + VietQR | ⬜ |
| 11/2026 | 01–30/11 | 7 | 9 | **GĐ4** realtime 4 luồng · chatbot RAG + guardrail + fallback | ⬜ |
| 12/2026 | 01–20/12 | 6 | 6 | **GĐ5** dashboard + audit · kiểm thử · CI/CD · giám sát | ⬜ |
| Buffer | 21/12–07/01 | dự phòng | 4 | lỗi phát sinh · review GVHD · kịch bản demo · nộp báo cáo | ⬜ |
| | | **27** | **30** | | |

Ba giai đoạn lớn nằm trúng **mỗi tháng một cái**, nhìn một dòng là biết đang làm giai đoạn nào.

### 6.3 Công theo giai đoạn & sức chứa

| Giai đoạn | Tuần | Công | Cuối tuần khả dụng | Đệm | Trạng thái |
|---|---|---|---|---|---|
| Chuẩn bị | — | — | — | — | ✅ |
| GĐ1 | W1 | 2 | 2 | 0 | ✅ xong |
| GĐ2 | W2 | 3 | 2 cuối tuần + 3 ngày rảnh | **+2** | 🔄 đang làm |
| GĐ3 | W3–W6 | **9** | 8 | **−1** ⚠ | ⬜ chưa bắt đầu |
| GĐ4 | W7–W10 | 7 | 8 | **+1** | ⬜ chưa bắt đầu |
| GĐ5 | W11–W13 | 6 | 6 | 0 | ⬜ chưa bắt đầu |
| Buffer | W14–W15 | dự phòng | 4 | **+4** | ⬜ |
| | | **27** | **30** | **+3** | |

**Điểm cần nói thẳng:** GĐ3 **thiếu 1 công** so với cuối tuần của tháng 10 — đây là chỗ duy nhất trong kế hoạch không có đệm, và nó phải bù bằng ngày rảnh trong tuần. Nếu không bù được thì GĐ3 kéo sang tuần đầu tháng 11, còn GĐ4 vẫn đủ đệm (+1) để nhận phần trượt đó.

Toàn kế hoạch vẫn khớp: **27 công trên 30 buổi cuối tuần, dư 3**. Nhưng 4 buổi dư đó nằm hết ở cuối (W14–W15), nên **đệm thật sự chỉ là 2 tuần buffer cuối**, không phải đệm rải đều.

### 6.4 Điểm cắt nếu thiếu thời gian

Cắt theo thứ tự từ trên xuống — cắt dòng nào thì mất đúng cái đó, không mất ngẫu nhiên:

| Thứ tự | Bỏ | Vẫn còn lại đủ trình bày |
|---|---|---|
| 1 | GĐ 5.5 giám sát vận hành | Dashboard + kiểm thử + CI/CD — vẫn là DevOps hoàn chỉnh |
| 2 | GĐ 5.4 CD tự động | Deploy tay vẫn được, chỉ mất tính tự động hoá |
| 3 | Chatbot streaming | Chatbot trả lời nguyên khối (non-streaming) |
| 4 | Webhook ngân hàng | Seller xác nhận `paid` thủ công — đúng thiết kế MVP |
| 5 | GĐ 4.3 quyền nghe theo role | Chỉ cần giữ listener `inventory` là có realtime |

**Không bao giờ cắt** các mục thuộc lõi nghiệp vụ: **GĐ 3.2** (transaction chống oversell) · **GĐ 3.5** (idempotency tạo đơn) · **GĐ 2.3** (bất biến tồn trong Rules). Mất ba mục này thì hệ thống sai nghiệp vụ, không còn là vấn đề thời gian nữa.

**Thứ tự ưu tiên khi phải chọn:** Lõi (kho + đơn online) → Thanh toán → Chatbot → Giao hàng → Realtime → CI/CD

---

## 7. Rủi ro đã nhận diện

**7.1 Gói Spark miễn phí có giới hạn**
Không có Cloud Functions / Storage ở production → toàn bộ logic nghiệp vụ dồn vào client + Rules, không có tầng validate server ngoài Rules. Ảnh base64 giới hạn 1 MB/doc. Firestore quota miễn phí 50K read / 20K write mỗi ngày — đủ cho quy mô demo.

**7.2 Firestore khác SQL**
Không có JOIN, không có generated column, không có partial index → phải dùng transaction + docID deterministic. `stock_available` bắt buộc duy trì trong transaction phía client.

**7.3 Security Rules là tuyến bảo mật chính**
Rules sai là lộ dữ liệu. Đã đối tác phẳng bộ 144 phép thử trên Emulator. Xem giới hạn về mức Rules có thể kiểm ở GĐ 2.3.

**7.4 Gemini: rate limit, chi phí và lộ key**
Key chắc chắn lộ trong bản build vì không có tầng proxy. Giới hạn bằng khoá key giới hạn API + quota + cảnh báo ngân sách. Fallback rule-based dựng sẵn nên mất key vẫn demo được.

**7.5 Firestore composite index**
Listener phức tạp cần index. File `firestore.indexes.json` khai báo 10 composite index, khớp 100% với danh sách truy vấn trong đặc tả. Deploy kèm `firestore:indexes`.

**7.6 Không có tầng server để tin cậy**
Toàn bộ ràng buộc nghiệp vụ nằm ở Security Rules. Nâng cấp tương lai nếu chuyển gói Blaze: đưa validate về Cloud Functions, proxy LLM API, bỏ chỗ lộ key.

**7.7 JDK 21 bắt buộc + đường dẫn không dấu**
`firebase-tools` 15.x từ chối Java < 21, nên phải set `JAVA_HOME` trỏ JDK 21 trước khi chạy `firebase emulators`. Ngoài ra Firestore Emulator (Java) **không mở được đường dẫn có dấu tiếng Việt** — thư mục `đồ án` làm emulator crash với `FileNotFoundException`. Script `test/run-rules-test.ps1` tự tạo junction đường dẫn ASCII rồi mới chạy.

**7.8 Secret**
- `GEMINI_API_KEY` — truyền qua `--dart-define`, có trong `.gitignore`, không commit
- Service-account key của Firebase — đã có trong `.gitignore`, chưa từng được commit

Lưu ý: **không có cách nào "ẩn" một key đã lộ ra.** Nếu secret từng được commit lên repo công khai, copy ra máy khác, hoặc in ra log thì phải coi như đã lộ và thu hồi trên Firebase Console / Google AI Studio. Kết hợp với 7.4, bản build phát hành cũng cần được coi là có key.

---

## 8. Trạng thái hiện tại

Cập nhật 30/09/2026.

| Hạng mục | Trạng thái |
|---|---|
| Flutter toolchain | ✅ `flutter doctor` sạch (Android + Web) |
| Firebase project `hddshop-bea07` | ✅ Email/Password đã bật · `firebase_options.dart` đã sinh |
| Emulator Suite | ✅ chạy được với JDK 21 |
| `firestore.rules` | ✅ 18 entity · đã deploy lên `hddshop-bea07` · biên dịch sạch, không cảnh báo |
| `firestore.indexes.json` | ✅ 10 composite index · khớp 100% danh sách truy vấn · đã dọn 6 index chết |
| Kiểm thử Security Rules | ✅ **144/144 phép thử đạt** |
| Bộ kiểm thử + CI | ✅ trong repo `dhhshop`: `tests/firestore.rules.test.mjs` + `.github/workflows/cicd.yml` (5 job: Rules · Test · Build Web · Auto CD · Build APK) |
| Cloud Functions | ✅ `functions/src/index.ts` — `ping` (health check) + `seedDemoData` — **chỉ dùng Emulator, không deploy** |
| Script seed | ✅ `scripts/seed_production.mjs` (Admin SDK) |
| Authentication | ✅ đăng ký / đăng nhập / RouteGuard theo `role` |
| Catalog | ✅ CRUD danh mục + sản phẩm · ảnh base64 nén · validate + sanitize trước khi ghi |
| Storefront | ✅ lưới sản phẩm · chi tiết thông số · tìm kiếm · tồn kho realtime |
| RBAC | ⚠️ Rules + client đã chặt, nhưng **màn hình quản trị gán vai trò chưa có** — hiện phải đổi `role` bằng script |
| Prototype giao diện | ✅ `prototype/prototype.html` — 56 màn hình / 3 vai trò (khách 21 mobile + 21 web · seller 8 · admin 6, trong đó có màn chi phí AI & chatbot) · 3 bộ test tự động PASS |
| Kho transaction | ⬜ GĐ3 |
| Giỏ hàng + Checkout | ⬜ GĐ3 |
| Đơn + giao hàng | ⬜ GĐ3 |
| Thanh toán VietQR | ⬜ GĐ3 |
| Realtime 4 luồng | ⬜ GĐ4 |
| Chatbot RAG | ⬜ GĐ4 |
| Dashboard + audit UI | ⬜ GĐ5 |
| Deploy Hosting | ⬜ GĐ5 |
| Crashlytics + Performance Monitoring | ⬜ GĐ5 *(phương án dự phòng)* |

### Điểm cần chú ý

- **Màn hình quản trị gán vai trò chưa làm.** Đặc tả yêu cầu admin đổi `seller` / `admin` **qua UI quản trị** và ghi `audit_logs`. Hiện cả hai đều bằng 0 dòng trong client — vai trò chỉ đổi được bằng script ngoài app. Đây là khoản trống của GĐ2, dự kiến xử lý ở đầu GĐ3.
- **Rules thiếu kiểm `role` khi admin sửa hồ sơ.** Nhánh `allow update: if isAdmin()` chỉ kiểm quyền, không kiểm giá trị `role` có hợp lệ không. Admin gõ một giá trị sai là khoá vĩnh viễn tài khoản đó mà Rules không báo lỗi. Cần bổ sung validate + phép thử.
- **Docx đề cương** (`DCDATN_…docx`) — đã cập nhật 30/09/2026: bỏ Cloud Functions (trái với quyết định gói Spark, logic chạy client + Security Rules), đổi OpenAI sang Gemini, tên đề tài thống nhất với đặc tả. Có bản sao lưu `DCDATN_…_backup.docx`.
