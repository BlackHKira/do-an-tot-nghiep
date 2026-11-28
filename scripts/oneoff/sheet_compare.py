# scripts/sheet_compare.py
# Tạo sheet so sánh ẢNH CŨ (_1.jpg) và ẢNH MỚI (_new.jpg) để duyệt bằng mắt.
#
#   python scripts/sheet_compare.py
#
# Mỗi dòng = 2 sản phẩm, mỗi sản phẩm 2 ô: CŨ | MỚI.
# Kết quả: %TEMP%\opencode\sheets_compare\compare_<n>.png
import json
import os

from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG_DIR = os.path.join(BASE, "web", "assets", "products")
OUT = os.environ.get("SHEET_DIR", r"C:\Users\black\AppData\Local\Temp\opencode\sheets_compare")
PER_SHEET = 6  # số sản phẩm mỗi sheet
CELL_W, IMG_H, LABEL_H = 310, 230, 62
os.makedirs(OUT, exist_ok=True)


def font(size, bold=False):
    name = "segoeuib.ttf" if bold else "segoeui.ttf"
    try:
        return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)
    except Exception:
        return ImageFont.load_default()


def fit(path, w, h):
    img = Image.open(path).convert("RGB")
    img.thumbnail((w, h))
    return img


manifest = json.load(open(os.path.join(BASE, "scripts", "new_images_manifest.json"), encoding="utf-8"))
items = list(manifest.items())

f_name = font(12)
f_bold = font(12, bold=True)
f_tag = font(11)

for s in range(0, len(items), PER_SHEET):
    chunk = items[s : s + PER_SHEET]
    rows = (len(chunk) + 1) // 2
    sheet = Image.new("RGB", (4 * CELL_W, rows * (IMG_H + LABEL_H)), "white")
    d = ImageDraw.Draw(sheet)

    for i, (pid, meta) in enumerate(chunk):
        col_pair = i % 2
        row = i // 2
        x0 = col_pair * 2 * CELL_W
        y0 = row * (IMG_H + LABEL_H)

        for k, (path, tag) in enumerate(
            [
                (os.path.join(IMG_DIR, f"{pid}_1.jpg"), "CU"),
                (os.path.join(IMG_DIR, f"{pid}_new.jpg"), "MOI"),
            ]
        ):
            x = x0 + k * CELL_W
            if os.path.exists(path):
                img = fit(path, CELL_W - 12, IMG_H - 8)
                sheet.paste(img, (x + (CELL_W - img.width) // 2, y0 + (IMG_H - img.height) // 2))
            else:
                d.rectangle([x + 6, y0 + 6, x + CELL_W - 6, y0 + IMG_H - 6], outline="red", width=2)
                d.text((x + 16, y0 + 90), "THIEU ANH", font=f_name, fill="red")
            color = "#DC2626" if tag == "CU" else "#16A34A"
            d.text((x + 6, y0 + IMG_H + 2), tag, font=f_bold, fill=color)

        name = meta["name"]
        if len(name) > 44:
            name = name[:43] + "..."
        d.text((x0 + 6, y0 + IMG_H + 20), f"#{s + i + 1}  {name}", font=f_name, fill="#0F172A")
        src = f"[{meta['kind']}] {meta.get('title', '')}"
        if len(src) > 88:
            src = src[:87] + "..."
        d.text((x0 + 6, y0 + IMG_H + 38), src, font=f_tag, fill="#475569")

    out = os.path.join(OUT, f"compare_{s // PER_SHEET + 1}.png")
    sheet.save(out)
    print(out)
