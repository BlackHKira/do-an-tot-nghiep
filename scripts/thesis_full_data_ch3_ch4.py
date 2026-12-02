# -*- coding: utf-8 -*-
"""Nội dung Chương 3, Chương 4, Kết luận và Tài liệu tham khảo cho Báo cáo ĐATN Full Hệ thống."""


def append_ch3_ch4_and_conclusion(doc, helpers):
    add_p = helpers["add_p"]
    add_bullet = helpers["add_bullet"]
    add_chapter = helpers["add_chapter"]
    add_h2 = helpers["add_h2"]
    add_h3 = helpers["add_h3"]
    add_figure_placeholder = helpers["add_figure_placeholder"]
    add_styled_table = helpers["add_styled_table"]

    # =========================================================================
    # CHƯƠNG 3
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 3: XÂY DỰNG VÀ TRIỂN KHAI HỆ THỐNG CHI TIẾT")

    add_h2(doc, "3.1. Kiến trúc Tổ chức Mã nguồn (154 tệp Dart < 1.000 dòng) và Tối ưu Tải Web")
    add_p(
        doc,
        "Mã nguồn gồm 154 tệp Dart tổ chức theo mô hình Feature-first và Repository (lib/core/, lib/models/, lib/repositories/, lib/features/). Toàn bộ 22 màn hình và repository lớn đã được tách bằng cơ chế Dart part / part of (giữ nguyên public API, route và ValueKey kiểm thử) để 100% tệp trong thư mục lib/ đều dưới 1.000 dòng. Để tối ưu tải Web, hệ thống dùng DeferredRouteLoader tách cụm màn Seller/Admin, Branded Instant Splash (< 100ms), tắt PWA offline-first (--pwa-strategy=none) kết hợp header chống cache và bộ security header (CSP kèm frame-ancestors/form-action/base-uri, HSTS, X-Frame-Options, X-Content-Type-Options, Referrer-Policy, Permissions-Policy, CORP, COOP) trong firebase.json.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 3.1: Thống kê tổ chức 154 tệp mã nguồn Dart theo phân hệ",
        ["Thư mục / Phân hệ", "Số tệp Dart", "Vai trò kỹ thuật chính"],
        [
            ["lib/core/", "21", "Theme tokens, GoRouter, RouteGuardPolicy, Formatters, VietQR, SepayService, VnLocations (63 tỉnh), Widgets dùng chung"],
            ["lib/models/", "16", "Mô hình dữ liệu ánh xạ Firestore (Product, Order, InventoryStock, StoreSettings, ChatbotSettings, VoucherSettings...)"],
            ["lib/repositories/", "7", "Tầng giao tiếp Firestore (Auth, Catalog, Cart, Order, Seller, Admin + admin_repository_ops.dart)"],
            ["lib/features/ (auth, catalog, info, chat)", "35", "Đăng nhập/đăng ký, Trang chủ, Danh mục, Chi tiết SP, Thu cũ 3 bước, Trang thông tin, AI Chatbot RAG"],
            ["lib/features/ (account, cart, orders, shell)", "35", "Hồ sơ VIP, Sổ địa chỉ, Giỏ hàng, ShopVoucherPickerCard, Checkout, VietQR, Theo dõi/Trả hàng, Web/Mobile Shell"],
            ["lib/features/ (seller, admin)", "40", "Seller Hub (4 màn tách part) và Admin Control Center (10 màn tách part, Break-Glass, Audit Logs)"],
            ["Tổng cộng toàn lib/", "154", "0 tệp >= 1.000 dòng (100% đạt chuẩn bảo trì, dart analyze 0 lỗi)"],
        ],
        col_widths_cm=[4.5, 2.2, 9.3],
        font_pt=10.5,
    )

    add_h2(doc, "3.2. Phân hệ Xác thực, Tài khoản, Sổ địa chỉ 63 Tỉnh/TP và Hạng VIP")
    add_p(
        doc,
        "AuthService quản lý đăng nhập, đăng ký và đặt lại mật khẩu qua oobCode. Bộ dữ liệu lib/core/vn_locations.dart lưu đầy đủ 63 Tỉnh/Thành phố và 706 Quận/Huyện Việt Nam dạng cascading (lọc không dấu theo từ khóa, tự xóa quận cũ khi đổi tỉnh, gắn nhãn Nội thành/Ngoại thành). Hạng thành viên CustomerTier tự động tính từ tổng chi tiêu hợp lệ (loại trừ đơn đã hủy hoặc đã hoàn tiền) theo 4 cấp.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 3.2: Chính sách ngưỡng chi tiêu và quyền lợi 4 Hạng thành viên VIP",
        ["Hạng thành viên", "Ngưỡng chi tiêu tích lũy", "Chiết khấu tự động", "Quyền lợi miễn phí vận chuyển"],
        [
            ["Thành viên (Member)", "< 5.000.000₫", "0%", "Theo bảng phí 4 tầng"],
            ["Bạc (Silver)", ">= 5.000.000₫", "2%", "Miễn phí đơn >= 1.000.000₫"],
            ["Vàng (Gold)", ">= 20.000.000₫", "5%", "Miễn phí đơn >= 500.000₫"],
            ["Kim Cương (Diamond)", ">= 50.000.000₫", "8%", "Miễn phí giao hàng mọi đơn"],
        ],
        col_widths_cm=[3.8, 3.8, 3.4, 5.0],
        font_pt=11,
    )

    add_h2(doc, "3.3. Phân hệ Catalog, Tìm kiếm Tiếng Việt và Định giá Thu cũ Đổi mới 3 Bước")
    add_p(
        doc,
        "Hàm normalizeSearch chuyển chuỗi tiếng Việt có dấu sang dạng chuẩn không dấu để tìm kiếm chính xác cả tên sản phẩm, mã SKU và từ khóa danh mục. Trên trang chi tiết sản phẩm (ProductDetailScreen), khách có thể chọn nhóm biến thể (Màu sắc, RAM, SSD) làm cập nhật giá và ảnh tức thì, xem bảng so sánh thông số cùng phân khúc và mở hộp thoại Thu cũ Đổi mới 3 bước (trade_in_estimator.dart) gồm 24 mẫu thiết bị với mức trợ giá lên đời tối đa 2.500.000₫, lưu phiếu trực tiếp vào tradeInProvider.",
        first_line_cm=0.8,
    )

    add_h2(doc, "3.4. Giỏ hàng Realtime, Thẻ Voucher Dùng Chung và Quy trình Checkout")
    add_p(
        doc,
        "Mỗi dòng trong giỏ hàng được định danh bằng khóa tổ hợp cartKey (productId::opt1=val1&opt2=val2) giúp phân biệt từng biến thể của cùng một sản phẩm cha và gom nhóm hiển thị trong CartProductGroup với checkbox đồng bộ 2 chiều (cartSelectionProvider). Khi bấm Mua ngay trên trang sản phẩm, hệ thống lưu riêng vào buyNowItemProvider (/checkout?mode=buy_now, clearFromCart: false) để không gộp hoặc làm mất các món đang giữ trong giỏ.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Để đảm bảo trải nghiệm nhất quán, thẻ chọn và nhập mã khuyến mãi được tách thành widget dùng chung ShopVoucherPickerCard (lib/features/cart/voucher_picker_card.dart) hiển thị ở cả Giỏ hàng lẫn màn Thanh toán (CheckoutScreen). Nhờ đó, khách đi thẳng từ nút Mua ngay vẫn chọn, nhập hoặc bỏ chọn Voucher và được kiểm tra giới hạn 1 lần/tài khoản (usedVoucherCodesProvider). Ở bước đặt hàng, DeliveryZone.matchAddress áp phí ship 4 tầng (0₫ nội thành Hà Nội/TP.HCM/Đà Nẵng; 15.000₫ ngoại thành; 20.000–25.000₫ đô thị loại I/vệ tinh; 35.000₫ liên tỉnh), kiểm tra form VAT và chạy WriteBatch với orderId tạo sẵn làm khóa chống lặp đơn.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.1: Giao diện Storefront, Thu cũ 3 bước, Giỏ hàng và Checkout chọn Voucher (Web & Mobile)")

    add_h2(doc, "3.5. Cổng Thanh toán VietQR EMVCo và Dịch vụ Đối soát SePay 4 Kịch bản")
    add_p(
        doc,
        "QrPaymentScreen dựng chuỗi EMVCo động theo cấu hình ngân hàng và đếm ngược cửa sổ thanh toán 15 phút (vietQrDeadline). Timer định kỳ 4 giây gọi SepayService.verifyOrderPayment để kiểm tra giao dịch qua proxy scripts/sepay_proxy.mjs hoặc collection settings/sepay_feed (đã lọc chỉ lấy giao dịch chứa mã đơn DHH* và che số tài khoản/số tham chiếu). Hàm SepayService.evaluateTransactions xử lý 4 kịch bản: chưa có giao dịch (unpaid, chặn bấm xác nhận giả), chuyển thiếu (underpaid, cộng dồn và tạo lại QR phần tiền còn thiếu), chuyển đủ (paid, tự chuyển sang /order-success) và chuyển dư (overpaid, báo số tiền thừa cần hoàn kèm mã tra cứu TRC-DHH...). Nếu quá 15 phút mà cổng SePay đang gián đoạn (!apiReachable), hệ thống giữ đơn để tránh hủy oan.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.2: Giao diện cổng thanh toán VietQR EMVCo và đối soát SePay trên Web & Mobile")

    add_h2(doc, "3.6. Phân hệ Người bán (Seller Module) và Kiểm soát Tồn kho 2 Tầng")
    add_p(
        doc,
        "Phân hệ Seller gồm 4 màn hình chính phục vụ vận hành hàng ngày. Ở màn Quản lý sản phẩm, nhân viên thêm sửa biến thể, import CSV và nén ảnh Base64 dưới 700KB (kèm bộ nhớ đệm LRU khi hiển thị). Ở màn Tồn kho, mọi phiếu nhập hoặc điều chỉnh đều bắt buộc nhập lý do; các điều chỉnh có |Δ| >= 20 hoặc làm giảm tồn sẽ tự gắn cờ Maker-Checker (requires_admin_review). Với Đơn hàng, Seller kiểm tra tồn kho tầng 2 (validateReservableStock) trước khi duyệt confirmed, xuất kho khi giao delivered và xử lý hoàn tiền trả hàng trong hạn 7 ngày. Phần Doanh thu tổng hợp số liệu thực thu theo ngày và cho phép xuất file CSV.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.3: Giao diện Quản lý đơn hàng và Quản lý tồn kho 2 tầng của Seller")

    add_h2(doc, "3.7. Phân hệ Quản trị Hệ thống (Admin Module), Break-Glass và Audit Logs")
    add_p(
        doc,
        "Phân hệ Admin gồm 10 màn hình chia thành ba nhóm công việc: theo dõi vận hành (Dashboard KPI, System Overview, Audit Logs ghi Diff Payload bất biến), quản lý dữ liệu nghiệp vụ (Người dùng kèm hồ sơ Customer 360°, Danh mục, Chi nhánh, Hóa đơn VAT điện tử, Nội dung và Tuyển dụng) và cấu hình hệ thống 6 khối. Trong đó, các khóa bí mật được tách riêng vào secrets/integrations, đi kèm công cụ Break-Glass (DEFCON-1) để xử lý các ca sự cố khẩn cấp như sửa giá định dạng hàng nghìn, điều chỉnh tồn kho không giới hạn trần Seller hoặc ép chuyển trạng thái đơn.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.4: Giao diện Admin Dashboard, Customer 360°, Break-Glass và Audit Logs")

    add_h2(doc, "3.8. Trợ lý AI Chatbot Tư vấn Khách hàng (RagKnowledgeService & GeminiChatService)")
    add_p(
        doc,
        "RagKnowledgeService trích xuất ngữ cảnh gồm chính sách cửa hàng và tối đa 100 sản phẩm còn hàng từ cache với chi phí 0ms, ưu tiên lọc theo trần ngân sách (regex) và chấm điểm từ khóa tiếng Việt không dấu. GeminiChatService dùng chuỗi Multi-Model Failover (gemini-2.5-flash -> gemini-2.5-flash-lite -> gemini-flash-latest) để xử lý lỗi HTTP 429/503 hoặc timeout và chuyển về Local RAG Fallback khi mất kết nối, giúp Chatbot trả lời ổn định kèm thẻ sản phẩm bấm mở trực tiếp.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.5: Giao diện Trợ lý AI Chatbot tư vấn sản phẩm kèm thẻ gợi ý")

    add_h2(doc, "3.9. Đặc tả Responsive Web Desktop vs Mobile và Đóng gói Android APK")
    add_p(
        doc,
        "Để dùng chung một mã nguồn cho cả Web và Android, các tính năng phụ thuộc nền tảng (như tải ảnh QR hoặc xuất file CSV) dùng cơ chế Conditional Imports (file_download_web.dart so với file_download_stub.dart). Bản Android APK Release được biên dịch trên môi trường Java 21, Gradle 8.14, AGP 8.11.1 và Kotlin 2.2.20. Bảng 3.3 tóm tắt hành vi giao diện theo 3 điểm gãy trên các màn hình chính.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 3.3: Ma trận đặc tả hành vi giao diện theo Breakpoint trên 10 màn hình trọng tâm",
        ["Màn hình", "Web Desktop (>= 900px)", "Tablet (600–899px)", "Mobile (< 600px / Android APK)"],
        [
            ["Header & Shell", "WebTopBar + thanh 11 danh mục + ChatFab nổi", "Thu gọn thanh tìm kiếm + Drawer danh mục", "MobileAppHeader (logo về /) + Drawer + 1 nút Quay lại"],
            ["Trang chủ (/)", "Lưới 4–5 cột SP, banner rộng, WebFooter 4 cột", "Lưới 3 cột SP, Footer 2×2 cột", "Lưới 2 cột SP, Footer xếp dọc gọn"],
            ["Danh mục (/category)", "Bộ lọc sidebar trái cố định + lưới 3–4 cột", "Bộ lọc thu gọn + lưới 2–3 cột", "Nút mở BottomSheet lọc + lưới 2 cột"],
            ["Chi tiết SP (/product/:id)", "Ảnh + cấu hình 2 cột cạnh nhau", "Xếp dọc 1 cột, giữ bảng thông số", "1 cột + Sticky Bottom Bar (Thêm giỏ / Mua ngay)"],
            ["Giỏ hàng (/cart)", "2 cột (Danh sách 8 : Voucher + Tóm tắt 4)", "1 cột + _MobileCartBottomBar ghim đáy", "1 cột, thumbnail 68px, nút Xóa gọn + Bottom Bar"],
            ["Thanh toán (/checkout)", "Stepper 3 bước + Split 7:5 (Form : Voucher + Tóm tắt)", "1 cột, Wrap địa chỉ chống tràn", "1 cột + _MobileCheckoutBottomBar ghim đáy"],
            ["Thanh toán QR (/qr)", "Mã QR (280×330px) cạnh bảng STK", "Mã QR căn giữa phía trên bảng STK", "Mã QR (240×290px) + nút Copy STK/Tiền/Nội dung"],
            ["Seller Hub (/seller/*)", "NavigationRail trái cố định + Bảng dữ liệu rộng", "Rail thu gọn + Thẻ đơn hàng", "BottomNav/Drawer + Card list 44px chạm tối thiểu"],
            ["Admin Center (/admin/*)", "Sidebar trái cố định + Bảng/Biểu đồ đa cột", "Sidebar thu gọn + Bảng cuộn ngang", "Drawer + Card list, dialog co giãn theo viewport"],
            ["AI Chatbot", "ChatPanel nổi góc dưới phải (400×560px)", "ChatPanel co giãn theo chiều rộng", "Màn hình toàn phần /chat hoặc BottomSheet"],
        ],
        col_widths_cm=[3.2, 4.4, 4.0, 4.4],
        font_pt=10.5,
    )

    add_h2(doc, "3.10. Thiết lập DevSecOps và CI/CD Tự động trên GitHub Actions")
    add_p(
        doc,
        "Pipeline .github/workflows/cicd.yml chạy song song 3 luồng ở Stage 1 ([Security Rules Emulator || Flutter Analyze & Test --concurrency=4 || Flutter Build Web]) kèm cache firebase-tools và pub-cache để rút ngắn thời gian chạy xuống ~2–3 phút. Khi Stage 1 đạt 100%, Stage 2 triển khai lên Staging Preview (tag stag_*), Production Live (tag prod_*/v*) và chạy job build-apk trên cả nhánh main lẫn các tag để xuất artifact app-release.apk. Hai workflow độc lập là sonar.yml (xuất Dashboard Quality Gate HTML/MD) và zap.yml (chạy container chính thức ghcr.io/zaproxy/zaproxy:stable quét DAST và xuất báo cáo HTML/MD/JSON qua actions/upload-artifact@v4) hỗ trợ kiểm tra bảo mật theo yêu cầu.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.6: Sơ đồ đường ống CI/CD 5 jobs, Sonar Dashboard và OWASP ZAP trên GitHub Actions")

    # =========================================================================
    # CHƯƠNG 4
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 4: KIỂM THỬ, THỰC NGHIỆM VÀ ĐÁNH GIÁ KẾT QUẢ")

    add_h2(doc, "4.1. Môi trường và Chiến lược Kiểm thử 4 Tầng")
    add_p(
        doc,
        "Quá trình kiểm thử chia thành 4 lớp từ thấp lên cao. Trước hết là phân tích tĩnh toàn bộ mã nguồn bằng flutter analyze để bắt lỗi cú pháp và kiểu dữ liệu. Tiếp theo là chạy 320 ca Unit, Widget và Integration Test trên Dart VM, kết hợp 49 ca kiểm thử Firestore Security Rules trên Firebase Local Emulator. Cuối cùng, em chạy 5 kịch bản End-to-End song song giữa Web Desktop (Chrome/Edge >= 960px) và Mobile (Android Emulator, Safari iPhone < 600px) bằng 3 tài khoản Customer, Seller và Admin.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 4.1: Tổng hợp kết quả toàn bộ hệ thống kiểm thử tự động (35 Suites, 369 Ca)",
        ["Tầng kiểm thử", "Công cụ & Môi trường", "Số bộ (Suites)", "Kết quả thực nghiệm"],
        [
            ["1. Phân tích tĩnh (SAST)", "dart analyze / flutter analyze", "Toàn dự án (154 tệp lib)", "0 errors, 0 warnings (No issues found!)"],
            ["2. Unit, Widget & Integration", "flutter test --concurrency=4", "34 bộ test Dart", "320/320 passed, 0 failed, 0 skipped"],
            ["3. Firestore Security Rules", "Firebase Local Emulator + node --test", "9 nhóm (1 tệp .mjs)", "49/49 passed (gồm secrets/integrations & sepay_feed)"],
            ["Tổng cộng tự động hóa", "CI/CD GitHub Actions", "35 Suites", "369/369 ca Pass (100%)"],
        ],
        col_widths_cm=[4.0, 4.8, 2.8, 4.4],
        font_pt=11,
    )

    add_h2(doc, "4.2. Chi tiết 35 Bộ Kiểm thử Tự động theo 7 Phân hệ")
    add_styled_table(
        doc,
        "Bảng 4.2: Nhóm 1 & 2 — Xác thực, Bảo mật Rules, Catalog và Thu cũ Đổi mới (14 Suites)",
        ["Tệp kiểm thử", "Loại", "Phạm vi kiểm chứng trọng tâm"],
        [
            ["auth_forms_test.dart, auth_screen_test.dart", "Widget", "Validate LoginForm/RegisterForm, SnackBar, bố cục 2 cột/1 cột & WebTopBar"],
            ["forgot_password_dialog_test.dart, reset_password_screen_test.dart", "Widget", "Gửi link reset mật khẩu và kiểm tra mã ?oobCode=... hợp lệ/hết hạn"],
            ["route_guard_policy_test.dart, widget_test.dart", "Unit", "13 ca RouteGuardPolicy (redirect theo role) và AuthResult"],
            ["tests/firestore.rules.test.mjs", "Emulator", "49 ca kiểm thử toàn diện 9 nhóm Collection trên Firebase Local Emulator"],
            ["home_screen_test.dart, category_screen_test.dart", "Widget", "Tải catalog, ProductImage LRU, lọc danh mục/giá/từ khóa không dấu"],
            ["product_detail_screen_test.dart, product_options_test.dart", "Unit/Widget", "Chọn biến thể, cartKey composite, thêm giỏ, Mua ngay và SP liên quan"],
            ["trade_in_estimator_test.dart, image_cache_helper_test.dart, info_screen_test.dart", "Unit/Widget", "Thu cũ 3 bước (24 máy), giải mã Base64 LRU và 7 trang thông tin"],
        ],
        col_widths_cm=[5.6, 1.8, 8.6],
        font_pt=10.5,
    )
    add_styled_table(
        doc,
        "Bảng 4.3: Nhóm 3, 4, 5, 6 & 7 — Giỏ hàng, Thanh toán, Seller/Admin, AI RAG & Responsive (21 Suites)",
        ["Tệp kiểm thử", "Loại", "Phạm vi kiểm chứng trọng tâm"],
        [
            ["cart_screen_test.dart, cart_selection_test.dart", "Unit/Widget", "Gom nhóm biến thể, nhập số lượng, chọn/bỏ chọn Voucher ở cả Giỏ hàng lẫn Mua ngay (/checkout?mode=buy_now)"],
            ["customer_tier_test.dart, delivery_zones_and_locations_test.dart", "Unit/Widget", "Hạng VIP 4 cấp, 63 Tỉnh/TP & 706 Quận/Huyện cascading, phí ship 4 tầng"],
            ["sepay_payment_verification_test.dart, order_refund_flow_test.dart", "Unit", "Hạn 15 phút, chống oversell 2 tầng, đối soát SePay 4 kịch bản, hủy/trả hàng 7 ngày (TH0–TH3)"],
            ["seller_product_form_dialog_test.dart, admin_break_glass_test.dart, admin_careers_test.dart, admin_categories_and_360_test.dart", "Unit/Widget", "Form SP Seller, Break-Glass chặn chữ ở giá/tồn kho, CMS Tuyển dụng, Category & Customer 360°"],
            ["ai_chatbox_integration_test.dart, chat_panel_test.dart, markdown_test.dart", "Integration/Unit", "Luồng ChatController -> Gemini -> RAG, Failover (2.5-flash -> 2.5-flash-lite), Local Fallback và 14 ca sanitizeMarkdown"],
            ["customer_mobile_ui_test.dart, mobile_header_test.dart, mobile_responsive_test.dart, web_category_nav_test.dart, web_footer_test.dart, web_footer_compact_test.dart, theme_test.dart, format_test.dart", "Unit/Widget", "Kiểm thử không tràn màn hình (no RenderFlex overflow) trên 360×800, 390×844 & 448×645 cho cả Customer, Seller, Admin và tiện ích lõi"],
        ],
        col_widths_cm=[5.6, 2.0, 8.4],
        font_pt=10.5,
    )

    add_h2(doc, "4.3. Kết quả Kiểm thử Bảo mật Firestore Rules trên Local Emulator (49/49 Pass)")
    add_styled_table(
        doc,
        "Bảng 4.4: Ma trận 49 ca kiểm thử bảo mật theo 9 nhóm Collection",
        ["Nhóm Collection", "Số ca", "Quy tắc bảo mật đã được kiểm chứng trên Emulator"],
        [
            ["users/{uid}", "6", "Chủ hồ sơ tự đọc; cấm tự nâng role; chặn Sub-admin hạ quyền/khóa/xóa Super Admin gốc"],
            ["products", "7", "Đọc công khai; chặn Guest/Customer tạo/xóa; chặn ghi các trường tồn kho stock_* vào products"],
            ["inventory", "5", "Chặn Customer/Guest ghi; Seller chỉ ghi khi Δavailable == Δon_hand − Δreserved khớp tuyệt đối"],
            ["categories", "2", "Đọc công khai; chặn Customer sửa/ghi danh mục"],
            ["orders & subcollections", "12", "Khởi tạo pending/unpaid qua WriteBatch; lọc list theo user_id; chặn nhảy cóc trạng thái và hủy không lý do"],
            ["audit_logs", "3", "Chỉ Admin create; chặn tuyệt đối Customer/Seller sửa hoặc xóa"],
            ["settings/store & sepay_feed", "8", "settings/store đọc công khai; chặn Guest đọc settings/sepay_feed; cấm ghi key bí mật vào settings/*"],
            ["secrets/integrations", "4", "Chỉ Admin đọc và ghi; chặn 100% Guest, Customer và Seller"],
            ["chat_conversations", "2", "Customer chỉ tạo hội thoại gắn user_id chính mình, chặn mạo danh"],
        ],
        col_widths_cm=[4.0, 1.4, 10.6],
        font_pt=10.5,
    )

    add_h2(doc, "4.4. Kết quả Sonar Coverage (57,00%) và Quét Bảo mật Động OWASP ZAP")
    add_styled_table(
        doc,
        "Bảng 4.5: Thống kê độ phủ mã nguồn đo từ lcov.info (137 tệp thực thi, 57,00% toàn hệ thống)",
        ["Phân hệ (lib/...)", "Số tệp", "Dòng phủ / Tổng dòng", "Tỷ lệ Coverage"],
        [
            ["Catalog, Account, Shell, Auth (Storefront cốt lõi)", "30", "3.940 / 4.688", "81,5% – 84,7%"],
            ["Info, Orders, Chat AI RAG, Cart, Core", "44", "3.815 / 5.534", "68,3% – 70,1%"],
            ["Admin, Models, Seller", "56", "4.050 / 9.249", "41,1% – 45,9%"],
            ["Repositories (gọi SDK Firestore, kiểm chứng qua Emulator)", "7", "69 / 1.362", "5,1% (+ 49 ca Rules)"],
            ["Tổng toàn hệ thống", "137", "11.874 / 20.833", "57,00%"],
        ],
        col_widths_cm=[6.5, 1.8, 4.0, 3.7],
        font_pt=11,
    )
    add_p(
        doc,
        "Ở tầng kiểm thử bảo mật động (DAST) bằng OWASP ZAP Full Active Scan trên bản Staging đã cấu hình đầy đủ HTTP Security Headers, kết quả ghi nhận 0 cảnh báo mức High (High: 0). Các cảnh báo Medium/Low còn lại chủ yếu phát sinh từ tên miền bên thứ ba của Google CDN (fonts.googleapis.com, fonts.gstatic.com, www.gstatic.com, firestore.googleapis.com) hoặc yêu cầu bắt buộc của Flutter Web CanvasKit (script-src unsafe-inline/unsafe-eval). Phần header phía ứng dụng đã được gia cố bổ sung frame-ancestors, form-action, base-uri trong CSP và Cross-Origin-Opener-Policy: same-origin-allow-popups.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 4.1: Giao diện Sonar Dashboard (57,00%) và Báo cáo OWASP ZAP Full Active Scan")

    add_h2(doc, "4.5. Kết quả Kiểm thử E2E Đơn hàng trên Web và Mobile")
    add_styled_table(
        doc,
        "Bảng 4.6: Kết quả thực nghiệm 5 kịch bản E2E đa nền tảng (24 bước nghiệp vụ)",
        ["Mã E2E", "Kịch bản kiểm thử trọng tâm", "Kết quả Web ↔ Mobile"],
        [
            ["E2E-01", "Đặt đơn COD + Cascading 63 Tỉnh/TP + Phí ship 4 tầng + WriteBatch Idempotency", "Đạt 7/7 bước; inventory giữ nguyên ở pending"],
            ["E2E-02", "VietQR EMVCo + Voucher + VAT + SePay 4 kịch bản + Tự hủy 15 phút", "Đạt 4/4 bước; khớp tiền thật qua feed/proxy"],
            ["E2E-03", "Xử lý đơn Realtime 2 chiều (Mobile Customer ↔ Web Seller): reserve -> sale_online", "Đạt 4/4 bước; cập nhật Timeline & VIP tức thì"],
            ["E2E-04", "Hủy đơn pending (không đổi kho), hủy đơn paid (needsRefund) & Trả hàng 7 ngày", "Đạt 3/3 bước; hoàn kho & mở khóa Voucher đúng"],
            ["E2E-05", "Đồng bộ đa thiết bị & Chống tranh chấp kho 2 tầng khi stock_available = 1", "Đạt 3/3 bước; tuyệt đối không âm kho"],
        ],
        col_widths_cm=[1.8, 8.2, 6.0],
        font_pt=10.5,
    )

    add_h2(doc, "4.6. Kết quả Kiểm thử Chịu tải (10 → 30 → 50 VU) và Đánh giá")
    add_styled_table(
        doc,
        "Bảng 4.7: Kết quả đo chịu tải đồng thời trên Firebase Hosting & Cloud Firestore",
        ["Mức tải (VU)", "Tỷ lệ thành công", "Độ trễ trung vị Hosting (p50)", "Độ trễ trung vị Firestore (p50)"],
        [
            ["10 VU", "100%", "38 ms", "127 ms"],
            ["30 VU", "100%", "42 ms", "130 ms"],
            ["50 VU", "100%", "49 ms", "132 ms"],
        ],
        col_widths_cm=[3.2, 3.6, 4.6, 4.6],
        font_pt=11,
    )
    add_p(
        doc,
        "Đối chiếu với 4 mục tiêu trong Bản Đề cương gốc (DCDATN_DangHuyHoang_2251162014.docx), hệ thống DHHShop đáp ứng đầy đủ các hạng mục đã cam kết, đồng thời bổ sung thêm các nghiệp vụ thực tế gồm Thu cũ đổi mới 3 bước, Sổ địa chỉ 63 Tỉnh/TP phân 4 tầng phí ship, Chọn Voucher ngay khi Mua ngay, Đối soát SePay 4 kịch bản, Maker-Checker tồn kho, Break-Glass và pipeline CI/CD.",
        first_line_cm=0.8,
    )

    add_h2(doc, "4.7. Ma trận Truy vết (Use Case ↔ NFR ↔ Chương Báo cáo)")
    add_styled_table(
        doc,
        "Bảng 4.8: Ma trận truy vết tổng hợp từ Use Case đến Yêu cầu Phi chức năng và Bằng chứng kiểm thử",
        ["Phân hệ / Nhóm UC", "NFR liên quan", "Vị trí báo cáo", "Bằng chứng kiểm chứng"],
        [
            ["Nhóm A (UC-01 → UC-04)", "NFR-03, NFR-05, NFR-13", "Ch.2 (2.1, 2.2.1), Ch.3 (3.2)", "route_guard_policy_test.dart (13 ca), auth_*_test.dart (37 ca)"],
            ["Nhóm B (UC-05 → UC-09)", "NFR-01, 02, 07, 09, 12, 14, 15", "Ch.2 (2.2.2), Ch.3 (3.3, 3.8)", "trade_in_estimator_test.dart, ai_chatbox_integration_test.dart, markdown_test.dart (14 ca)"],
            ["Nhóm C (UC-10 → UC-14)", "NFR-03, 04, 08, 10, 11, 14", "Ch.2 (2.2.3, 2.6), Ch.3 (3.4, 3.5)", "cart_screen_test.dart (12 ca), sepay_payment_verification_test.dart (11 ca), order_refund_flow_test.dart (19 ca), E2E-01..05"],
            ["Nhóm D (UC-15 → UC-18)", "NFR-04, 05, 08, 11, 15", "Ch.2 (2.2.4, 2.5), Ch.3 (3.6)", "firestore.rules (inventory/movements), mobile_responsive_test.dart"],
            ["Nhóm E (UC-19 → UC-26)", "NFR-05, 06, 10, 13, 16", "Ch.2 (2.2.5, 2.6), Ch.3 (3.7, 3.10)", "admin_break_glass_test.dart, admin_*_test.dart (22 ca), 49 ca Rules, Sonar 57,00%, ZAP 0 High"],
        ],
        col_widths_cm=[3.6, 3.4, 3.2, 5.8],
        font_pt=10.5,
    )

    # =========================================================================
    # KẾT LUẬN & TÀI LIỆU THAM KHẢO
    # =========================================================================
    add_chapter(doc, "KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN")
    add_h2(doc, "1. Kết luận")
    add_p(
        doc,
        "Đồ án đã xây dựng hệ thống thương mại điện tử đa nền tảng DHHShop bằng Flutter kết hợp Firebase BaaS, Trợ lý AI Chatbot (Gemini + RAG) và thanh toán VietQR/SePay. Báo cáo trình bày chi tiết kiến trúc BaaS dùng chung một codebase cho 154 tệp Dart (< 1.000 dòng/tệp), 26 Use Case, 16 NFR, 19 collection Cloud Firestore, các ràng buộc bảo mật CEL trong firestore.rules, cơ chế RAG chống ảo giác và quy trình DevSecOps. Trên thực nghiệm, ứng dụng vận hành ổn định trên cả Web (Staging/Production) và Android, đạt 369/369 ca kiểm thử tự động (320 Flutter + 49 Rules), độ phủ 57,00% cùng 5 kịch bản E2E đa thiết bị.",
        first_line_cm=0.8,
    )

    add_h2(doc, "2. Hạn chế và Hướng phát triển")
    add_p(
        doc,
        "Vì chạy trên gói Firebase Spark miễn phí (không triển khai Cloud Functions), hệ thống phải chấp nhận hai đánh đổi kỹ thuật. Thứ nhất, việc tạo đơn hàng (validOrder) và tự xác nhận đã thanh toán VietQR (customerConfirmVietQR) thực hiện ở phía client sau khi đối soát qua SePay. Để giảm rủi ro sửa dữ liệu, firestore.rules khóa chặt công thức total == subtotal + delivery_fee, chỉ cho phép sửa payment_status và updated_at khi xác nhận VietQR, giới hạn settings/sepay_feed cho người dùng đã đăng nhập, đồng thời Seller luôn kiểm tra số dư thực tế trước khi duyệt đơn. Thứ hai, ảnh sản phẩm lưu dạng Base64 trong Firestore nên bị giới hạn kích thước 1 MiB mỗi tài liệu, và hệ thống chưa có Payout API ngân hàng để tự động chuyển khoản hoàn tiền.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Khi nâng cấp lên gói Firebase Blaze ở giai đoạn thương mại, toàn bộ bước tính tiền đơn hàng, nhận webhook SePay và gọi Gemini API sẽ được chuyển vào Cloud Functions kèm Google Cloud Secret Manager đọc từ secrets/integrations, ảnh sản phẩm chuyển sang Firebase Cloud Storage và CDN, đồng thời bổ sung kết nối đơn vị vận chuyển bên thứ ba (GHN/GHTK) và cổng thanh toán thẻ quốc tế.",
        first_line_cm=0.8,
    )
