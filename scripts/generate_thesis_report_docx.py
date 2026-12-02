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
import sys
import docx

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from thesis_full_data_ch1_ch2 import append_front_matter_and_ch1_ch2
from thesis_full_data_ch3_ch4 import append_ch3_ch4_and_conclusion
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

    helpers = {
        "add_p": add_p,
        "add_bullet": add_bullet,
        "add_section_center": add_section_center,
        "add_chapter": add_chapter,
        "add_h2": add_h2,
        "add_h3": add_h3,
        "add_figure_placeholder": add_figure_placeholder,
        "add_styled_table": add_styled_table,
    }
    append_front_matter_and_ch1_ch2(doc, helpers)
    append_ch3_ch4_and_conclusion(doc, helpers)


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
