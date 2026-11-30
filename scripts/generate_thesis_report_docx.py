#!/usr/bin/env python3
"""
Sinh file Word Báo cáo Đồ án Tốt nghiệp (~30 trang A4) cho DHHShop,
kế thừa trực tiếp Header, Logo ĐH Thủy lợi và khối Thông tin từ:
  C:/code/đồ án/DCDATN_DangHuyHoang_2251162014.docx

Đầu ra:
  - C:/code/do-an-tot-nghiep/đề cương/Bao_Cao_DATN_DangHuyHoang_2251162014.docx
  - C:/code/đồ án/Bao_Cao_DATN_DangHuyHoang_2251162014.docx
"""

import os
import shutil
import docx
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

TEMPLATE_PATH = r"C:\code\đồ án\DCDATN_DangHuyHoang_2251162014.docx"
OUT_DE_CUONG = r"C:\code\do-an-tot-nghiep\đề cương\Bao_Cao_DATN_DangHuyHoang_2251162014.docx"
OUT_DO_AN = r"C:\code\đồ án\Bao_Cao_DATN_DangHuyHoang_2251162014.docx"

FONT_NAME = "Times New Roman"


def set_run_font(run, size_pt=13, bold=False, italic=False, color=None):
    run.font.name = FONT_NAME
    run._element.rPr.rFonts.set(qn("w:eastAsia"), FONT_NAME)
    run.font.size = Pt(size_pt)
    run.bold = bold
    run.italic = italic
    if color:
        run.font.color.rgb = color


def add_p(doc, text="", align=WD_ALIGN_PARAGRAPH.JUSTIFY, size_pt=13, bold=False, italic=False,
          space_before=0, space_after=6, line_spacing=1.25, color=None, first_line_cm=0.0):
    p = doc.add_paragraph()
    p.alignment = align
    pf = p.paragraph_format
    pf.space_before = Pt(space_before)
    pf.space_after = Pt(space_after)
    pf.line_spacing = line_spacing
    if first_line_cm:
        pf.first_line_indent = Cm(first_line_cm)
    if text:
        r = p.add_run(text)
        set_run_font(r, size_pt=size_pt, bold=bold, italic=italic, color=color)
    return p


def add_bullet(doc, lead_bold, body_text):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    pf = p.paragraph_format
    pf.left_indent = Cm(0.75)
    pf.first_line_indent = Cm(-0.35)
    pf.space_before = Pt(0)
    pf.space_after = Pt(4)
    pf.line_spacing = 1.25
    r0 = p.add_run("- ")
    set_run_font(r0, 13, bold=False)
    if lead_bold:
        r1 = p.add_run(lead_bold)
        set_run_font(r1, 13, bold=True)
    r2 = p.add_run(body_text)
    set_run_font(r2, 13, bold=False)
    return p


def add_section_center(doc, title, page_break_before=False):
    if page_break_before:
        doc.add_page_break()
    return add_p(
        doc,
        title,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        size_pt=14,
        bold=True,
        space_before=6,
        space_after=10,
        line_spacing=1.2,
    )


def add_chapter(doc, title):
    doc.add_page_break()
    return add_p(
        doc,
        title,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        size_pt=14,
        bold=True,
        space_before=4,
        space_after=12,
        line_spacing=1.2,
    )


def add_h2(doc, title):
    return add_p(
        doc,
        title,
        align=WD_ALIGN_PARAGRAPH.LEFT,
        size_pt=13,
        bold=True,
        space_before=10,
        space_after=4,
        line_spacing=1.2,
    )


def add_h3(doc, title):
    return add_p(
        doc,
        title,
        align=WD_ALIGN_PARAGRAPH.LEFT,
        size_pt=13,
        bold=True,
        italic=True,
        space_before=6,
        space_after=3,
        line_spacing=1.2,
    )


def add_figure_placeholder(doc, caption):
    p_box = add_p(
        doc,
        f"[Khung chèn {caption}]",
        align=WD_ALIGN_PARAGRAPH.CENTER,
        size_pt=11.5,
        italic=True,
        space_before=6,
        space_after=2,
        color=RGBColor(0x47, 0x55, 0x69),
    )
    add_p(
        doc,
        caption,
        align=WD_ALIGN_PARAGRAPH.CENTER,
        size_pt=12,
        bold=True,
        italic=True,
        space_before=0,
        space_after=8,
    )
    return p_box


def set_cell_shading(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = OxmlElement("w:shd")
    shd.set(qn("w:val"), "clear")
    shd.set(qn("w:color"), "auto")
    shd.set(qn("w:fill"), fill_hex)
    tcPr.append(shd)


def set_table_borders(table):
    tblPr = table._tbl.tblPr
    borders = OxmlElement("w:tblBorders")
    for side in ("top", "left", "bottom", "right", "insideH", "insideV"):
        el = OxmlElement(f"w:{side}")
        el.set(qn("w:val"), "single")
        el.set(qn("w:sz"), "4")
        el.set(qn("w:space"), "0")
        el.set(qn("w:color"), "94A3B8")
        borders.append(el)
    tblPr.append(borders)


def add_styled_table(doc, caption, headers, rows, col_widths_cm=None, font_pt=11.5):
    if caption:
        add_p(
            doc,
            caption,
            align=WD_ALIGN_PARAGRAPH.CENTER,
            size_pt=12,
            bold=True,
            italic=True,
            space_before=6,
            space_after=4,
        )
    tbl = doc.add_table(rows=len(rows) + 1, cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    set_table_borders(tbl)

    # Header row
    hdr_cells = tbl.rows[0].cells
    for ci, h in enumerate(headers):
        hdr_cells[ci].text = ""
        set_cell_shading(hdr_cells[ci], "E2E8F0")
        p = hdr_cells[ci].paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.CENTER
        p.paragraph_format.space_before = Pt(2)
        p.paragraph_format.space_after = Pt(2)
        p.paragraph_format.line_spacing = 1.15
        r = p.add_run(h)
        set_run_font(r, size_pt=font_pt, bold=True)

    # Data rows
    for ri, row_data in enumerate(rows):
        cells = tbl.rows[ri + 1].cells
        for ci, val in enumerate(row_data):
            cells[ci].text = ""
            p = cells[ci].paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.space_before = Pt(2)
            p.paragraph_format.space_after = Pt(2)
            p.paragraph_format.line_spacing = 1.15
            r = p.add_run(str(val))
            set_run_font(r, size_pt=font_pt, bold=(ci == 0 and len(str(val)) <= 12))

    if col_widths_cm:
        for row in tbl.rows:
            for ci, w_cm in enumerate(col_widths_cm):
                row.cells[ci].width = Cm(w_cm)

    add_p(doc, "", space_before=0, space_after=4)
    return tbl


def remove_element(el):
    parent = el.getparent()
    if parent is not None:
        parent.remove(el)


def build_report():
    doc = docx.Document(TEMPLATE_PATH)

    # 1. Cập nhật tiêu đề trong Bảng Header (Table 0) từ Đề cương -> Báo cáo ĐATN
    t0 = doc.tables[0]
    for p in t0.rows[0].cells[1].paragraphs:
        for r in p.runs:
            if "BẢN TÓM TẮT ĐỀ CƯƠNG" in r.text:
                r.text = "BÁO CÁO ĐỒ ÁN TỐT NGHIỆP"
                r.bold = True

    # 2. Giữ lại Table 0 (Header + Logo ĐHTL) và P00..P07 (Thông tin đề tài & sinh viên),
    #    xóa phần nội dung đề cương cũ (P08..end và Table 1) để thay bằng nội dung Báo cáo.
    for p in list(doc.paragraphs[8:]):
        remove_element(p._element)
    for t in list(doc.tables[1:]):
        remove_element(t._element)

    # Đảm bảo style Normal chuẩn Times New Roman 13pt
    normal = doc.styles["Normal"]
    normal.font.name = FONT_NAME
    normal.font.size = Pt(13)

    # =========================================================================
    # PHẦN ĐẦU QUYỂN: TÓM TẮT, LỜI CAM ĐOAN, LỜI CẢM ƠN, TỪ VIẾT TẮT
    # =========================================================================
    add_section_center(doc, "TÓM TẮT ĐỒ ÁN")
    add_p(
        doc,
        "Trong bối cảnh thương mại điện tử phát triển mạnh mẽ, nhu cầu mua sắm các thiết bị điện tử và linh kiện công nghệ trực tuyến ngày càng tăng cao. Tuy nhiên, khách hàng thường gặp khó khăn khi phải tra cứu thông số kỹ thuật phức tạp, lựa chọn biến thể cấu hình phù hợp nhu cầu và nhận tư vấn kịp thời, trong khi các cửa hàng bán lẻ vừa và nhỏ lại gặp rào cản về chi phí hạ tầng máy chủ khi muốn triển khai nhanh một hệ thống bán hàng hoàn chỉnh trên cả Web lẫn Di động.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Đồ án tập trung xây dựng hệ thống thương mại điện tử bán hàng đồ điện tử đa nền tảng DHHShop bằng Flutter (Single Codebase cho Web Desktop, Mobile Web và Android) trên kiến trúc Backend-as-a-Service (Firebase Authentication, Cloud Firestore, Firestore Security Rules) kết hợp Trợ lý AI tư vấn khách hàng theo mô hình RAG (Google Gemini API + dữ liệu sản phẩm và tồn kho thực tế), thanh toán VietQR EMVCo đối soát tự động qua SePay và quy trình DevSecOps CI/CD tự động trên GitHub Actions. Kết quả thực nghiệm đạt 320/320 ca kiểm thử Flutter (0 ca bỏ qua), 49/49 ca kiểm thử bảo mật Firestore Rules trên Local Emulator, độ phủ mã nguồn 57,07% (đo bằng Sonar/lcov), toàn bộ 154 tệp mã nguồn Dart dưới 1.000 dòng và vận hành ổn định ở tải đồng thời 50 người dùng ảo (VU) với tỷ lệ thành công 100%.",
        first_line_cm=0.8,
    )

    add_section_center(doc, "LỜI CAM ĐOAN", page_break_before=True)
    add_p(
        doc,
        "Tôi xin cam đoan toàn bộ nội dung trong quyển Báo cáo Đồ án Tốt nghiệp với đề tài “Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng” là kết quả nghiên cứu, thiết kế và lập trình nghiêm túc của bản thân dưới sự hướng dẫn của TS. Đỗ Oanh Cường. Các số liệu kiểm thử, kết quả đo đạc và mã nguồn trình bày trong báo cáo đều trung thực, được trích xuất trực tiếp từ hệ thống DHHShop đang vận hành và chưa từng được sao chép trái phép từ bất kỳ công trình nào khác.",
        first_line_cm=0.8,
    )
    add_p(doc, "Hà Nội, tháng 11 năm 2026", align=WD_ALIGN_PARAGRAPH.RIGHT, italic=True, space_before=12)
    add_p(doc, "Sinh viên thực hiện\nĐặng Huy Hoàng", align=WD_ALIGN_PARAGRAPH.RIGHT, bold=True, space_after=16)

    add_section_center(doc, "LỜI CẢM ƠN")
    add_p(
        doc,
        "Trước tiên, em xin gửi lời cảm ơn chân thành tới Ban Giám hiệu Trường Đại học Thủy lợi, Ban Chủ nhiệm Khoa Công nghệ Thông tin cùng các thầy cô Bộ môn Hệ thống Thông tin đã tận tình giảng dạy và trang bị cho em nền tảng kiến thức vững chắc trong suốt quá trình học tập tại trường.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Đặc biệt, em xin bày tỏ lòng biết ơn sâu sắc tới TS. Đỗ Oanh Cường — Giảng viên hướng dẫn đã trực tiếp định hướng kiến trúc hệ thống, chỉ ra các lỗ hổng kỹ thuật quan trọng và tận tình góp ý chi tiết để em hoàn thiện cả sản phẩm phần mềm lẫn quyển báo cáo đồ án này.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Cuối cùng, em xin cảm ơn gia đình và bạn bè đã luôn động viên, hỗ trợ tinh thần để em hoàn thành tốt Đồ án Tốt nghiệp.",
        first_line_cm=0.8,
    )

    add_section_center(doc, "DANH MỤC TỪ VIẾT TẮT", page_break_before=True)
    add_styled_table(
        doc,
        None,
        ["Từ viết tắt", "Thuật ngữ tiếng Anh", "Giải thích tiếng Việt"],
        [
            ["BaaS", "Backend-as-a-Service", "Dịch vụ hậu đài đám mây (Firebase)"],
            ["CEL", "Common Expression Language", "Ngôn ngữ biểu thức dùng trong Firestore Security Rules"],
            ["CI/CD", "Continuous Integration / Delivery", "Tích hợp liên tục và triển khai tự động"],
            ["COD", "Cash on Delivery", "Thanh toán tiền mặt khi nhận hàng"],
            ["DAST / SAST", "Dynamic / Static App Security Testing", "Kiểm thử bảo mật động (ZAP) và phân tích tĩnh (Sonar)"],
            ["EMVCo", "Europay, Mastercard, and Visa", "Chuẩn dữ liệu mã QR thanh toán liên ngân hàng Napas 24/7"],
            ["LLM", "Large Language Model", "Mô hình ngôn ngữ lớn (Google Gemini)"],
            ["NFR", "Non-Functional Requirement", "Yêu cầu phi chức năng"],
            ["RAG", "Retrieval-Augmented Generation", "Sinh câu trả lời kết hợp truy xuất tri thức thực tế"],
            ["RBAC", "Role-Based Access Control", "Kiểm soát truy cập dựa trên vai trò"],
            ["SPA", "Single Page Application", "Ứng dụng web đơn trang"],
            ["UC", "Use Case", "Ca sử dụng mô tả nghiệp vụ hệ thống"],
            ["VAT", "Value-Added Tax", "Thuế giá trị gia tăng / Hóa đơn điện tử"],
            ["VU", "Virtual User", "Người dùng ảo trong kiểm thử chịu tải"],
        ],
        col_widths_cm=[3.2, 6.2, 6.6],
        font_pt=11.5,
    )

    # =========================================================================
    # MỞ ĐẦU
    # =========================================================================
    add_section_center(doc, "MỞ ĐẦU", page_break_before=True)
    add_h2(doc, "1. Tính cấp thiết của đề tài")
    add_p(
        doc,
        "Kinh doanh thiết bị điện tử và linh kiện công nghệ có đặc thù riêng so với hàng tiêu dùng phổ thông: mỗi sản phẩm có nhiều biến thể (màu sắc, dung lượng, cấu hình), giá trị đơn hàng cao, yêu cầu giữ chỗ tồn kho chính xác để tránh bán vượt tồn (overselling), hỗ trợ xuất hóa đơn VAT điện tử và nhu cầu tư vấn cấu hình tức thì. Đối với các cửa hàng vừa và nhỏ, việc tự xây dựng và duy trì hạ tầng máy chủ truyền thống thường tốn kém chi phí vận hành.",
        first_line_cm=0.8,
    )
    add_p(
        doc,
        "Sự kết hợp giữa Flutter (phát triển đa nền tảng Web và Di động từ một mã nguồn duy nhất), Firebase (BaaS thời gian thực miễn phí ở gói Spark) và Google Gemini API (trợ lý AI tư vấn theo dữ liệu thực tế) mang lại hướng tiếp cận gọn nhẹ, hiệu quả và dễ mở rộng. Xuất phát từ nhu cầu thực tiễn đó, đề tài “Xây dựng ứng dụng bán hàng đồ điện tử đa nền tảng bằng Flutter tích hợp Chatbot tư vấn khách hàng” (DHHShop) được lựa chọn thực hiện.",
        first_line_cm=0.8,
    )

    add_h2(doc, "2. Mục tiêu nghiên cứu")
    add_bullet(doc, "Mục tiêu 1 — Ứng dụng đa nền tảng Flutter: ", "Xây dựng đầy đủ giao diện đáp ứng (Web Desktop, Mobile Web và Android) từ một codebase cho toàn bộ luồng mua sắm, giỏ hàng, tách biệt Mua ngay, thu cũ đổi mới và theo dõi đơn hàng.")
    add_bullet(doc, "Mục tiêu 2 — Cơ sở dữ liệu & Bảo mật Firebase: ", "Thiết kế CSDL Cloud Firestore thời gian thực, phân quyền 3 vai trò (Customer, Seller, Admin) và khóa chặt toàn vẹn dữ liệu bằng Firestore Security Rules.")
    add_bullet(doc, "Mục tiêu 3 — Chatbot AI tư vấn (LLM + RAG): ", "Tích hợp Google Gemini kết hợp truy xuất tri thức sản phẩm và tồn kho thực tế nhằm tư vấn chính xác, chống ảo giác và hỗ trợ chuyển đổi model dự phòng khi gặp lỗi.")
    add_bullet(doc, "Mục tiêu 4 — Tự động hóa DevSecOps CI/CD: ", "Thiết lập pipeline GitHub Actions chạy song song kiểm thử Security Rules, Flutter Test, đóng gói Web/Android APK và quét bảo mật Sonar/OWASP ZAP.")

    add_h2(doc, "3. Đối tượng, phạm vi và phương pháp nghiên cứu")
    add_p(
        doc,
        "Hệ thống phục vụ 3 nhóm người dùng chính: Khách hàng (Customer & Khách vãng lai), Nhân viên bán hàng (Seller) và Quản trị viên (Admin), chạy đồng thời trên nền tảng Web (Chrome/Edge Desktop >= 900px, Mobile Browser < 600px) và Android APK. Phương pháp nghiên cứu kết hợp khảo sát nghiệp vụ thực tế, phân tích thiết kế hướng đối tượng UML (26 Use Case), phát triển lặp (Iterative) theo Git Branch/PR và kiểm thử đa tầng (Unit, Widget, Emulator Rules, E2E và Load Test).",
        first_line_cm=0.8,
    )

    # =========================================================================
    # CHƯƠNG 1
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 1: TỔNG QUAN BÀI TOÁN VÀ CƠ SỞ LÝ THUYẾT")

    add_h2(doc, "1.1. Khảo sát bài toán thực tế kinh doanh đồ điện tử (DHHShop)")
    add_p(
        doc,
        "Qua khảo sát quy trình bán hàng tại các cửa hàng bán lẻ thiết bị công nghệ (điện thoại, laptop, máy tính bảng, linh kiện PC và phụ kiện), bài toán đặt ra 5 yêu cầu nghiệp vụ cốt lõi: (1) quản lý sản phẩm nhiều biến thể kèm thông số kỹ thuật; (2) đồng bộ tồn kho chặt chẽ giữa lúc khách đặt đơn và lúc nhân viên duyệt xuất kho; (3) tính phí vận chuyển linh hoạt theo 63 Tỉnh/Thành phố Việt Nam; (4) hỗ trợ thanh toán chuyển khoản VietQR tự động đối soát; và (5) tư vấn nhanh cấu hình/chính sách cho khách hàng 24/7.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 1.1: So sánh giải pháp bán hàng truyền thống và hệ thống DHHShop",
        ["Tiêu chí", "Quy trình truyền thống / Web tĩnh", "Hệ thống DHHShop đề xuất"],
        [
            ["Nền tảng vận hành", "Tách rời mã nguồn Web và App Mobile", "Single Codebase Flutter cho Web Desktop, Mobile Web & Android"],
            ["Kiểm soát tồn kho", "Dễ âm kho khi nhiều khách đặt cùng lúc", "Chống overselling 2 tầng + Bất biến toán học trong Rules"],
            ["Thanh toán chuyển khoản", "Kiểm tra ảnh chụp thủ công, dễ giả mạo", "Mã VietQR EMVCo động + Đối soát tự động SePay 4 kịch bản"],
            ["Tư vấn khách hàng", "Phụ thuộc nhân viên trực chat giờ hành chính", "Chatbot AI Gemini + RAG dữ liệu tồn kho thực tế 24/7"],
            ["Chi phí hạ tầng", "Thuê VPS/Server cố định hàng tháng", "Vận hành 0đ trên gói Firebase Spark, sẵn sàng nâng cấp Blaze"],
        ],
        col_widths_cm=[3.8, 5.8, 6.4],
    )

    add_h2(doc, "1.2. Kiến trúc Backend-as-a-Service (BaaS) và Google Firebase")
    add_p(
        doc,
        "Mô hình Backend-as-a-Service (BaaS) cho phép ứng dụng client giao tiếp trực tiếp với các dịch vụ đám mây được quản lý sẵn thay vì xây dựng máy chủ trung gian truyền thống. Trong DHHShop, Google Firebase đảm nhiệm 3 trụ cột:",
        first_line_cm=0.8,
    )
    add_bullet(doc, "Firebase Authentication: ", "Cung cấp xác thực Email/Mật khẩu, khôi phục mật khẩu qua liên kết oobCode và quản lý phiên đăng nhập an toàn.")
    add_bullet(doc, "Cloud Firestore: ", "Cơ sở dữ liệu NoSQL hướng tài liệu hỗ trợ đồng bộ thời gian thực (Realtime Snapshot) và thao tác ghi nguyên tử WriteBatch (gồm orders, items, history và cập nhật giỏ hàng trong một giao dịch duy nhất).")
    add_bullet(doc, "Firestore Security Rules (CEL): ", "Đóng vai trò tầng kiểm soát truy cập Zero-Trust duy nhất phía máy chủ trên gói Spark, kiểm tra quyền theo vai trò RBAC, tính bất biến của dữ liệu kiểm toán và các ràng buộc toán học trên tồn kho.")
    add_figure_placeholder(doc, "Hình 1.1: Sơ đồ kiến trúc tổng thể hệ thống DHHShop trên nền tảng Firebase BaaS")

    add_h2(doc, "1.3. Phát triển đa nền tảng với Flutter, Riverpod 3 và GoRouter")
    add_p(
        doc,
        "Flutter biên dịch mã nguồn Dart sang cả JavaScript/WebAssembly (CanvasKit) cho trình duyệt Web và mã máy ARM cho Android. Hệ thống sử dụng Riverpod 3 (Notifier, StreamProvider) để quản lý trạng thái phản ứng tách biệt khỏi giao diện, kết hợp GoRouter và RouteGuardPolicy để bảo vệ các tuyến đường theo vai trò. Đặc biệt, kỹ thuật Deferred Loading (DeferredRouteLoader) được áp dụng để tách toàn bộ 15 màn hình của Seller và Admin khỏi gói tải ban đầu của khách hàng.",
        first_line_cm=0.8,
    )

    add_h2(doc, "1.4. Mô hình ngôn ngữ lớn Google Gemini và Kiến trúc RAG")
    add_p(
        doc,
        "Nhược điểm lớn nhất khi dùng trực tiếp mô hình ngôn ngữ lớn (LLM) trong bán hàng là hiện tượng ảo giác (Hallucination) — tự bịa giá bán hoặc sản phẩm không có trong kho. Để khắc phục, DHHShop áp dụng kiến trúc Retrieval-Augmented Generation (RAG): trước khi gọi Gemini API, dịch vụ RagKnowledgeService trích lọc từ bộ nhớ đệm sản phẩm và tồn kho thực tế (0ms) dựa trên ngân sách và từ khóa tiếng Việt không dấu, đưa vào System Prompt làm rào chắn ngữ cảnh.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 1.2: Kiến trúc Chatbot tư vấn AI kết hợp RAG và Multi-Model Failover")

    add_h2(doc, "1.5. Chuẩn VietQR EMVCo, đối soát SePay và quy trình DevSecOps")
    add_p(
        doc,
        "Mã thanh toán được sinh động theo chuẩn Napas 24/7 (EMVCo TLV kèm mã kiểm tra CRC16-CCITT) chứa chính xác số tiền và mã đơn hàng. Kết hợp với SePay API v2 (qua lớp proxy CORS scripts/sepay_proxy.mjs và kênh settings/sepay_feed), hệ thống tự động đối soát trạng thái chuyển khoản trong cửa sổ 15 phút. Toàn bộ quy trình phát triển được bảo vệ bởi pipeline GitHub Actions chạy song song kiểm thử Rules, Flutter Test, Sonar Coverage và OWASP ZAP.",
        first_line_cm=0.8,
    )

    # =========================================================================
    # CHƯƠNG 2
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 2: PHÂN TÍCH VÀ THIẾT KẾ HỆ THỐNG")

    add_h2(doc, "2.1. Phân tích yêu cầu chức năng và phi chức năng")
    add_p(
        doc,
        "Hệ thống được chuẩn hóa thành 26 Use Case (UC-01 đến UC-26) phân bổ cho 3 tác nhân chính (Khách hàng/Guest, Người bán Seller và Quản trị viên Admin) và 16 Yêu cầu Phi chức năng (NFR-01 đến NFR-16) theo tiêu chuẩn ISO/IEC 25010.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 2.1: Tổng hợp hệ thống 26 Use Case của DHHShop",
        ["Nhóm phân hệ", "Mã UC", "Danh sách chức năng chính", "Tác nhân"],
        [
            ["A. Xác thực & Điều hướng", "UC-01 → UC-04", "Đăng ký, Đăng nhập/Remember Me, Quên & Đặt lại MK, Đăng xuất & Route Guard", "Tất cả"],
            ["B. Storefront & AI", "UC-05 → UC-09", "Trang chủ Showcase, Danh mục/Tìm kiếm không dấu, Chi tiết SP & Thu cũ 3 bước, Trang thông tin, Chatbot AI RAG", "Guest, Customer"],
            ["C. Giỏ & Đơn hàng", "UC-10 → UC-14", "Hồ sơ/VIP & Sổ địa chỉ 63 Tỉnh/TP, Giỏ hàng & Mua ngay tách biệt, Checkout 4 tầng ship + VAT, VietQR/SePay 4 kịch bản, Theo dõi/Hủy/Trả hàng 7 ngày", "Customer"],
            ["D. Người bán (Seller)", "UC-15 → UC-18", "Xử lý đơn 6 bước & Giữ chỗ/Trừ kho, Quản lý SP/Biến thể/CSV, Tồn kho & Maker-Checker, Doanh thu & Xuất CSV", "Seller, Admin"],
            ["E. Quản trị (Admin)", "UC-19 → UC-26", "Dashboard KPI, Users & Customer 360°, Danh mục, Hóa đơn VAT, Chi nhánh, Break-Glass DEFCON-1, Tuyển dụng/Footer, Cấu hình 6 khối & Audit Logs", "Admin"],
        ],
        col_widths_cm=[3.5, 2.7, 7.3, 2.5],
    )

    add_styled_table(
        doc,
        "Bảng 2.2: Tổng hợp 16 Yêu cầu Phi chức năng trọng yếu (ISO/IEC 25010)",
        ["Nhóm chất lượng", "Mã NFR", "Tiêu chí và cơ chế đảm bảo trong hệ thống"],
        [
            ["Hiệu năng", "NFR-01, 02, 15", "Tải catalog < 2s (p50 Firestore 127–132 ms); AI phản hồi 3–5s; Deferred Loading tách màn Seller/Admin, Branded Splash < 100ms, LRU Cache ảnh"],
            ["Bảo mật", "NFR-05, 07, 10, 16", "Zero-Trust firestore.rules (49 ca Emulator); Sanitize Markdown chống XSS; Tách secrets/integrations, khóa sepay_feed & sepay_proxy.mjs; 4 OWASP Headers + CSP/CORP + ZAP"],
            ["Toàn vẹn & Tin cậy", "NFR-04, 08, 09, 11, 14", "Chống bán lố 2 tầng + Δavailable = Δon_hand − Δreserved; Idempotency orderId; Bắt HTTP 429 + Failover AI; UTC & hạn VietQR 15 phút; Auto-reconnect Firestore"],
            ["Tương thích & UX", "NFR-03, 12", "Single Codebase Web Desktop (>=900px) & Mobile (<600px / Android APK), 1 nút Quay lại thống nhất; Guest xem catalog không cần đăng nhập"],
            ["Bảo trì & DevOps", "NFR-06, 13", "Vận hành 0đ trên Firebase Spark; CI/CD song song 3 luồng + Auto-CD + Build APK + Sonar Coverage 57,07%"],
        ],
        col_widths_cm=[3.2, 2.6, 10.2],
    )

    add_h2(doc, "2.2. Mô hình hóa Use Case và Đặc tả 6 Use Case trọng tâm")
    add_figure_placeholder(doc, "Hình 2.1: Sơ đồ Use Case tổng quát hệ thống DHHShop")
    add_styled_table(
        doc,
        "Bảng 2.3: Tóm tắt đặc tả 6 Use Case cốt lõi của hệ thống",
        ["Mã UC", "Tên Use Case", "Tiền điều kiện", "Luồng chính & Hậu điều kiện cốt lõi"],
        [
            ["UC-07", "Xem chi tiết SP & Thu cũ đổi mới 3 bước", "Sản phẩm đang mở bán", "Chọn biến thể (đổi ảnh/giá); mở dialog Thu cũ 3 bước (24 thiết bị, trợ giá tối đa 2,5 triệu), lưu phiếu tradeInProvider tính số tiền bù trực tiếp; bấm Thêm giỏ hoặc Mua ngay."],
            ["UC-09", "Chatbot AI tư vấn (Gemini + RAG)", "Chatbot đang bật", "Khóa gửi tuần tự; trích lọc tối đa 100 SP + tồn kho từ cache 0ms; gọi Gemini theo chuỗi Failover (2.5-flash -> 2.0-flash -> 1.5-flash) hoặc Local Fallback; trả thẻ SP tương tác."],
            ["UC-12", "Đặt hàng Checkout & Ship 4 tầng + VAT", "Đã đăng nhập, có SP chọn", "Chọn địa chỉ 63 Tỉnh/TP -> tính phí ship 4 tầng (0đ/15k/20-25k/35k); kiểm tra tồn kho tầng 1; chạy WriteBatch nguyên tử với orderId tạo đơn pending + items + history (chưa ghi inventory)."],
            ["UC-13", "Thanh toán VietQR & Đối soát SePay", "Đơn bank_transfer unpaid", "Hiện QR động EMVCo + đếm ngược 15 phút từ created_at; đối soát SePay 4 kịch bản (chặn bấm giả, cộng dồn đổi QR bù khi thiếu, đủ, dư hoàn tiền + traceId); tự hủy quá 15 phút."],
            ["UC-15", "Xử lý đơn Seller & Giữ/Trừ kho", "Tài khoản Seller/Admin", "Duyệt pending -> confirmed (kiểm tra tầng 2, giữ chỗ stock_reserved +Q, reserve); shipped -> delivered (trừ stock_on_hand -Q, sale_online, tạo payment COD); hoàn tiền & return 7 ngày."],
            ["UC-24", "Can thiệp ngoại lệ Break-Glass", "Tài khoản Admin", "Cho phép sửa giá định dạng hàng nghìn, điều chỉnh tồn kho không giới hạn trần Seller và cưỡng chế trạng thái đơn; bắt buộc ghi vết vào audit_logs bất biến kèm Diff Payload."],
        ],
        col_widths_cm=[1.6, 3.6, 3.0, 7.8],
        font_pt=11,
    )

    add_h2(doc, "2.3. Thiết kế luồng nghiệp vụ động (Sequence & State)")
    add_p(
        doc,
        "Vòng đời đơn hàng được kiểm soát chặt chẽ bằng máy trạng thái 6 bước: pending -> confirmed -> packing -> shipped -> delivered -> completed (hoặc chuyển sang canceled kèm lý do bắt buộc). Ở giai đoạn pending, khách hàng có quyền tự hủy và tồn kho không thay đổi; chỉ khi Seller duyệt sang confirmed, hệ thống mới giữ chỗ tồn kho (stock_reserved) và khi giao thành công (delivered) mới khấu trừ tồn thực tế (stock_on_hand).",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 2.2: Biểu đồ Trạng thái vòng đời đơn hàng và Biểu đồ Tuần tự đối soát SePay 4 kịch bản")

    add_h2(doc, "2.4. Thiết kế CSDL Cloud Firestore và Bảo mật (firestore.rules)")
    add_p(
        doc,
        "CSDL gồm 19 collections và subcollections chia thành 6 nhóm (Định danh & Cấu hình, Catalog, Kho chung, Giỏ & Đơn hàng, Thanh toán, Chatbot & Kiểm toán), kèm 10 chỉ mục phức hợp (firestore.indexes.json). Điểm nhấn kiến trúc là việc tách rời bảng products khỏi inventory, tách secrets/integrations khỏi settings/* công khai và áp dụng bất biến toán học trong firestore.rules.",
        first_line_cm=0.8,
    )
    add_styled_table(
        doc,
        "Bảng 2.4: Tổng hợp các quy tắc bất biến trọng yếu trong firestore.rules (623+ dòng)",
        ["Collection / Quy tắc", "Điều kiện cưỡng chế tại tầng Firestore Server", "Mục đích bảo mật"],
        [
            ["users/{uid}", "Đăng ký chỉ nhận role == 'customer'; chỉ Root Admin (isRootAdminDoc) được sửa/xóa Admin khác", "Chống leo thang đặc quyền"],
            ["products vs inventory", "Cấm chứa stock_* trong products; inventory bắt buộc Δavailable == Δon_hand − Δreserved và stock_reserved <= stock_on_hand", "Chống bơm ảo tồn kho"],
            ["withinSellerDeltaCap()", "Seller chỉ được đổi |Δstock_on_hand| <= 200 mỗi lần; >= 20 gắn cờ Maker-Checker requires_admin_review", "Kiểm soát gian lận kho"],
            ["orders/{orderId}", "total == subtotal + delivery_fee; validTransition() 6 bước; hủy bắt buộc cancel_reason; cấm xóa đơn", "Toàn vẹn tài chính & luồng"],
            ["secrets/{docId} & settings/*", "secrets/integrations chỉ isAdmin() đọc/ghi; settings/sepay_feed yêu cầu signedIn(); validSettingsDoc() cấm ghi key vào settings/*", "Bảo vệ API Key & giao dịch trên Spark"],
            ["audit_logs & stock_movements", "allow update, delete: if false (bất biến hoàn toàn, kể cả Root Admin)", "Lưu vết kiểm toán tối cao"],
        ],
        col_widths_cm=[3.8, 7.6, 4.6],
        font_pt=11,
    )
    add_figure_placeholder(doc, "Hình 2.3: Sơ đồ thực thể liên kết (ERD) Cloud Firestore của DHHShop")

    add_h2(doc, "2.5. Thiết kế Giao diện Đáp ứng (Responsive UI/UX)")
    add_p(
        doc,
        "Giao diện tuân thủ bộ token thiết kế Stitch Tech Commerce Minimal (AppColors, AppTokens), tự động thích ứng theo 3 điểm gãy: Web Desktop (>= 900px, bố cục 2 cột Split 7:5, ChatPanel nổi), Tablet (600–899px) và Mobile (< 600px / Android APK, bố cục 1 cột dọc, thanh Bottom Bar ghim đáy, Drawer danh mục và đúng 1 thanh điều hướng Quay lại thống nhất trên mọi màn con).",
        first_line_cm=0.8,
    )

    # =========================================================================
    # CHƯƠNG 3
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 3: XÂY DỰNG VÀ TRIỂN KHAI HỆ THỐNG")

    add_h2(doc, "3.1. Tổ chức mã nguồn và Tối ưu tải ứng dụng Flutter Web")
    add_p(
        doc,
        "Mã nguồn gồm hơn 120 tệp Dart tổ chức theo Feature-first + Repository. Các màn hình lớn trên 1.800 dòng (cart_screen.dart, checkout_screen.dart, product_detail_screen.dart, admin_dashboard_screen.dart, category_screen.dart) được tách gọn bằng cơ chế Dart part / part of xuống dưới 1.500 dòng/tệp để dễ bảo trì. Về tối ưu tải Web, hệ thống dùng DeferredRouteLoader tách cụm màn Seller/Admin, Branded Instant Splash (< 100ms), tắt PWA offline-first (--pwa-strategy=none) kết hợp header chống cache và 4 OWASP Security Headers (CSP, HSTS, X-Frame-Options, CORP) trong firebase.json.",
        first_line_cm=0.8,
    )

    add_h2(doc, "3.2. Xây dựng Phân hệ Khách hàng (Storefront — Web & Mobile)")
    add_bullet(doc, "Sổ địa chỉ 63 Tỉnh/TP & Hạng VIP 4 cấp: ", "Cài đặt trong lib/core/vn_locations.dart với 63 Tỉnh/TP và 706 Quận/Huyện dạng cascading (tìm không dấu, tự xóa quận khi đổi tỉnh, phân loại Nội thành/Ngoại thành) cùng tính hạng VIP tự động từ tổng chi tiêu hợp lệ.")
    add_bullet(doc, "Định giá Thu cũ Đổi mới 3 bước: ", "Cho phép chọn 1 trong 24 thiết bị mẫu, đánh giá ngoại hình/chức năng, tính trợ giá tối đa 2.500.000đ và lưu phiếu vào tradeInProvider để trừ trực tiếp khi xem máy mới hoặc thanh toán.")
    add_bullet(doc, "Tách biệt Mua ngay & Giỏ hàng: ", "Luồng Mua ngay dùng buyNowItemProvider (/checkout?mode=buy_now, clearFromCart: false) để không cộng dồn hoặc xóa nhầm sản phẩm đang giữ trong giỏ hàng.")
    add_bullet(doc, "Checkout 4 tầng phí ship & VietQR/SePay: ", "Tự động áp phí ship (0đ nội thành 3 TP lớn, 15.000đ ngoại thành, 20.000–25.000đ đô thị loại I/vệ tinh, 35.000đ liên tỉnh). Cổng VietQR hiển thị mã QR động, đếm ngược 15 phút tự hủy và đối soát SePay 4 kịch bản thông qua lớp Proxy + settings/sepay_feed không bị chặn CORS trên Staging/Production/iPhone Safari.")
    add_figure_placeholder(doc, "Hình 3.1: Giao diện Trang chủ, Thu cũ đổi mới 3 bước, Checkout 63 Tỉnh/TP và Cổng VietQR trên Web & Mobile")

    add_h2(doc, "3.3. Xây dựng Phân hệ Nhân viên Bán hàng (Seller Module)")
    add_p(
        doc,
        "Phân hệ Seller gồm 4 màn hình chính: Quản lý sản phẩm (nén ảnh Base64 <= 700KB + LRU cache, quản lý biến thể, Import CSV), Quản lý tồn kho (nhập/điều chỉnh kèm lý do bắt buộc, cờ Maker-Checker requires_admin_review khi |Δ| >= 20 hoặc giảm kho), Xử lý đơn hàng realtime 6 bước (kiểm tra tồn kho tầng 2 validateReservableStock khi duyệt confirmed, xuất kho sale_online khi giao delivered, xác nhận hoàn tiền trả hàng 7 ngày) và Báo cáo doanh thu CSV.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.2: Giao diện Quản lý đơn hàng và Quản lý tồn kho của Seller")

    add_h2(doc, "3.4. Xây dựng Phân hệ Quản trị viên (Admin Module)")
    add_p(
        doc,
        "Phân hệ Admin cung cấp 10 màn hình điều hành: Dashboard KPI, System Overview, Quản lý người dùng & Hồ sơ Customer 360°, Danh mục, Cửa hàng, Hóa đơn VAT điện tử, Nội dung/Tuyển dụng, Cấu hình hệ thống 6 khối (tách API key vào secrets/integrations), Nhật ký kiểm toán Audit Logs (Diff Payload) và công cụ can thiệp khẩn cấp Break-Glass (DEFCON-1).",
        first_line_cm=0.8,
    )

    add_h2(doc, "3.5. Tích hợp Trợ lý AI Chatbot Tư vấn Khách hàng (Gemini + RAG)")
    add_p(
        doc,
        "RagKnowledgeService trích xuất ngữ cảnh gồm chính sách cửa hàng và tối đa 100 sản phẩm còn hàng từ cache với chi phí 0ms, ưu tiên lọc theo trần ngân sách (regex) và chấm điểm từ khóa tiếng Việt không dấu. GeminiChatService sử dụng chuỗi Multi-Model Failover chuẩn hóa (gemini-2.5-flash -> gemini-2.0-flash -> gemini-1.5-flash) để xử lý lỗi HTTP 429/503 hoặc timeout và tự động chuyển về Local RAG Fallback khi mất kết nối, giúp Chatbot luôn phản hồi ổn định kèm thẻ sản phẩm bấm mở trực tiếp.",
        first_line_cm=0.8,
    )

    add_h2(doc, "3.6. Thiết lập DevSecOps & CI/CD Tự động theo Git Tag")
    add_p(
        doc,
        "Pipeline .github/workflows/cicd.yml được thiết kế chạy song song 3 luồng ở Stage 1 ([Security Rules Emulator || Flutter Analyze & Test --concurrency=4 || Flutter Build Web]) kèm cache firebase-tools và pub-cache để rút ngắn thời gian chạy xuống ~2–3 phút. Khi Stage 1 đạt 100%, Stage 2 tự động triển khai: tag stag_* lên Staging Preview, tag prod_*/v* lên Production Live và chạy job build-apk xuất artifact app-release.apk. Ngoài ra, 2 workflow độc lập là sonar.yml (xuất báo cáo độ phủ HTML/MD trực quan) và zap.yml (OWASP ZAP Full Active Scan) hỗ trợ kiểm tra bảo mật bất kỳ lúc nào.",
        first_line_cm=0.8,
    )
    add_figure_placeholder(doc, "Hình 3.3: Sơ đồ đường ống CI/CD song song xanh và báo cáo OWASP ZAP / Sonar trên GitHub Actions")

    # =========================================================================
    # CHƯƠNG 4
    # =========================================================================
    add_chapter(doc, "CHƯƠNG 4: KIỂM THỬ, THỰC NGHIỆM VÀ ĐÁNH GIÁ KẾT QUẢ")

    add_h2(doc, "4.1. Môi trường và Chiến lược kiểm thử đa tầng")
    add_p(
        doc,
        "Hệ thống được kiểm thử khép kín qua 4 tầng: (1) Phân tích tĩnh flutter analyze; (2) Kiểm thử Unit, Widget & Integration trên Dart VM; (3) Kiểm thử Security Rules trên Firebase Local Emulator; và (4) Kiểm thử End-to-End (E2E) thực nghiệm song song giữa Web Desktop (Chrome/Edge >= 960px) và Mobile (Android Emulator / Safari iPhone < 600px) với 3 tài khoản phân quyền chuẩn.",
        first_line_cm=0.8,
    )

    add_h2(doc, "4.2. Kết quả Kiểm thử Tự động và Độ phủ Mã nguồn (Sonar Coverage)")
    add_styled_table(
        doc,
        "Bảng 4.1: Kết quả toàn bộ hệ thống kiểm thử tự động (35 Suites — 366 Ca kiểm thử)",
        ["Tầng kiểm thử", "Công cụ & Môi trường", "Số bộ (Suites)", "Kết quả thực nghiệm"],
        [
            ["1. Phân tích tĩnh (SAST)", "flutter analyze", "Toàn dự án", "0 errors, 0 warnings (No issues found!)"],
            ["2. Unit, Widget & Integration", "flutter test --concurrency=4", "34 bộ Dart", "320/320 passed, 0 failed, 0 skipped"],
            ["3. Firestore Security Rules", "Firebase Local Emulator + node --test", "9 nhóm (1 tệp)", "49/49 passed (gồm secrets/integrations & sepay_feed)"],
            ["Tổng cộng tự động hóa", "CI/CD GitHub Actions", "35 Suites", "366/366 ca Pass (100%)"],
        ],
        col_widths_cm=[4.2, 4.8, 2.5, 4.5],
    )

    add_styled_table(
        doc,
        "Bảng 4.2: Thống kê độ phủ mã nguồn đo từ lcov.info (106 tệp Dart — 57,07% toàn hệ thống)",
        ["Phân hệ (lib/...)", "Số tệp", "Dòng phủ / Tổng dòng", "Tỷ lệ Coverage"],
        [
            ["Catalog, Account, Shell, Auth (Storefront cốt lõi)", "22", "3.943 / 4.688", "81,6% – 84,8%"],
            ["Info, Chat AI RAG, Orders, Core, Cart", "34", "3.785 / 5.508", "67,8% – 70,1%"],
            ["Admin, Models, Seller", "44", "4.048 / 9.228", "41,1% – 46,1%"],
            ["Repositories (gọi SDK Firestore, kiểm chứng qua Emulator)", "6", "68 / 1.330", "5,1% (+ 47 ca Rules)"],
            ["Tổng toàn hệ thống", "106", "11.844 / 20.754", "57,07%"],
        ],
        col_widths_cm=[6.5, 1.8, 4.0, 3.7],
    )

    add_h2(doc, "4.3. Kết quả Kiểm thử E2E Đơn hàng trên Web và Mobile")
    add_styled_table(
        doc,
        "Bảng 4.3: Kết quả thực nghiệm 5 kịch bản E2E đa nền tảng (24 bước nghiệp vụ)",
        ["Mã E2E", "Kịch bản kiểm thử trọng tâm", "Kết quả Web ↔ Mobile"],
        [
            ["E2E-01", "Đặt đơn COD + Cascading 63 Tỉnh/TP + Phí ship 4 tầng + WriteBatch Idempotency", "Đạt 7/7 bước; inventory giữ nguyên ở pending"],
            ["E2E-02", "VietQR EMVCo + Voucher + VAT + SePay 4 kịch bản + Tự hủy 15 phút", "Đạt 4/4 bước; khớp tiền thật qua feed/proxy"],
            ["E2E-03", "Xử lý đơn Realtime 2 chiều (Mobile Customer ↔ Web Seller): reserve -> sale_online", "Đạt 4/4 bước; cập nhật Timeline & VIP tức thì"],
            ["E2E-04", "Hủy đơn pending (không đổi kho), hủy đơn paid (needsRefund) & Trả hàng 7 ngày", "Đạt 3/3 bước; hoàn kho & mở khóa Voucher đúng"],
            ["E2E-05", "Đồng bộ đa thiết bị & Chống tranh chấp kho 2 tầng khi stock_available = 1", "Đạt 3/3 bước; tuyệt đối không âm kho"],
        ],
        col_widths_cm=[1.8, 8.2, 6.0],
        font_pt=11,
    )

    add_h2(doc, "4.4. Kết quả Kiểm thử Chịu tải (10 → 30 → 50 VU) và Đánh giá")
    add_styled_table(
        doc,
        "Bảng 4.4: Kết quả đo chịu tải đồng thời trên Firebase Hosting & Cloud Firestore",
        ["Mức tải (VU)", "Tỷ lệ thành công", "Độ trễ trung vị Hosting (p50)", "Độ trễ trung vị Firestore (p50)"],
        [
            ["10 VU", "100%", "38 ms", "127 ms"],
            ["30 VU", "100%", "42 ms", "130 ms"],
            ["50 VU", "100%", "49 ms", "132 ms"],
        ],
        col_widths_cm=[3.2, 3.6, 4.6, 4.6],
    )
    add_p(
        doc,
        "Đối chiếu với 4 mục tiêu đã cam kết trong Bản Đề cương gốc (DCDATN_DangHuyHoang_2251162014.docx), hệ thống DHHShop đã hoàn thành 100% các mục tiêu đề ra và mở rộng thêm nhiều tính năng thực tiễn như Thu cũ đổi mới 3 bước, Sổ địa chỉ 63 Tỉnh/TP phân 4 tầng phí ship, Đối soát SePay 4 kịch bản, Maker-Checker tồn kho, Break-Glass và DevSecOps CI/CD.",
        first_line_cm=0.8,
    )

    # =========================================================================
    # KẾT LUẬN & TÀI LIỆU THAM KHẢO
    # =========================================================================
    add_chapter(doc, "KẾT LUẬN VÀ HƯỚNG PHÁT TRIỂN")
    add_h2(doc, "1. Kết luận")
    add_p(
        doc,
        "Đồ án đã xây dựng hoàn chỉnh hệ thống thương mại điện tử đa nền tảng DHHShop bằng Flutter kết hợp Firebase BaaS, Trợ lý AI Chatbot (Gemini + RAG) và thanh toán VietQR/SePay. Về mặt lý thuyết, báo cáo đã hệ thống hóa kiến trúc Serverless thick-client, ngôn ngữ CEL bảo mật dữ liệu, kỹ thuật RAG chống ảo giác và quy trình DevSecOps. Về mặt thực nghiệm, sản phẩm đã vận hành ổn định trên cả Web (Staging/Production) và Mobile, vượt qua 369/369 ca kiểm thử tự động (320 Flutter + 49 Rules) cùng 5 kịch bản E2E đa thiết bị.",
        first_line_cm=0.8,
    )

    add_h2(doc, "2. Hạn chế và Hướng phát triển")
    add_p(
        doc,
        "Do vận hành trên gói Firebase Spark (miễn phí, không triển khai Cloud Functions), việc tạo đơn hàng (validOrder) và xác nhận trạng thái thanh toán VietQR ở phía client (customerConfirmVietQR) chấp nhận đánh đổi có kiểm soát: client tự gửi tổng tiền và chuyển payment_status sang paid sau khi đối soát SePay, được bù trừ bằng các ràng buộc bất biến trong firestore.rules (total == subtotal + delivery_fee, khóa chỉ được sửa ['payment_status', 'updated_at'], settings/sepay_feed yêu cầu signedIn()) và quy trình Seller kiểm tra số dư thực tế trước khi duyệt đơn. Ngoài ra, việc lưu ảnh Base64 trong Firestore vẫn tồn tại giới hạn 1 MiB/tài liệu. Trong giai đoạn phát triển thương mại tiếp theo khi nâng cấp lên gói Firebase Blaze, hệ thống sẽ chuyển toàn bộ kiểm toán đơn hàng, webhook SePay và lệnh gọi Gemini API vào Cloud Functions kết hợp Google Cloud Secret Manager, đồng thời sử dụng Firebase Cloud Storage + CDN cho hình ảnh sản phẩm.",
        first_line_cm=0.8,
    )

    add_section_center(doc, "TÀI LIỆU THAM KHẢO")
    refs = [
        "[1] Google, Flutter Documentation (Flutter 3.47, Dart 3.13) – Build apps for any screen from a single codebase, 2026.",
        "[2] Google Firebase, Authentication, Cloud Firestore and Security Rules Documentation, 2026.",
        "[3] Google AI, Gemini API Documentation – Generative Language Model API, 2026.",
        "[4] Remi Rousselet, Riverpod 3 Documentation – Reactive Caching and Data-binding Framework for Flutter, 2026.",
        "[5] NAPAS, Quy chuẩn kỹ thuật mã VietQR theo chuẩn EMVCo QR Code Specification, 2025.",
        "[6] SePay, Tài liệu tích hợp API v2 và đối soát biến động số dư ngân hàng, 2026.",
        "[7] GitHub Inc., GitHub Actions Documentation – Automating CI/CD Workflows, 2026.",
        "[8] OWASP Foundation, OWASP Zed Attack Proxy (ZAP) & Web Security Headers Best Practices, 2026.",
    ]
    for r_txt in refs:
        add_p(doc, r_txt, align=WD_ALIGN_PARAGRAPH.JUSTIFY, size_pt=13, space_before=0, space_after=4, line_spacing=1.2)

    os.makedirs(os.path.dirname(OUT_DE_CUONG), exist_ok=True)
    doc.save(OUT_DE_CUONG)
    shutil.copy2(OUT_DE_CUONG, OUT_DO_AN)
    print(f"Saved: {OUT_DE_CUONG} ({os.path.getsize(OUT_DE_CUONG)} bytes)")
    print(f"Copied: {OUT_DO_AN}")
    print(f"Paragraphs: {len(doc.paragraphs)}, Tables: {len(doc.tables)}")


if __name__ == "__main__":
    build_report()
