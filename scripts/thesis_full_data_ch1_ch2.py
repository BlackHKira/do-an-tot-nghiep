# -*- coding: utf-8 -*-
"""Nội dung Phần đầu quyển, Mở đầu, Chương 1 và Chương 2 cho Báo cáo ĐATN Full Hệ thống."""

from docx.enum.text import WD_ALIGN_PARAGRAPH


def append_front_matter_and_ch1_ch2(doc, helpers):
    add_p = helpers["add_p"]
    add_bullet = helpers["add_bullet"]
    add_section_center = helpers["add_section_center"]
    add_chapter = helpers["add_chapter"]
    add_h2 = helpers["add_h2"]
    add_h3 = helpers["add_h3"]
    add_figure_placeholder = helpers["add_figure_placeholder"]
    add_styled_table = helpers["add_styled_table"]

    # =========================================================================
    # PHẦN ĐẦU QUYỂN
    # =========================================================================
    add_section_center(doc, "TÓM TẮT ĐỒ ÁN")
    add_p(
        doc,
        "Khi mua thiết bị điện tử và linh kiện trực tuyến, khách hàng thường mất nhiều thời gian tra cứu thông số kỹ thuật, đối chiếu từng biến thể cấu hình và chờ nhân viên tư vấn. Ở phía cửa hàng bán lẻ vừa và nhỏ, việc tự thuê và duy trì máy chủ riêng cho cả bản Web lẫn ứng dụng di động lại tốn kém chi phí vận hành.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Đồ án xây dựng hệ thống thương mại điện tử DHHShop bằng Flutter (dùng chung một mã nguồn cho Web Desktop, Mobile Web và Android) trên nền tảng Firebase (Firebase Authentication, Cloud Firestore, Firestore Security Rules). Ứng dụng gồm 3 phân hệ tách biệt theo vai trò: Storefront cho khách hàng (duyệt 200 sản phẩm thuộc 11 danh mục, định giá thu cũ đổi mới 3 bước, chọn biến thể, giỏ hàng và Mua ngay tách biệt, chọn Voucher, địa chỉ 63 tỉnh thành kèm 4 tầng phí vận chuyển, thanh toán COD và VietQR EMVCo đối soát tự động qua SePay, hủy đơn và đổi trả 7 ngày), Seller Hub (4 màn hình vận hành đơn hàng, tồn kho 2 tầng, Maker-Checker và doanh thu) và Admin Control Center (10 màn hình quản trị, Customer 360°, hóa đơn VAT, Break-Glass DEFCON-1 và Audit Logs bất biến).",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Ngoài ra, hệ thống tích hợp trợ lý AI tư vấn theo mô hình RAG dùng Google Gemini API kết hợp dữ liệu sản phẩm và tồn kho thực tế, cùng quy trình CI/CD trên GitHub Actions. Kết quả kiểm thử đạt 320/320 ca Flutter (0 ca bỏ qua), 49/49 ca Firestore Security Rules trên Local Emulator, độ phủ mã nguồn 57,00% (11.874 / 20.833 dòng trên 137 tệp thực thi), toàn bộ 154 tệp Dart đều dưới 1.000 dòng và hệ thống chịu tải đồng thời 50 người dùng ảo (VU) với tỷ lệ thành công 100%.",
        first_line_cm=0.8,
    )

    add_section_center(doc, "LỜI CAM ĐOAN", page_break_before=True)
    add_p(
        doc,
        'Tôi xin cam đoan toàn bộ nội dung trong quyển Báo cáo Đồ án Tốt nghiệp với đề tài "Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng" là kết quả nghiên cứu, thiết kế và lập trình của bản thân dưới sự hướng dẫn của TS. Đỗ Oanh Cường. Các số liệu kiểm thử, kết quả đo đạc và mã nguồn trình bày trong báo cáo đều trung thực, được trích xuất trực tiếp từ hệ thống DHHShop đang vận hành và chưa từng sao chép từ bất kỳ công trình nào khác.',
        first_line_cm=0.8,
    )
    add_p(doc, "Hà Nội, tháng 11 năm 2026", align=WD_ALIGN_PARAGRAPH.RIGHT, italic=True, space_before=12)
    add_p(doc, "Sinh viên thực hiện\nĐặng Huy Hoàng", align=WD_ALIGN_PARAGRAPH.RIGHT, bold=True, space_after=16)

    add_section_center(doc, "LỜI CẢM ƠN")
    add_p(
        doc,
        "Em xin gửi lời cảm ơn tới Ban Giám hiệu Trường Đại học Thủy lợi, Ban Chủ nhiệm Khoa Công nghệ Thông tin và các thầy cô Bộ môn Hệ thống Thông tin đã giảng dạy, truyền đạt kiến thức nền tảng cho em trong suốt quá trình học tập.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Em xin cảm ơn TS. Đỗ Oanh Cường, giảng viên hướng dẫn đã trực tiếp góp ý kiến trúc hệ thống, chỉ ra các lỗ hổng kỹ thuật và sửa chi tiết cho em để hoàn thiện cả phần mềm lẫn quyển báo cáo này.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Em cũng xin cảm ơn gia đình và bạn bè đã luôn động viên, hỗ trợ để em hoàn thành Đồ án Tốt nghiệp đúng tiến độ.",
        first_line_cm=0.8,
    )

    add_section_center(doc, "DANH MỤC TỪ VIẾT TẮT", page_break_before=True)
    add_styled_table(
        doc,
        "Bảng 0.1: Danh mục các từ viết tắt sử dụng trong báo cáo",
        ["Từ viết tắt", "Thuật ngữ tiếng Anh", "Giải thích tiếng Việt"],
        [
            ["APK", "Android Package Kit", "Tệp cài đặt ứng dụng trên hệ điều hành Android"],
            ["BaaS", "Backend-as-a-Service", "Dịch vụ hậu đài đám mây (Google Firebase)"],
            ["CEL", "Common Expression Language", "Ngôn ngữ biểu thức dùng trong Firestore Security Rules"],
            ["CI/CD", "Continuous Integration / Delivery", "Tích hợp liên tục và triển khai tự động"],
            ["COD", "Cash on Delivery", "Thanh toán tiền mặt khi nhận hàng"],
            ["CORS / CSP", "Cross-Origin Resource Sharing / Content Security Policy", "Cơ chế kiểm soát chia sẻ tài nguyên và chính sách bảo mật nội dung Web"],
            ["DAST / SAST", "Dynamic / Static App Security Testing", "Kiểm thử bảo mật động (ZAP) và phân tích tĩnh (Sonar)"],
            ["EMVCo", "Europay, Mastercard, and Visa", "Chuẩn dữ liệu mã QR thanh toán liên ngân hàng Napas 24/7"],
            ["KPI", "Key Performance Indicator", "Chỉ số đo lường hiệu quả kinh doanh"],
            ["LLM", "Large Language Model", "Mô hình ngôn ngữ lớn (Google Gemini)"],
            ["LRU", "Least Recently Used", "Chiến lược bộ nhớ đệm loại bỏ phần tử ít dùng nhất"],
            ["NFR", "Non-Functional Requirement", "Yêu cầu phi chức năng"],
            ["RAG", "Retrieval-Augmented Generation", "Sinh câu trả lời kết hợp truy xuất tri thức thực tế"],
            ["RBAC", "Role-Based Access Control", "Kiểm soát truy cập dựa trên vai trò"],
            ["SPA", "Single Page Application", "Ứng dụng web đơn trang"],
            ["UC", "Use Case", "Ca sử dụng mô tả nghiệp vụ hệ thống"],
            ["VAT", "Value-Added Tax", "Thuế giá trị gia tăng / Hóa đơn điện tử"],
            ["VU", "Virtual User", "Người dùng ảo trong kiểm thử chịu tải"],
        ],
        col_widths_cm=[3.0, 6.2, 6.8],
        font_pt=11,
    )

    # =========================================================================
    # MỞ ĐẦU
    # =========================================================================
    add_section_center(doc, "MỞ ĐẦU", page_break_before=True)
    add_h2(doc, "1. Tính cấp thiết của đề tài")
    add_p(
        doc,
        "Bán lẻ thiết bị điện tử và linh kiện công nghệ có nhiều ràng buộc hơn hàng tiêu dùng phổ thông: mỗi sản phẩm chia thành nhiều biến thể (màu sắc, dung lượng, cấu hình), giá trị đơn hàng cao, cần giữ chỗ tồn kho chính xác để không bán vượt tồn (overselling), hỗ trợ xuất hóa đơn VAT điện tử và tư vấn cấu hình nhanh cho khách. Với các cửa hàng vừa và nhỏ, chi phí thuê và vận hành máy chủ riêng cho hệ thống bán hàng thường khá lớn.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        'Kết hợp Flutter (phát triển Web và Di động từ một mã nguồn), Firebase gói Spark (miễn phí ở mức khởi đầu) và Google Gemini API giúp giải quyết bài toán này gọn nhẹ hơn. Từ nhu cầu thực tế đó, đồ án thực hiện đề tài "Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng" (DHHShop).',
        first_line_cm=0.8,
    )

    add_h2(doc, "2. Mục tiêu nghiên cứu")
    add_bullet(doc, "Ứng dụng đa nền tảng Flutter: ", "Dùng chung một mã nguồn cho Web Desktop, Mobile Web và Android, bao gồm luồng mua sắm, giỏ hàng, Mua ngay tách biệt giỏ, định giá thu cũ đổi mới và theo dõi đơn hàng.")
    add_bullet(doc, "Cơ sở dữ liệu và phân quyền Firebase: ", "Tổ chức dữ liệu Cloud Firestore theo thời gian thực cho 3 vai trò (Customer, Seller, Admin) và chặn truy cập trái phép bằng Firestore Security Rules.")
    add_bullet(doc, "Chatbot tư vấn sản phẩm (Gemini + RAG): ", "Kết nối Google Gemini với dữ liệu sản phẩm và tồn kho thực tế để trả lời đúng giá, đúng tình trạng hàng và tự chuyển model dự phòng khi API lỗi.")
    add_bullet(doc, "Tự động hóa kiểm thử và triển khai: ", "Dựng pipeline GitHub Actions chạy song song Rules Emulator, Flutter Test, build Web/Android APK và quét bảo mật bằng Sonar, OWASP ZAP.")

    add_h2(doc, "3. Đối tượng, phạm vi và phương pháp nghiên cứu")
    add_p(
        doc,
        "Hệ thống phục vụ ba nhóm người dùng: Khách hàng (gồm khách vãng lai và tài khoản đã đăng ký), Nhân viên bán hàng (Seller) và Quản trị viên (Admin). Ứng dụng chạy trên Web Desktop (>= 900px), trình duyệt Mobile (< 600px) và Android APK. Trong quá trình làm đồ án, em khảo sát nghiệp vụ bán lẻ đồ điện tử, thiết kế 26 Use Case theo chuẩn UML, phát triển cuốn chiếu theo từng nhánh Git và kiểm thử qua Unit Test, Widget Test, Rules Emulator, E2E cũng như đo chịu tải.",
        first_line_cm=0.8,
    )

    add_h2(doc, "4. Bố cục quyển báo cáo")
    add_p(
        doc,
        "Ngoài phần Mở đầu và Kết luận, báo cáo được chia thành 4 chương: Chương 1 trình bày khảo sát bài toán và cơ sở lý thuyết (Flutter, Firebase BaaS, RAG, VietQR/SePay, DevSecOps); Chương 2 phân tích yêu cầu, đặc tả 26 Use Case, 16 NFR và thiết kế 19 collection Firestore cùng firestore.rules; Chương 3 đi sâu vào cài đặt chi tiết 154 tệp mã nguồn Dart và CI/CD; Chương 4 tổng hợp kết quả 369 ca kiểm thử tự động, độ phủ Sonar 57,00%, OWASP ZAP, E2E Web/Mobile và chịu tải 10–50 VU.",
        first_line_cm=0.8,
    )

    # =========================================================================
    # CHƯƠNG 1
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 1: TỔNG QUAN BÀI TOÁN VÀ CƠ SỞ LÝ THUYẾT")

    add_h2(doc, "1.1. Khảo sát bài toán thực tế kinh doanh đồ điện tử (DHHShop)")
    add_p(
        doc,
        "Khi khảo sát hoạt động bán lẻ điện thoại, laptop, máy tính bảng và linh kiện PC, quy trình bán hàng gặp một số điểm nghẽn rõ rệt. Mỗi mẫu máy có nhiều phiên bản RAM, ổ cứng hoặc màu sắc khác nhau nên giá bán và tồn kho thay đổi theo từng biến thể. Nếu không giữ chỗ tồn kho chặt giữa lúc khách đặt đơn và lúc nhân viên duyệt xuất hàng, cửa hàng dễ gặp tình trạng bán vượt số lượng còn lại. Ngoài ra, đơn hàng công nghệ cần tính phí giao theo từng khu vực trên 63 tỉnh thành, đối soát chuyển khoản nhanh để tránh xác nhận nhầm và có công cụ tư vấn thông số cho khách ngoài giờ hành chính.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 1.1: So sánh cách làm truyền thống và hướng giải quyết của DHHShop",
        ["Khía cạnh", "Cách làm truyền thống / Web tách rời", "Hệ thống DHHShop"],
        [
            ["Nền tảng vận hành", "Viết riêng mã nguồn Web và App Mobile", "Một mã nguồn Flutter cho Web Desktop, Mobile Web và Android"],
            ["Kiểm soát tồn kho", "Dễ âm kho khi nhiều người đặt cùng lúc", "Kiểm tra tồn kho 2 tầng và khóa bất biến trong Firestore Rules"],
            ["Thanh toán chuyển khoản", "Kiểm tra ảnh chụp thủ công, dễ sót hoặc giả", "Mã VietQR EMVCo động, tự đối soát qua SePay với 4 tình huống"],
            ["Tư vấn khách hàng", "Chờ nhân viên trực chat theo giờ hành chính", "Chatbot Gemini kết hợp RAG đọc trực tiếp giá và tồn kho thật"],
            ["Chi phí hạ tầng", "Thuê VPS hoặc server cố định hàng tháng", "Chạy miễn phí trên Firebase Spark, có sẵn lộ trình lên Blaze"],
        ],
        col_widths_cm=[3.8, 5.8, 6.4],
    )

    add_h2(doc, "1.2. Kiến trúc Backend-as-a-Service (BaaS) với Google Firebase và Đặc thù Gói Spark")
    add_p(
        doc,
        "Thay vì tự dựng máy chủ API riêng, ứng dụng dùng trực tiếp các dịch vụ đám mây của Firebase (mô hình BaaS). Trong DHHShop, Firebase đảm nhận ba phần việc chính:",
        first_line_cm=0.8,
    )
    add_bullet(doc, "Firebase Authentication: ", "Quản lý đăng ký, đăng nhập Email/Mật khẩu và đặt lại mật khẩu qua liên kết oobCode.")
    add_bullet(doc, "Cloud Firestore: ", "Lưu dữ liệu dạng document thời gian thực và hỗ trợ WriteBatch để tạo đơn hàng, ghi dòng sản phẩm, lưu lịch sử và xóa giỏ hàng trong cùng một giao dịch.")
    add_bullet(doc, "Firestore Security Rules (CEL): ", "Đóng vai trò hàng rào bảo mật phía máy chủ trên gói Spark, kiểm tra quyền theo vai trò RBAC, chặn sửa xóa nhật ký kiểm toán và kiểm tra công thức tồn kho.")
    add_p(
        doc,
        "Vì vận hành hoàn toàn trên gói Firebase Spark (miễn phí, không bật Cloud Functions và Cloud Storage), toàn bộ logic nghiệp vụ đặt hàng và tính toán nằm ở ứng dụng Flutter (Thick-Client), còn tính toàn vẹn dữ liệu do firestore.rules giữ ở phía máy chủ. Bảng 1.2 tóm tắt các giới hạn của gói Spark và cách DHHShop tối ưu để chạy ổn định.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 1.2: Hạn mức gói Firebase Spark và giải pháp kỹ thuật tối ưu trong DHHShop",
        ["Tài nguyên Spark", "Hạn mức miễn phí", "Giải pháp tối ưu trong DHHShop"],
        [
            ["Cloud Firestore Reads", "50.000 lượt đọc / ngày", "Dùng cache Riverpod, .limit(...) truy vấn và tách bảng ProductImage riêng khỏi danh sách sản phẩm"],
            ["Cloud Firestore Writes", "20.000 lượt ghi / ngày", "Gộp thao tác tạo đơn + items + history + xóa giỏ vào 1 WriteBatch; chỉ đồng bộ settings/sepay_feed khi hash đổi"],
            ["Dung lượng Tài liệu", "Tối đa 1 MiB / document", "Nén ảnh sản phẩm <= 700.000 ký tự Base64 (giới hạn trực tiếp trong firestore.rules) kèm LRU cache khi giải mã"],
            ["Firebase Hosting", "10 GB/tháng (~360 MB/ngày)", "Tách 15 màn Seller/Admin bằng DeferredRouteLoader và cấu hình ETag 304 Not Modified cho file JS"],
            ["Không có Cloud Functions", "Không chạy trigger server-side", "Dùng Proxy Node.js nhẹ (sepay_proxy.mjs) + settings/sepay_feed và ràng buộc bất biến trong firestore.rules"],
        ],
        col_widths_cm=[3.8, 3.8, 8.4],
        font_pt=11,
    )
    add_figure_placeholder(doc, "Hình 1.1: Sơ đồ kiến trúc tổng thể hệ thống DHHShop trên nền tảng Firebase BaaS")

    add_h2(doc, "1.3. Phát triển đa nền tảng với Flutter, Riverpod 3 và GoRouter")
    add_p(
        doc,
        "Flutter biên dịch mã nguồn Dart sang cả JavaScript/WebAssembly (CanvasKit) cho trình duyệt Web và mã máy ARM cho Android. Hệ thống dùng Riverpod 3 (Notifier, AsyncNotifier, StreamProvider) để tách quản lý trạng thái khỏi giao diện và dễ dàng thay thế provider giả lập khi chạy Unit/Widget Test. Về điều hướng, GoRouter kết hợp RouteGuardPolicy kiểm soát truy cập 28 route theo trạng thái đăng nhập và vai trò. Kỹ thuật Deferred Loading (DeferredRouteLoader) tách 15 màn hình của Seller và Admin khỏi gói tải ban đầu của khách hàng.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 1.3: Ngăn xếp công nghệ, thư viện và phiên bản sử dụng trong dự án",
        ["Thành phần", "Công nghệ / Thư viện", "Phiên bản", "Vai trò trong DHHShop"],
        [
            ["Framework & Ngôn ngữ", "Flutter / Dart SDK", "3.47.5 / ^3.13.1", "Phát triển đa nền tảng Web Desktop, Mobile Web và Android từ 1 mã nguồn"],
            ["Quản lý trạng thái", "flutter_riverpod", "^3.4.3", "State management phản ứng và Dependency Injection cho Firebase/Repository"],
            ["Điều hướng", "go_router", "^18.0.2", "Định tuyến khai báo, ShellRoute đa phân hệ và Route Guard"],
            ["Xác thực & CSDL", "firebase_core, firebase_auth, cloud_firestore", "^3.13 / ^5.5 / ^5.6", "Đăng nhập, đồng bộ realtime, WriteBatch và Firestore Security Rules"],
            ["AI & Mạng", "http, flutter_markdown_plus", "^1.2.2 / ^1.0.12", "Gọi Gemini REST API, SePay API v2 và hiển thị Markdown đã làm sạch XSS"],
            ["Lưu trữ cục bộ", "shared_preferences", "^2.5.5", "Lưu trạng thái chọn món trong giỏ hàng và bộ nhớ cục bộ đa nền tảng"],
            ["Kiểm thử & DevSecOps", "flutter_test, @firebase/rules-unit-testing, ZAP", "v3.0.2 / ZAP stable", "320 ca Dart + 49 ca Rules Emulator + Sonar Coverage + OWASP ZAP"],
        ],
        col_widths_cm=[3.4, 4.4, 2.7, 5.5],
        font_pt=11,
    )

    add_h2(doc, "1.4. Hệ thống Thiết kế Giao diện (Design System) và Kiến trúc Đáp ứng")
    add_p(
        doc,
        "Giao diện thống nhất theo bộ token màu sắc và khoảng cách trong lib/core/theme.dart (AppColors, AppTokens) với phong cách sáng tối giản. Các thành phần lặp lại như thẻ thông tin (CustomerCard), nhãn trạng thái (CustomerBadge), khung ảnh sản phẩm có bộ nhớ đệm (AppProductImage) và thẻ chọn mã giảm giá dùng chung (ShopVoucherPickerCard) được gom vào thư mục core/widgets/ để dùng đồng bộ trên mọi màn hình.",
        first_line_cm=0.8,
    )

    add_h2(doc, "1.5. Mô hình Ngôn ngữ Lớn Google Gemini API và Kiến trúc RAG Chống Ảo giác")
    add_p(
        doc,
        "Khi gọi trực tiếp mô hình ngôn ngữ lớn (LLM) trong bán hàng, mô hình dễ gặp hiện tượng ảo giác (hallucination), tức tự bịa giá bán hoặc sản phẩm không có trong kho. Để hạn chế tình trạng này, DHHShop dùng kiến trúc Retrieval-Augmented Generation (RAG): trước khi gọi Gemini API, dịch vụ RagKnowledgeService lọc dữ liệu sản phẩm và tồn kho thực tế từ bộ nhớ đệm (0ms) theo ngân sách và từ khóa tiếng Việt không dấu, rồi gắn vào System Prompt làm ngữ cảnh bắt buộc.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 1.2: Kiến trúc Chatbot tư vấn AI kết hợp RAG và Multi-Model Failover")

    add_h2(doc, "1.6. Chuẩn VietQR EMVCo, đối soát SePay và quy trình DevSecOps")
    add_p(
        doc,
        "Mỗi đơn chuyển khoản sinh ra một mã QR theo chuẩn Napas 24/7 (chuỗi EMVCo TLV từ tag 00 đến 63 kèm mã kiểm tra CRC16-CCITT đa thức 0x1021) chứa sẵn số tiền và mã đơn hàng. Trong vòng 15 phút giữ đơn, ứng dụng gọi SePay API v2 qua proxy scripts/sepay_proxy.mjs hoặc đọc kênh settings/sepay_feed để tự xác nhận tiền vào. Mọi thay đổi mã nguồn đều đi qua GitHub Actions để chạy kiểm thử Rules, Flutter Test, Sonar Coverage và quét OWASP ZAP.",
        first_line_cm=0.8,
    )

    # =========================================================================
    # CHƯƠNG 2
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 2: PHÂN TÍCH VÀ THIẾT KẾ TOÀN HỆ THỐNG")

    add_h2(doc, "2.1. Phân tích Tác nhân, Phân quyền RBAC và Bảo vệ Tuyến đường")
    add_p(
        doc,
        "Hệ thống dùng mô hình phân quyền một chiều (RBAC), mỗi tài khoản mang một vai trò tại users/{uid}.role gồm customer, seller hoặc admin (ngoài ra tài khoản admin gốc có cờ is_super_admin: true để chống bị sub-admin hạ quyền). Quyền truy cập được kiểm tra đồng thời ở RouteGuardPolicy phía giao diện và hàm role() trong firestore.rules.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 2.1: Ma trận phân quyền truy cập 28 tuyến đường (Routes) trong hệ thống",
        ["Nhóm tuyến đường", "Đường dẫn (Route)", "Guest", "Customer", "Seller", "Admin"],
        [
            ["Xác thực", "/auth, /forgot-password, /reset-password", "Có", "Có (redirect /)", "Có (redirect)", "Có (redirect)"],
            ["Storefront công khai", "/, /category, /product/:id, /info/:topic, /chat", "Có", "Có", "Có", "Có"],
            ["Mua sắm & Đơn khách", "/cart, /checkout, /qr, /order-success, /orders, /orders/:id, /account", "Chặn (/auth)", "Có", "Chặn", "Chặn"],
            ["Kênh Seller Hub", "/seller, /seller/orders, /seller/products, /seller/inventory, /seller/revenue", "Chặn", "Chặn", "Có", "Có"],
            ["Kênh Admin Control", "/admin/dashboard, /admin/overview, /admin/users, /admin/categories, /admin/stores, /admin/invoices, /admin/content, /admin/settings, /admin/audit-logs, /admin/break-glass", "Chặn", "Chặn", "Chặn", "Có"],
        ],
        col_widths_cm=[3.0, 7.6, 1.3, 1.5, 1.3, 1.3],
        font_pt=10.5,
    )

    add_h2(doc, "2.2. Mô hình hóa Use Case và Đặc tả Chi tiết 26 Use Case (UC-01 đến UC-26)")
    add_figure_placeholder(doc, "Hình 2.1: Sơ đồ Use Case tổng quát hệ thống DHHShop (26 Use Case)")
    add_styled_table(
        doc,
        "Bảng 2.2: Tổng hợp danh mục 26 Use Case của DHHShop",
        ["Nhóm", "Mã UC", "Phạm vi chức năng", "Tác nhân chính"],
        [
            ["Nhóm A", "UC-01 → UC-04", "Đăng ký, Đăng nhập/Remember Me, Quên & Đặt lại MK, Đăng xuất & Route Guard", "Tất cả"],
            ["Nhóm B", "UC-05 → UC-09", "Trang chủ, Danh mục/Tìm kiếm không dấu, Chi tiết SP & Thu cũ 3 bước, Trang thông tin, Chatbot RAG", "Guest, Customer"],
            ["Nhóm C", "UC-10 → UC-14", "Hồ sơ/VIP/Sổ địa chỉ 63 Tỉnh, Giỏ hàng & Voucher, Checkout 4 tầng ship + VAT, VietQR/SePay, Hủy & Đổi trả 7 ngày", "Customer"],
            ["Nhóm D", "UC-15 → UC-18", "Xử lý đơn 6 bước & Thu COD, Quản lý SP/CSV, Tồn kho & Maker-Checker, Doanh thu CSV", "Seller, Admin"],
            ["Nhóm E", "UC-19 → UC-26", "Dashboard KPI/Overview, Users & Customer 360°, Danh mục, Hóa đơn VAT, Chi nhánh, Break-Glass, Nội dung, Cấu hình 6 khối & Audit Log", "Admin"],
        ],
        col_widths_cm=[1.8, 2.5, 9.2, 2.5],
        font_pt=10.5,
    )

    add_h3(doc, "2.2.1. Nhóm A — Xác thực và Điều hướng (UC-01 đến UC-04)")
    add_styled_table(
        doc,
        "Bảng 2.3: Đặc tả chi tiết Nhóm A (UC-01 đến UC-04)",
        ["Mã UC", "Tên Use Case & Route", "Tiền điều kiện", "Luồng chính & Ràng buộc dữ liệu"],
        [
            ["UC-01", "Đăng ký tài khoản mới (/auth)", "Chưa đăng nhập", "Nhập họ tên, email, mật khẩu -> Firebase Auth tạo user -> Firestore tạo users/{uid} với role bắt buộc là 'customer', is_active: true -> điều hướng về '/'."],
            ["UC-02", "Đăng nhập & Remember Me (/auth)", "Đã có tài khoản", "Xác thực Firebase Auth, đọc role từ users/{uid}. Nếu is_active == false -> tự đăng xuất và báo khóa tài khoản. Tự động điều hướng theo vai trò."],
            ["UC-03", "Quên & Đặt lại mật khẩu", "Email đã đăng ký", "Gửi email đặt lại mật khẩu kèm continueUrl; người dùng mở link ?oobCode=... -> kiểm tra mã hợp lệ -> cập nhật mật khẩu mới."],
            ["UC-04", "Đăng xuất & Route Guard", "Đang có phiên", "FirebaseAuth.signOut(), xóa giỏ hàng cục bộ trong bộ nhớ; GoRouter refreshListenable tự đẩy các tuyến private về /auth."],
        ],
        col_widths_cm=[1.5, 3.6, 2.7, 8.2],
        font_pt=10.5,
    )

    add_h3(doc, "2.2.2. Nhóm B — Storefront Công khai, Thu cũ Đổi mới & Chatbot AI (UC-05 đến UC-09)")
    add_styled_table(
        doc,
        "Bảng 2.4: Đặc tả chi tiết Nhóm B (UC-05 đến UC-09)",
        ["Mã UC", "Tên Use Case & Route", "Tiền điều kiện", "Luồng chính & Hậu điều kiện"],
        [
            ["UC-05", "Trang chủ Showcase (/)", "Không yêu cầu", "Tải banner, thanh 11 danh mục và các dải sản phẩm nổi bật; nạp ảnh Base64 qua ProductImage (LRU cache) và ghép tồn kho realtime."],
            ["UC-06", "Danh mục & Tìm kiếm (/category)", "Không yêu cầu", "Lọc theo danh mục, từ khóa tiếng Việt không dấu (normalizeSearch), khoảng giá và sắp xếp tăng/giảm; hỗ trợ xem lưới/danh sách."],
            ["UC-07", "Chi tiết SP & Thu cũ 3 bước (/product/:id)", "SP đang mở bán", "Xem thông số specs, bảng so sánh cùng phân khúc; chọn biến thể (đổi ảnh/giá); mở dialog Thu cũ 3 bước (24 mẫu máy, trợ giá tối đa 2,5 triệu) lưu vào tradeInProvider; bấm Thêm giỏ hoặc Mua ngay."],
            ["UC-08", "Thông tin, Chính sách & Tuyển dụng (/info/:topic)", "Không yêu cầu", "Hiển thị 7 chủ đề tĩnh/động (Giới thiệu, Tuyển dụng từ careers, Liên hệ, Bảo hành, Đổi trả 7 ngày, Thanh toán, Tra cứu đơn)."],
            ["UC-09", "Trợ lý mua sắm AI RAG (/chat & ChatPanel)", "Chatbot bật", "Khóa gửi tuần tự; lọc tối đa 100 SP + tồn kho từ cache 0ms theo ngân sách/từ khóa; gọi Gemini theo chuỗi Failover hoặc Local RAG Fallback; trả thẻ SP bấm mở trực tiếp."],
        ],
        col_widths_cm=[1.5, 3.6, 2.5, 8.4],
        font_pt=10.5,
    )

    add_h3(doc, "2.2.3. Nhóm C — Tài khoản, Giỏ hàng, Checkout, VietQR & Đơn hàng (UC-10 đến UC-14)")
    add_styled_table(
        doc,
        "Bảng 2.5: Đặc tả chi tiết Nhóm C (UC-10 đến UC-14)",
        ["Mã UC", "Tên Use Case & Route", "Tiền điều kiện", "Luồng chính & Ràng buộc nghiệp vụ"],
        [
            ["UC-10", "Hồ sơ, VIP & Sổ địa chỉ (/account)", "Đã đăng nhập Customer", "Xem tiến độ hạng VIP 4 cấp (CustomerTier); CRUD địa chỉ giao hàng với bộ chọn 63 Tỉnh/TP và 706 Quận/Huyện dạng cascading."],
            ["UC-11", "Giỏ hàng & Voucher (/cart)", "Customer, có SP", "Gom nhóm theo sản phẩm cha (CartProductGroup), chọn 2 chiều từng biến thể, nhập trực tiếp số lượng (chặn vượt tồn), chọn/nhập Voucher (chặn mã đã dùng)."],
            ["UC-12", "Checkout, VAT & Idempotency (/checkout)", "Có SP chọn hoặc buy_now", "Hỗ trợ chọn/nhập Voucher ngay tại Checkout (kể cả khi bấm Mua ngay); khớp phí ship 4 tầng (0đ/15k/20–25k/35k); nhập VAT; kiểm tra tồn kho tầng 1; ghi WriteBatch với orderId duy nhất tạo đơn pending + items + history (chưa trừ kho)."],
            ["UC-13", "Thanh toán VietQR & SePay (/qr)", "Đơn bank_transfer unpaid", "Sinh mã VietQR EMVCo kèm hạn 15 phút; polling 4s/lần qua SePay Proxy hoặc settings/sepay_feed; xử lý 4 tình huống (unpaid, underpaid đổi QR bù, exact, overpaid); quá 15 phút tự hủy nếu cổng kết nối ổn định."],
            ["UC-14", "Theo dõi, Hủy & Đổi trả 7 ngày (/orders, /orders/:id)", "Chủ đơn hàng", "Xem timeline 5 bước realtime; hủy đơn pending (TH0/TH2 không STK, TH1 đã trả tiền bắt buộc nhập STK hoàn tiền); trong 7 ngày sau delivered cho phép gửi yêu cầu trả hàng + STK (TH3-A), quá 7 ngày tự khóa (TH3-B)."],
        ],
        col_widths_cm=[1.5, 3.6, 2.5, 8.4],
        font_pt=10.5,
    )

    add_h3(doc, "2.2.4. Nhóm D — Phân hệ Người bán Seller Hub (UC-15 đến UC-18)")
    add_styled_table(
        doc,
        "Bảng 2.6: Đặc tả chi tiết Nhóm D (UC-15 đến UC-18)",
        ["Mã UC", "Tên Use Case & Route", "Tiền điều kiện", "Luồng chính & Kiểm soát tồn kho"],
        [
            ["UC-15", "Xử lý đơn, Thu COD & Hoàn tiền (/seller/orders)", "Vai trò Seller/Admin", "Chặn duyệt đơn VietQR chưa paid; duyệt pending -> confirmed (kiểm tra tầng 2 validateReservableStock, giữ chỗ stock_reserved +Q); packing -> shipped -> delivered (trừ stock_on_hand -Q, tạo payment COD); xử lý hoàn tiền TH1 & nhận hàng trả 7 ngày cộng lại kho (TH3-A)."],
            ["UC-16", "Quản lý Sản phẩm & CSV (/seller/products)", "Vai trò Seller/Admin", "CRUD sản phẩm, Album ảnh Base64 <= 700KB, thông số specs, biến thể options; Import/Export danh sách sản phẩm qua CSV."],
            ["UC-17", "Quản lý Tồn kho & Maker-Checker (/seller/inventory)", "Vai trò Seller/Admin", "Nhập kho (purchase) và điều chỉnh kiểm kê (adjustment) kèm lý do bắt buộc; biến động |Δ| >= 20 hoặc giảm kho tự gắn cờ requires_admin_review; tra cứu nhật ký stock_movements."],
            ["UC-18", "Doanh thu & Xuất báo cáo (/seller/revenue)", "Vai trò Seller/Admin", "Tính doanh thu thực thu (loại trừ đơn canceled và refunded), tách riêng COD / VietQR theo khoảng thời gian và xuất file CSV."],
        ],
        col_widths_cm=[1.5, 3.6, 2.5, 8.4],
        font_pt=10.5,
    )

    add_h3(doc, "2.2.5. Nhóm E — Phân hệ Quản trị Hệ thống Admin Control Center (UC-19 đến UC-26)")
    add_styled_table(
        doc,
        "Bảng 2.7: Đặc tả chi tiết Nhóm E (UC-19 đến UC-26)",
        ["Mã UC", "Tên Use Case & Route", "Luồng chính & Tác động hệ thống"],
        [
            ["UC-19", "Dashboard KPI & System Overview (/admin/dashboard, /overview)", "Thống kê doanh thu, đơn hàng, top sản phẩm bán chạy, cảnh báo tồn kho thấp và kiểm tra trạng thái sẵn sàng của 3 cổng tích hợp (VietQR, SePay, Gemini)."],
            ["UC-20", "Quản lý Người dùng & Customer 360° (/admin/users)", "Tìm kiếm/lọc theo vai trò, đổi quyền customer/seller/admin, khóa/mở khóa tài khoản (chặn sửa/xóa Super Admin gốc), xem hộp thoại Customer 360° (tổng đơn, chi tiêu, sổ địa chỉ, hạng VIP)."],
            ["UC-21", "Quản lý Danh mục (/admin/categories)", "Tạo/sửa/ẩn-hiện danh mục, sắp xếp thứ tự hiển thị và mở CategoryProductsDialog để gán hoặc gỡ nhanh sản phẩm khỏi danh mục."],
            ["UC-22", "Quản lý Hóa đơn VAT (/admin/invoices)", "Lọc các đơn có yêu cầu xuất hóa đơn GTGT (MST, tên công ty, địa chỉ, email), cấp số hóa đơn và đánh dấu đã phát hành (kèm ghi audit_logs)."],
            ["UC-23", "Quản lý Cửa hàng / Chi nhánh (/admin/stores)", "CRUD danh sách cửa hàng/chi nhánh (tên, Hub Code, SĐT, địa chỉ, người quản lý), hỗ trợ xóa mềm và khôi phục."],
            ["UC-24", "Can thiệp khẩn cấp Break-Glass (/admin/break-glass)", "Công cụ DEFCON-1 cho phép cưỡng chế giá bán (định dạng hàng nghìn), điều chỉnh tồn kho không giới hạn trần Seller và ép chuyển trạng thái đơn ngoại lệ; bắt buộc nhập lý do và ghi Diff Payload vào audit_logs."],
            ["UC-25", "Quản trị Nội dung & Tuyển dụng (/admin/content)", "Biên tập nội dung Giới thiệu, Cam kết, Footer động và CRUD tin tuyển dụng (careers) kèm danh sách yêu cầu tích xanh/loại trừ."],
            ["UC-26", "Cấu hình 6 khối & Audit Logs (/admin/settings, /audit-logs)", "Cấu hình Store/VietQR, Operations, Voucher, Vùng giao hàng (nạp nhanh 14 vùng chuẩn), Chatbot AI và Secrets (lưu riêng vào secrets/integrations); xem chi tiết Diff Payload trong audit_logs."],
        ],
        col_widths_cm=[1.5, 4.5, 10.0],
        font_pt=10.5,
    )

    add_h2(doc, "2.3. Phân tích 16 Yêu cầu Phi chức năng (ISO/IEC 25010)")
    add_styled_table(
        doc,
        "Bảng 2.8: Đặc tả 16 Yêu cầu Phi chức năng (NFR-01 đến NFR-16) và giải pháp đáp ứng",
        ["Nhóm chất lượng", "Mã NFR", "Ngưỡng mục tiêu & Cơ chế cài đặt thực tế"],
        [
            ["Hiệu năng", "NFR-01, 02, 15", "Tải catalog < 2s (p50 Firestore 127–132 ms); AI phản hồi 3–5s; DeferredRouteLoader tách 15 màn Seller/Admin, Branded Splash < 100ms, LRU Cache ảnh Base64 và ETag 304"],
            ["Bảo mật", "NFR-05, 07, 10, 16", "Zero-Trust firestore.rules (49 ca Emulator); sanitizeMarkdown chống XSS; tách secrets/integrations (isAdmin()), khóa settings/sepay_feed (signedIn()) & sepay_proxy.mjs; CSP + COOP + CORP + HSTS + ZAP"],
            ["Toàn vẹn & Tin cậy", "NFR-04, 08, 09, 11, 14", "Chống bán lố 2 tầng + Δavailable = Δon_hand − Δreserved; Idempotency orderId; Bắt HTTP 429 + Failover AI; UTC & hạn VietQR 15 phút; Auto-reconnect Firestore"],
            ["Tương thích & UX", "NFR-03, 12", "Single Codebase Web Desktop (>=900px) & Mobile (<600px / Android APK), đúng 1 nút Quay lại thống nhất; Guest xem catalog và hỏi AI không cần đăng nhập"],
            ["Bảo trì & DevOps", "NFR-06, 13", "Vận hành 0đ trên Firebase Spark; 154 tệp Dart < 1.000 dòng; CI/CD song song (Rules 49 + Flutter 320 + Web + APK) & Sonar Coverage 57,00%"],
        ],
        col_widths_cm=[3.2, 2.6, 10.2],
        font_pt=10.5,
    )

    add_h2(doc, "2.4. Thiết kế Luồng Nghiệp vụ Động (State Machine & Sequence Diagrams)")
    add_p(
        doc,
        "Trạng thái đơn hàng đi qua 6 bước tuần tự: pending -> confirmed -> packing -> shipped -> delivered -> completed, hoặc chuyển sang canceled nếu có lý do hủy hợp lệ. Khi đơn còn ở pending, khách có thể tự hủy và tồn kho giữ nguyên. Hệ thống chỉ giữ chỗ tồn kho (tăng stock_reserved) khi Seller bấm duyệt sang confirmed, và chỉ trừ vào tồn thực tế (stock_on_hand) lúc giao hàng thành công (delivered).",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 2.2: Biểu đồ Trạng thái vòng đời đơn hàng và 4 kịch bản Hủy / Đổi trả 7 ngày")
    add_figure_placeholder(doc, "Hình 2.3: Biểu đồ Tuần tự đặt hàng nguyên tử WriteBatch và đối soát SePay 4 kịch bản")

    add_h2(doc, "2.5. Thiết kế Cơ sở dữ liệu Cloud Firestore Chi tiết (19 Collections & 10 Indexes)")
    add_p(
        doc,
        "CSDL Cloud Firestore gồm 19 collections và subcollections chia thành 6 nhóm A–F. Bảng products được tách khỏi inventory, các khóa bí mật nằm riêng ở secrets/integrations tách biệt với settings/* công khai, và firestore.rules kiểm tra trực tiếp các bất biến toán học khi ghi dữ liệu.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 2.9: Lược đồ dữ liệu Nhóm A — Định danh, Cấu hình & Chi nhánh",
        ["Collection / Doc", "Các trường cốt lõi (Field & Kiểu dữ liệu)", "Quy tắc truy cập"],
        [
            ["users/{uid}", "email, display_name, phone, role (customer|seller|admin), is_active (bool), is_super_admin (bool), created_at", "Chính chủ đọc; chỉ Root Admin đổi quyền Admin"],
            ["users/{uid}/addresses/{addrId}", "receiver_name, phone, province, district, address_line, is_default (bool)", "Chỉ chủ tài khoản đọc/ghi"],
            ["settings/store", "name, phone, address, opening_hours, delivery_fee_flat, bank_bin, bank_account_no, bank_account_name, footer_*", "Ai cũng đọc; chỉ Admin ghi; cấm chứa key bí mật"],
            ["settings/chatbot, vouchers, operations", "enabled, model, temperature, rag_top_k, items (voucher), low_stock_threshold, allow_cod, allow_bank_transfer", "Ai cũng đọc; chỉ Admin ghi (validSettingsDoc())"],
            ["settings/sepay_feed", "transactions (array map đã lọc mã đơn DHH* và che STK/reference_number), updated_at", "Chỉ signedIn() đọc; chỉ Admin/Proxy ghi"],
            ["secrets/integrations", "sepay_api_key (string), gemini_api_key (string), updated_at", "Chỉ isAdmin() được đọc và ghi"],
            ["delivery_zones, stores, careers", "city, district, fee; name, code, manager_name, is_deleted; title, pay, requirements, status", "Admin ghi; delivery_zones/careers đọc công khai"],
        ],
        col_widths_cm=[3.8, 7.6, 4.6],
        font_pt=10.5,
    )
    add_styled_table(
        doc,
        "Bảng 2.10: Lược đồ dữ liệu Nhóm B & C — Catalog Điện tử và Kho hàng Tách biệt",
        ["Collection / Doc", "Các trường cốt lõi (Field & Kiểu dữ liệu)", "Quy tắc truy cập & Bất biến"],
        [
            ["categories/{catId}", "name (string), sort_order (int), is_active (bool)", "Đọc công khai; Seller/Admin ghi"],
            ["products/{productId}", "name, sku, price (> 0), category_id, description, image_data (<= 700KB Base64), options (array), is_available", "Cấm chứa stock_on_hand, stock_reserved, stock_available"],
            ["products/{id}/specs/{key}", "value (string <= 120 ký tự), sort_order", "Đọc công khai; Seller/Admin ghi"],
            ["inventory/{productId}", "stock_on_hand (>= 0), stock_reserved (>= 0), stock_available (>= 0), requires_admin_review (bool), updated_at", "Δavailable == Δon_hand − Δreserved; stock_reserved <= stock_on_hand"],
            ["stock_movements/{id}", "product_id, type (purchase|reserve|sale_online|release|return|adjustment), quantity (!= 0), reason, actor_id, created_at", "Chỉ create; bất biến tuyệt đối (allow update, delete: if false)"],
        ],
        col_widths_cm=[3.6, 7.6, 4.8],
        font_pt=10.5,
    )
    add_styled_table(
        doc,
        "Bảng 2.11: Lược đồ dữ liệu Nhóm D, E & F — Đơn hàng, Thanh toán, Chat & Audit Logs",
        ["Collection / Doc", "Các trường cốt lõi (Field & Kiểu dữ liệu)", "Quy tắc truy cập & Bất biến"],
        [
            ["users/{uid}/carts/active/items/{cartKey}", "product_id, quantity (> 0), selected_options (map), price_diff", "Chỉ chủ giỏ hàng đọc/ghi"],
            ["orders/{orderId}", "user_id, status (7 trạng thái), payment_method, payment_status, subtotal, delivery_fee, discount_amount, total, voucher_code, invoice_*, cancel_reason, return_requested", "total == subtotal + delivery_fee; allow delete: if false"],
            ["orders/{id}/items & history", "Snapshot product_id, name, price, quantity, options; old_status, new_status, actor_id, note, created_at", "Ghi cùng WriteBatch tạo đơn (getAfter); cấm sửa/xóa"],
            ["payments/{orderId}", "order_id, method, status (pending|paid|refunded), amount (== order.total), cod_collected_amount, collected_by, refund_reason", "docID == orderId; bắt buộc codHasProof() khi COD paid"],
            ["chat_conversations & messages", "user_id, status; role (user|model), text, created_at", "Chủ hội thoại và Admin đọc; message bất biến"],
            ["audit_logs/{logId}", "user_id, actor_email, action, target_type, target_id, reason, details (Diff Payload), created_at", "Chỉ Admin create; cấm update và delete tuyệt đối"],
        ],
        col_widths_cm=[3.8, 7.6, 4.6],
        font_pt=10.5,
    )
    add_styled_table(
        doc,
        "Bảng 2.12: Cấu hình 10 Composite Indexes trong firestore.indexes.json",
        ["STT", "Collection", "Các trường đánh chỉ mục (Fields & Order)", "Truy vấn phục vụ"],
        [
            ["1", "products", "is_available ASC, category_id ASC, sort_order ASC", "Lọc sản phẩm đang bán theo danh mục"],
            ["2", "products", "category_id ASC, price ASC", "Sắp xếp giá tăng dần trong danh mục"],
            ["3", "products", "category_id ASC, price DESC", "Sắp xếp giá giảm dần trong danh mục"],
            ["4", "orders", "user_id ASC, created_at DESC", "Danh sách đơn hàng của khách hàng"],
            ["5", "orders", "status ASC, created_at DESC", "Lọc đơn hàng theo trạng thái phía Seller"],
            ["6", "orders", "payment_method ASC, payment_status ASC, created_at ASC", "Quét tự động hủy đơn VietQR quá hạn 15 phút"],
            ["7", "orders", "invoice_required ASC, created_at DESC", "Quản lý danh sách hóa đơn VAT phía Admin"],
            ["8", "stock_movements", "product_id ASC, created_at DESC", "Tra cứu thẻ kho theo từng sản phẩm"],
            ["9", "audit_logs", "target_type ASC, created_at DESC", "Lọc nhật ký kiểm toán theo đối tượng tác động"],
            ["10", "chat_conversations", "user_id ASC, updated_at DESC", "Tải lại lịch sử hội thoại AI của người dùng"],
        ],
        col_widths_cm=[1.0, 2.8, 6.4, 5.8],
        font_pt=10.5,
    )
    add_figure_placeholder(doc, "Hình 2.4: Sơ đồ thực thể liên kết (ERD) Cloud Firestore gồm 19 Collections")

    add_h2(doc, "2.6. Kiến trúc Bảo mật firestore.rules và Giải trình Đánh đổi trên Gói Spark")
    add_styled_table(
        doc,
        "Bảng 2.13: Tổng hợp các hàm kiểm tra toàn vẹn dữ liệu và chống gian lận trong firestore.rules",
        ["Hàm / Quy tắc trong Rules", "Điều kiện cưỡng chế tại tầng Firestore Server", "Mục đích bảo mật"],
        [
            ["isRootAdminDoc()", "Chặn Sub-admin hạ quyền, khóa (is_active: false) hoặc xóa tài khoản Super Admin gốc", "Chống chiếm quyền quản trị tối cao"],
            ["validInventoryMath() & withinSellerDeltaCap()", "Bắt buộc Δavailable == Δon_hand − Δreserved, stock_reserved <= stock_on_hand, Seller chỉ đổi |Δ| <= 200", "Chống bơm ảo tồn kho và vượt trần"],
            ["validOrder() & validTransition()", "total == subtotal + delivery_fee; máy trạng thái 6 bước không cho nhảy cóc hay đảo ngược", "Toàn vẹn tài chính và luồng đơn"],
            ["customerConfirmVietQR()", "Chỉ chủ đơn bank_transfer unpaid đang pending được sửa đúng ['payment_status', 'updated_at'] sang paid", "Khóa sửa tiền/trạng thái khi xác nhận QR"],
            ["customerRequestReturn()", "Chỉ chủ đơn delivered/completed đã paid gửi yêu cầu trả hàng 1 lần kèm return_reason (1–500 ký tự)", "Bảo vệ quy trình đổi trả 7 ngày"],
            ["secrets/integrations & validSettingsDoc()", "secrets/integrations chỉ isAdmin() đọc/ghi; cấm ghi sepay_api_key/api_key/gemini_api_key vào settings/*; sepay_feed cần signedIn()", "Bảo vệ API Key và sao kê trên Spark"],
            ["allow update, delete: if false", "Áp dụng cho audit_logs, stock_movements, order items/history, chat messages", "Đảm bảo chứng cứ kiểm toán bất biến"],
        ],
        col_widths_cm=[3.8, 7.6, 4.6],
        font_pt=10.5,
    )
    add_p(
        doc,
        "Giải trình đánh đổi bảo mật trên gói Firebase Spark: Do không triển khai Cloud Functions, hai thao tác tạo đơn (validOrder) và xác nhận thanh toán VietQR (customerConfirmVietQR) được thực hiện từ client. Hệ thống giảm thiểu rủi ro sửa dữ liệu bằng ba chốt chặn: (1) validOrder ép chặt total == subtotal + delivery_fee và status == 'pending'; (2) customerConfirmVietQR chỉ cho phép sửa đúng hai trường payment_status và updated_at trên đơn của chính chủ; (3) Seller luôn kiểm tra biến động số dư thực tế trước khi duyệt đơn (pending -> confirmed), đồng thời settings/sepay_feed đã khóa quyền đọc cho signedIn(). Khi nâng cấp lên gói Blaze, toàn bộ hai thao tác này sẽ chuyển hẳn vào Cloud Functions Webhook.",
        first_line_cm=0.8,
    )

    add_h2(doc, "2.7. Thiết kế Giao diện Đáp ứng (Responsive UI/UX)")
    add_p(
        doc,
        "Giao diện dùng chung bộ màu và khoảng cách từ AppColors, AppTokens, tự co giãn theo 3 kích thước màn hình: Web Desktop (>= 900px) chia bố cục 2 cột tỷ lệ 7:5 kèm khung chat nổi; Tablet (600–899px) thu gọn thanh điều hướng; Mobile (< 600px và Android APK) chuyển thành 1 cột dọc, có thanh thao tác ghim đáy, Drawer danh mục và giữ đúng 1 nút Quay lại ở các màn con.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 2.5: Bố cục Responsive Web Desktop (>= 900px) so với Mobile (< 600px)")
