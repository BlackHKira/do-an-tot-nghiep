# scripts/sheet_local.py
# Tạo contact sheet từ ảnh LOCAL trong web/assets/products để kiểm tra bằng mắt.
#
#   python scripts/sheet_local.py 1        # dùng ảnh _1.jpg
#   python scripts/sheet_local.py 2        # dùng ảnh _2.jpg
#
# Kết quả: C:\Users\black\AppData\Local\Temp\opencode\sheets_local\sheet_<cat>_v<n>.png
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG_DIR = os.path.join(BASE, "web", "assets", "products")
OUT = os.environ.get("SHEET_DIR", r"C:\Users\black\AppData\Local\Temp\opencode\sheets_local")
COLS = 5
CELL_W, IMG_H, LABEL_H = 260, 190, 52

variant = sys.argv[1] if len(sys.argv) > 1 else "1"
os.makedirs(OUT, exist_ok=True)


def font(size, bold=False):
    name = "segoeuib.ttf" if bold else "segoeui.ttf"
    try:
        return ImageFont.truetype(f"C:/Windows/Fonts/{name}", size)
    except Exception:
        return ImageFont.load_default()


products = json.load(open(os.path.join(BASE, "scripts", "products_full.json"), encoding="utf-8"))
by_cat = {}
for p in products:
    by_cat.setdefault(p["cat"], []).append(p)

for cat, items in sorted(by_cat.items()):
    rows = (len(items) + COLS - 1) // COLS
    sheet = Image.new("RGB", (COLS * CELL_W, rows * (IMG_H + LABEL_H)), "white")
    draw = ImageDraw.Draw(sheet)
    f_label = font(12)
    f_idx = font(13, bold=True)

    for i, p in enumerate(items):
        n = i + 1
        x = (i % COLS) * CELL_W
        y = (i // COLS) * (IMG_H + LABEL_H)
        path = os.path.join(IMG_DIR, f"{p['id']}_{variant}.jpg")
        if os.path.exists(path):
            img = Image.open(path).convert("RGB")
            side = min(img.size)
            left = (img.width - side) // 2
            top = (img.height - side) // 2
            img = img.crop((left, top, left + side, top + side)).resize((IMG_H, IMG_H))
            sheet.paste(img, (x + (CELL_W - IMG_H) // 2, y))
        else:
            draw.rectangle([x + 10, y + 10, x + CELL_W - 10, y + IMG_H - 10], outline="red", width=2)
            draw.text((x + 20, y + 80), "THIEU ANH", font=f_label, fill="red")

        draw.text((x + 6, y + IMG_H + 2), f"#{n}", font=f_idx, fill="#1D4ED8")
        name = p["name"]
        if len(name) > 36:
            name = name[:35] + "..."
        draw.text((x + 6, y + IMG_H + 20), name, font=f_label, fill="#0F172A")

    out = os.path.join(OUT, f"sheet_{cat}_v{variant}.png")
    sheet.save(out)
    print(f"{out} ({len(items)} SP)")
