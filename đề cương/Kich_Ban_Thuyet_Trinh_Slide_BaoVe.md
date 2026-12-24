# Kịch bản thuyết trình ngắn gọn — DHHShop (19 Slide)

> **Mục đích:** Đọc nhanh, nhớ ý chính, nói tự nhiên trong **10–12 phút** (không cần học thuộc).

---

## Slide 01 — Trang bìa (~20s)
- Chào Hội đồng: **Đặng Huy Hoàng** (`2251162014`), ngành **Hệ thống thông tin**, ĐH Thủy Lợi — GVHD: **TS. Đỗ Oanh Cường**.
- Đề tài: **DHHShop** — ứng dụng bán đồ điện tử đa nền tảng (Flutter) tích hợp Chatbot AI.
- Đang chạy thật cả **Web** (`https://hddshop-bea07.web.app`) và **Android APK** từ **1 mã nguồn duy nhất**.

## Slide 02 — Nội dung trình bày (~15s)
- Gồm **6 phần**: Tổng quan → Công nghệ → Kiến trúc → Phân tích & Thiết kế → Demo 7 bước & CI/CD → Kiểm thử & Kết luận.

## Slide 03 — 1. Tổng quan đề tài (~35s)
Nêu 4 bài toán bán lẻ điện tử và cách DHHShop giải quyết:
- **Nhiều cấu hình, cần tư vấn 24/7** → Chatbot **Gemini + RAG lọc kho thật `0 ms`** + Thu cũ Đổi mới 3 bước (`24` mẫu máy).
- **Đặt trùng gây âm kho** → **Tồn kho 2 tầng** + **`WriteBatch`** (chống tạo 2 đơn khi mạng lag).
- **Soát chuyển khoản & VAT thủ công** → **VietQR EMVCo + SePay** tự đối soát `4` kịch bản + lưu VAT theo đơn.
- **Tách rời Web/Mobile & server phức tạp** → **1 mã nguồn Flutter** + **Firebase BaaS** + **2 Cloudflare Workers & 1 Node.js Proxy (`sepay_proxy.mjs`)**.

## Slide 04 — 2. Công nghệ sử dụng (~30s)
Chỉ theo 4 cột logo trên slide:
- **Frontend:** Flutter, Dart, Riverpod 3, GoRouter (chạy chung Web & Android).
- **Backend & CSDL:** Firebase Auth, Cloud Firestore (realtime), Hosting + `firestore.rules`, **2 Cloudflare Workers & 1 Node.js Proxy (`sepay_proxy.mjs`)** (ẩn khóa API, vượt CORS, gửi mail tiếng Việt).
- **AI & Thanh toán:** Google Gemini AI, VietQR EMVCo + SePay.
- **DevSecOps:** GitHub Actions, SonarCloud, OWASP ZAP.
- *(Số liệu dự phòng nếu thầy hỏi)*: `158` tệp Dart (`< 1.000` dòng/tệp, `0` lỗi analyze), Flutter `3.47.5`, `firestore.rules` `703` dòng (`25` khối `match`), `2` Cloudflare Workers (`dhhshop-gemini-proxy`, `dhhshop-auth-reset` — cold start ~`0 ms`) và `1` Node.js Proxy (`sepay_proxy.mjs`).

## Slide 05 — 3. Kiến trúc hệ thống (~30s)
Chỉ từ trên xuống dưới trên sơ đồ:
- **Client Flutter** (Web & Android) kết nối trực tiếp **Firebase BaaS** (Auth + Firestore đồng bộ realtime qua `onSnapshot`), mọi lệnh ghi đều qua chốt `firestore.rules`.
- Các tác vụ cần ẩn API Key hoặc vượt CORS đi qua **2 Cloudflare Workers hoặc Node.js Proxy (`sepay_proxy.mjs`)** rồi mới gọi Gemini / SePay / gửi mail.
- **GitHub Actions** tự động kiểm thử rồi mới đẩy lên Firebase Hosting và đóng gói APK.

## Slide 06 — 4. Phân tích & Thiết kế 1/3 — Use Case (~30s)
- **Phân quyền 2 lớp** (`RouteGuardPolicy` ở client + `firestore.rules` ở server) cho **3 vai trò tài khoản + Guest**:
  - **Guest:** xem hàng, thu cũ, hỏi AI.
  - **Customer:** giỏ hàng, VietQR, đổi trả `7` ngày, đánh giá.
  - **Seller:** xử lý đơn `6` bước, kho `2` tầng.
  - **Admin:** KPI, User 360°, Break-Glass, `audit_logs`.
- **Quy mô:** `26` Use Case · `16` NFR (ISO/IEC 25010:2023) · `33` route (`6` Seller, `10` Admin, `15` route tải lười).

## Slide 07 — 4. Phân tích & Thiết kế 2/3 — Lược đồ CSDL (~30s)
- **21 collections & 10 Composite Index** trên Cloud Firestore.
- **Bên trái:** Tài khoản & Đơn hàng (`users`, `carts`, `orders` + `items`/`history`, `payments`, `vouchers`, `audit_logs`).
- **Bên phải:** Danh mục & Kho (`categories`, `products`, `inventory`, `stock_movements`).
- **Điểm hay:** Tách riêng `inventory` khỏi `products` để danh sách sản phẩm nhẹ (cache nhanh), còn tồn kho được khóa công thức chặt trong `firestore.rules`.

## Slide 08 — 4. Phân tích & Thiết kế 3/3 — RAG & Tồn kho 2 tầng (~55s)
- **Chatbot AI RAG `0 ms`:**
  - Lọc giá, danh mục, tồn kho thật ngay trên **cache client (`0 ms`)** → ghép rào `System Prompt` → gọi Gemini (không bịa máy, không sai giá).
  - **Failover 4 model** (`gemini-3.8-flash` → `3.5-flash-lite` → `flash-latest` → `3.1-flash-lite`) → mất mạng/lỗi 429 vẫn tự chuyển về **Local RAG Fallback**.
  - Lọc đầu ra bằng `sanitizeMarkdown`, gắn tối đa `10` thẻ sản phẩm bấm mua ngay.
- **Tồn kho 2 tầng** (chỉ thẳng công thức dưới sơ đồ):
  - `stock_on_hand`: hàng thật trong kho.
  - `stock_reserved`: hàng đang khóa tạm cho đơn đã duyệt.
  - `stock_available = stock_on_hand - stock_reserved`: số khách được phép mua.
  - 3 bước: **`reserve`** (duyệt đơn: `+reserved`) · **`release`** (hủy đơn: `-reserved`) · **`commit`** (giao xong: `-on_hand` & `-reserved`).
- **Firestore Rules:** `validStock()` chặn âm kho, khóa Seller chỉnh kho `|Δ| <= 200`, bảo vệ Super Admin gốc, `audit_logs` chỉ cho thêm mới (cấm sửa/xóa).

> **Chú ý nhịp thời gian (tổng 10–12 phút):** Slides 1–8 (`~4 phút`) → **Lướt nhanh Slides 9–15 (`~1,5 phút`, giữ ảnh dự phòng nếu mất mạng)** → Slides 16–19 (`~2 phút`) → **Demo Live trực tiếp Web/APK (`~3 phút`)**.

## Slide 09 — Demo 1/7: Đăng nhập & 5 hạng VIP (~12s — lướt nhanh)
- **Câu đinh:** Web & Mobile dùng chung giao diện; mật khẩu băm trên **Firebase Auth**, quên mật khẩu gửi mail tiếng Việt qua Worker `dhhshop-auth-reset`, tích hợp **5 hạng VIP** (`0%` → `-3%` + freeship).
- *(Dự phòng nếu thầy hỏi)*: `63` tỉnh thành (`706` quận/huyện), rate-limit `3` lần/email, chặn Open-Redirect. Hạng: Khách mới (`0đ`), Thành viên (`-0,5%`), Bạc (`5tr: -1%`), Vàng (`20tr: -2%`), VIP Kim Cương (`50tr: -3%`, tối đa `1tr`).

## Slide 10 — Demo 2/7: Trang chủ & Bộ lọc (~10s — lướt nhanh)
- **Câu đinh:** Tự co giãn **3 màn hình** (Desktop `>= 900px`, Tablet, Mobile `< 600px`); thanh lọc ngang tự thu thành **Drawer trượt** trên Mobile, tìm kiếm tiếng Việt không dấu (`normalizeSearch`).

## Slide 11 — Demo 3/7: Chi tiết sản phẩm & Thu cũ 3 bước (~12s — lướt nhanh)
- **Câu đinh:** Đổi biến thể đổi giá/tồn ngay; **chỉ hộp thoại Thu cũ Đổi mới 3 bước** (`24` mẫu máy — iPhone 14 Pro Max loại A báo **`18.000.000đ`** + trợ giá tối đa **`2,5 triệu`**); **Mua ngay** tách riêng không mất giỏ.

## Slide 12 — Demo 4/7: Trợ lý AI Chatbot RAG (~15s — lướt nhanh)
- **Câu đinh:** Web khung chat nổi, Mobile toàn màn hình `/#/chat` — khách hỏi *"tầm 25 triệu laptop gaming"* → lọc kho thật `0 ms`, trả kèm thẻ **Acer Nitro V15 / HP Victus 16** bấm *Xem chi tiết* / *Thêm giỏ* ngay.

## Slide 13 — Demo 5/7: Giỏ hàng, Checkout & VietQR (~15s — lướt nhanh)
- **Câu đinh:** `5` mức phí giao hàng (`0₫–35.000₫`) + **VAT** + **`WriteBatch`** (sinh sẵn `orderId` chống đơn trùng); **VietQR EMVCo** (`15` phút) + **SePay polling `4s`** tự đối soát `4` kịch bản (chưa trả / thiếu tự bù / đủ / dư sinh mã `TRC-DHH*`).

## Slide 14 — Demo 6/7: Seller Hub & Tồn kho 2 tầng (~15s — lướt nhanh)
- **Câu đinh (chỉ thẳng dòng `ASUS ROG Phone 7`):** `on_hand = 1`, `reserved = 1` → `available = 0` (**Hết hàng**); đơn `6` bước đồng bộ realtime Web ↔ Mobile + **Maker-Checker** (`|Δ| <= 200`).
- *(Dự phòng nếu demo mất mạng)*: Kho `10` → duyệt `1` (`reserved: 1, available: 9, on_hand: 10`) → hủy (`reserved: 0, available: 10`) → giao xong (`on_hand: 9, reserved: 0`, phiếu `sale_online`).

## Slide 15 — Demo 7/7: Admin Center & Break-Glass (~12s — lướt nhanh)
- **Câu đinh:** `10` tuyến quản trị (KPI, biểu đồ **Token AI/ngày**, User 360° khóa Sub-admin hạ quyền Super Admin gốc); **Break-Glass** bắt buộc nhập lý do và ghi chung `WriteBatch` vào **`audit_logs` bất biến**.

## Slide 16 — 5. DevSecOps & CI/CD (~35s)
- **3 workflow** (`cicd.yml`, `sonar.yml`, `zap.yml`), secrets cô lập trong `environment: env`.
- Đẩy Git Tag (`stag_*` / `prod_*`) → Stage 1 chạy song song (`rules` 54 ca, `test` 371 ca + analyze, `build` Web) → qua cổng `needs` mới đẩy Stage 2 (**Firebase Hosting + Android APK `--split-per-abi`**).
- **Thực tế GitHub:** `145` commits (`11` tuần, `31` ngày có hoạt động commit), `46` Git Tags (`35 stag_*`, `11 prod_*`).
- **Bằng chứng chặn lỗi:** tag `stag_02_12_2026_v03` bắt được lỗi hồi quy và tự dừng pipeline ở `1m58s`.

## Slide 17 — 6. Kiểm thử & Đánh giá (~45s)
- **Test tự động:** **`425 / 425 PASS` (`100%`)** trên `40` bộ (`39` bộ Dart `371` ca + `1` bộ Rules Emulator `54` ca).
- **SonarCloud (`#14` trên slide):** Quality Gate **`PASSED`**, phủ **`57,62%`** (`142` tệp). Lớp `lib/repositories` (`7,8%`) gọi thẳng SDK Firestore nên đã kiểm chứng bù bằng `54` ca Rules + `5` E2E.
- **OWASP ZAP:** Quét trực tiếp bản Production → **`0` High, `0` FAIL** (`8` Medium do CanvasKit WASM).
- **Chịu tải `50 VU` (Production):** `100%` thành công (`4.451/4.451` req, `0` timeout/5xx) trên đủ 3 lớp: `/main.dart.js` (`4,1 MB`, `p50 = 1,55 s`), `Firestore products` (`pageSize=20`, `808 KB`, `p50 = 1,22 s`), `Firestore inventory` (`14 KB`, `p50 = 94,2 ms`, `p95 = 252,9 ms`, `333,2 req/s`), `Worker /health` (`p50 = 68,4 ms`, `482,1 req/s`). *(Nhớ nhanh nếu thầy hỏi `p50`/`p95`: `p50` là trung vị 50% lượt nhanh nhất; `p95` là ngưỡng 95% lượt hoàn tất.)*
- **Bổ trợ:** Truy vết `100%` (`26` UC & `16` NFR) · AI Benchmark `18/18` · E2E `21/21` bước · Lighthouse: Access `100`, SEO `91`, Best Practices `81` (Performance `63` do giải nén CanvasKit lần đầu `TBT 950 ms`).

## Slide 18 — 6. Kết luận & Hướng phát triển (~30s)
- **Đạt được:** 1 mã nguồn Flutter (Web + Android), đủ 26 UC / 16 NFR & tồn kho 2 tầng, tích hợp VietQR/SePay & AI RAG `0 ms`, kiểm chứng 425 test / Sonar / ZAP / 50 VU.
- **Hướng mở rộng:** Đưa tính tổng đơn & Webhook SePay lên Cloud Functions + Secret Manager · Chuyển ảnh Base64 (`1 MiB`) lên Cloud Storage + CDN và kho theo từng SKU con · Nối GHN/GHTK & Payout API hoàn tiền tự động · **Vector Database** cho RAG & thử nghiệm **Skwasm** tối ưu Lighthouse.

## Slide 19 — Cảm ơn (~15s)
- Cảm ơn quý Thầy Cô trong Hội đồng đã lắng nghe.
- Sẵn sàng mở `https://hddshop-bea07.web.app` Demo trực tiếp và trả lời câu hỏi.

---

## Kịch bản Demo Live nhanh (~3 phút nếu Hội đồng yêu cầu)
Mở sẵn 2 cửa sổ trình duyệt tại `https://hddshop-bea07.web.app` (1 bên Customer, 1 bên Seller/Admin):
1. **Phút 1 (Khách + AI):** Gõ tìm không dấu (`laptop`) → Mở Chatbot gõ `tư vấn laptop gaming tầm 25 triệu` → bấm `Xem chi tiết` trên thẻ AI → mở nhanh hộp thoại `Thu cũ đổi mới` chọn Loại A rồi đóng.
2. **Phút 2 (Đặt hàng + QR):** Bấm `Mua ngay` 1 máy có số tồn rõ → chọn tỉnh thấy đổi phí ship, bật thử VAT → chọn `VietQR` đặt hàng → hiện mã QR động `DHH*` đếm ngược `15` phút (nhắc trạng thái `pending` chưa khóa kho).
3. **Phút 3 (Seller + Admin):** Sang tab `/#/seller/orders` thấy đơn tự hiện realtime → sang `/#/seller/inventory` chỉ 3 cột `on_hand / reserved / available` (duyệt 1 đơn COD thấy `reserved +1`, `available -1`, `on_hand` giữ nguyên) → lướt `/#/admin/dashboard` và `/#/admin/audit-logs`.

---

## Ôn nhanh 9 câu hay bị hỏi ngắt ngang

1. **Mật khẩu lưu ở đâu?** → Lưu riêng trên **Firebase Auth** (băm `scrypt` + muối riêng), không lưu trong Firestore `users`.
2. **Tồn kho 2 tầng khác gì lưu 1 cột `stock`?** → Tách `on_hand` (kho thật) và `reserved` (giữ chỗ khi duyệt) nên tránh âm kho và hủy đơn không lệch sổ kho; khóa toán học bằng `validStock()` trong Rules.
3. **Bấm Đặt hàng 2 lần khi mạng lag có ra 2 đơn không?** → Không, vì sinh sẵn `orderId` cố định (`newOrderId()`) + ghi bằng `1` `WriteBatch`, đơn `pending` chưa trừ kho ngay.
4. **Chuyển khoản thiếu/dư tiền qua VietQR thì sao?** → SePay cộng dồn giao dịch khớp `DHH*`: thiếu thì tự sinh QR bù phần thiếu; dư thì vẫn xác nhận đơn và sinh mã hoàn tiền `TRC-DHH*`.
5. **Gemini API lỗi 429/503 hoặc mất mạng thì sao?** → Failover qua `4` model dự phòng rồi rơi về **Local RAG Fallback** từ cache (đã test trong `18/18` ca Benchmark).
6. **Chặn Sub-admin khóa Super Admin gốc hay xóa log bằng cách nào?** → Rules dùng `isCallerRootAdmin()` chặn khóa gốc; `audit_logs` đặt `allow update, delete: if false`.
7. **Vì sao Sonar `lib/repositories` chỉ 7,8%?** → Gọi trực tiếp SDK Firestore, đã kiểm chứng thực tế bằng `54` ca Rules Emulator + `5` kịch bản E2E.
8. **Vì sao Lighthouse Performance 63 dù Access 100, SEO 91?** → Lần tải đầu CanvasKit giải nén WASM (`TBT 950 ms`, nhưng `FCP 0,7 s`, `CLS 0`). Các lần sau đọc từ cache 1 năm; hướng tới chuyển sang `Skwasm`.
9. **`50 VU` nghĩa là gì?** → `50` người dùng ảo (Virtual Users) gửi yêu cầu **đồng thời liên tục** lên đủ 3 lớp Production (`Hosting`, `Firestore products & inventory`, `Cloudflare Worker`), đạt `100%` (`4.451/4.451` req, `0` timeout/5xx): `inventory` `p50 = 94,2 ms` (`333,2 req/s`), `Worker /health` `68,4 ms` (`482,1 req/s`), `products` (`808 KB` ảnh Base64) `1,22 s` (`35,7 req/s`).

---

## Bảng so sánh nhanh: `WriteBatch` vs `Transaction` (Firestore)

- **`WriteBatch`** = ghi gom nguyên tử ("được cả hoặc hủy cả"): đặt hàng gom 4 lệnh (`orders`, `items`, `history`, xóa giỏ) `commit()` 1 lần; chỉnh kho/Break-Glass gom chung với `stock_movements`/`audit_logs`.

| Tiêu chí | `WriteBatch` (DHHShop đang dùng) | `Transaction` (Đọc rồi mới ghi) |
| :--- | :--- | :--- |
| **Bản chất** | Gom nhiều lệnh **ghi/sửa/xóa** (`set`, `update`, `delete`) gửi 1 lần. | Phải **đọc** dữ liệu mới nhất trước, tính toán rồi mới **ghi**. |
| **Nguyên tử** | Có (cùng thành công hoặc cùng hủy). | Có (cùng thành công hoặc cùng hủy). |
| **Khi có 2 người ghi cùng lúc** | Ghi theo gói, server kiểm soát điều kiện hợp lệ bằng `firestore.rules`. | Khóa lạc quan: dữ liệu vừa đổi thì tự chạy lại hàm. |
| **Mất mạng tạm thời (Offline)** | Có xếp hàng cục bộ, có mạng tự đồng bộ. | Bắt buộc có mạng trực tuyến, mất mạng báo lỗi ngay. |
| **Khi nào dùng** | Đặt hàng mới (`newOrderId()`), sửa kho + log, Break-Glass + audit log. | Đếm/tranh chấp cực cao trong cùng 1 giây (như tranh suất flash sale). |

- **Trả lời ngắn nếu hỏi "Sao đặt hàng dùng `WriteBatch` không dùng `Transaction`?":** Đặt hàng chỉ tạo đơn mới và xóa giỏ cá nhân, chưa trừ bảng `inventory` trực tiếp nên chỉ cần ghi đồng loạt không thiếu bảng và chống trùng bằng `orderId` sinh sẵn — dùng `WriteBatch` gọn và nhanh hơn; chống âm kho đã khóa ở bước Seller + `firestore.rules`.
