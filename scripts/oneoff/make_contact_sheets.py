# scripts/make_contact_sheets.py
# Tạo contact sheet từng danh mục để KIỂM CHỨNG ẢNH BẰNG MẮT.
#
#   python scripts/make_contact_sheets.py
#
# Kết quả: <out>/sheet_<category>.png — mỗi ô là ảnh sản phẩm + số thứ tự,
# kèm <out>/index.csv để tra số -> tên sản phẩm.
import csv
import io
import os
import sys
import time

import requests
from PIL import Image, ImageDraw, ImageFont

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.environ.get("SHEET_DIR", r"C:\Users\black\AppData\Local\Temp\opencode\sheets")
CACHE = os.path.join(OUT, "cache")
COLS = 5
CELL_W, IMG_H, LABEL_H = 250, 175, 46

os.makedirs(OUT, exist_ok=True)
os.makedirs(CACHE, exist_ok=True)


def load_products():
    path = os.path.join(BASE, "scripts", "products_full.json")
    import json

    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def fetch(url, name):
    """Tải ảnh về cache. Tên file = hash URL để đổi ảnh là tải lại, không dùng ảnh cũ."""
    import hashlib

    ext = ".jpg"
    for e in (".jpg", ".jpeg", ".png", ".webp"):
        if url.lower().split("?")[0].endswith(e):
            ext = e
            break
    dest = os.path.join(CACHE, f"{hashlib.md5(url.encode()).hexdigest()[:16]}{ext}")
    if os.path.exists(dest) and os.path.getsize(dest) > 1000:
        return dest
    headers = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/120 Safari/537.36"}
    # Wikimedia giới hạn tần suất: thử lại khi bị 429.
    import time

    for attempt in range(4):
        try:
            r = requests.get(url, headers=headers, timeout=30)
            if r.status_code == 429:
                time.sleep(5 * (attempt + 1))
                continue
            r.raise_for_status()
            if not r.headers.get("content-type", "").startswith("image/"):
                return None
            img = Image.open(io.BytesIO(r.content)).convert("RGB")
            img.save(dest, quality=88)
            return dest
        except Exception as e:
            if attempt == 3:
                print(f"  !! tai that bai {name}: {e}")
                return None
            time.sleep(3)
    return None


# Wikimedia giới hạn tần suất theo IP -> tải chậm, mỗi ảnh cách nhau 1.2s
time.sleep(1.2)


def font(size, bold=False):
    for name in (
        ["segoeuib.ttf", "arialbd.ttf"] if bold else ["segoeui.ttf", "arial.ttf"],
        ["C:/Windows/Fonts/segoeuib.ttf" if bold else "C:/Windows/Fonts/segoeui.ttf"],
    ):
        try:
            return ImageFont.truetype(name, size)
        except Exception:  # noqa: BLE001
            continue
    return ImageFont.load_default()


def main():
    products = load_products()
    by_cat = {}
    for p in products:
        by_cat.setdefault(p.get("cat", "other"), []).append(p)

    index_rows = []
    for cat, items in sorted(by_cat.items()):
        rows = (len(items) + COLS - 1) // COLS
        sheet = Image.new("RGB", (COLS * CELL_W, rows * (IMG_H + LABEL_H)), "white")
        draw = ImageDraw.Draw(sheet)
        f_label = font(12)
        f_idx = font(13, bold=True)

        for i, p in enumerate(items):
            n = i + 1
            index_rows.append([cat, n, p["id"], p["name"], p.get("image", "")])
            x = (i % COLS) * CELL_W
            y = (i // COLS) * (IMG_H + LABEL_H)

            path = fetch(p.get("image", ""), p["id"])
            if path:
                img = Image.open(path).convert("RGB")
                # cắt vuông rồi vừa khung
                side = min(img.size)
                left = (img.width - side) // 2
                top = (img.height - side) // 2
                img = img.crop((left, top, left + side, top + side)).resize((IMG_H, IMG_H))
                sheet.paste(img, (x + (CELL_W - IMG_H) // 2, y))
            else:
                draw.rectangle([x + 10, y + 10, x + CELL_W - 10, y + IMG_H - 10], outline="red", width=2)
                draw.text((x + 20, y + 60), "KHONG TAI DUOC ANH", font=f_label, fill="red")

            draw.text((x + 6, y + IMG_H + 2), f"#{n}", font=f_idx, fill="#1D4ED8")
            name = p["name"]
            if len(name) > 34:
                name = name[:33] + "…"
            draw.text((x + 6, y + IMG_H + 19), name, font=f_label, fill="#0F172A")

        out = os.path.join(OUT, f"sheet_{cat}.png")
        sheet.save(out)
        print(f"da tao {out} ({len(items)} san pham)")

    with open(os.path.join(OUT, "index.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["category", "so", "id", "name", "image"])
        w.writerows(index_rows)
    print("index.csv da luu")


if __name__ == "__main__":
    sys.exit(main())
