#!/usr/bin/env python3
"""Chuan hoa toan bo anh ve 400x400 JPEG de doc Firestore nhe va dong nhat.

Doc scripts/final_product_images.json, ghi lai web/assets/products/<id>_1.jpg
va cap nhat base64/md5/size trong cung file.
"""
import sys
sys.stdout.reconfigure(encoding='utf-8')

import base64
import hashlib
import io
import json
import os

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILE = os.path.join(ROOT, 'scripts', 'final_product_images.json')
OUT_DIR = os.path.join(ROOT, 'web', 'assets', 'products')

SIZE = 400


def normalize(b64):
    raw = base64.b64decode(b64.split(',', 1)[-1])
    im = Image.open(io.BytesIO(raw)).convert('RGB')
    im.thumbnail((SIZE, SIZE), Image.Resampling.LANCZOS)
    canvas = Image.new('RGB', (SIZE, SIZE), (255, 255, 255))
    canvas.paste(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2))
    buf = io.BytesIO()
    canvas.save(buf, format='JPEG', quality=82, optimize=True, progressive=True)
    jpg = buf.getvalue()
    return jpg, 'data:image/jpeg;base64,' + base64.b64encode(jpg).decode('ascii')


def main():
    data = json.load(open(FILE, encoding='utf-8'))
    os.makedirs(OUT_DIR, exist_ok=True)
    hashes = {}
    total = 0
    for pid, item in data.items():
        jpg, b64 = normalize(item['image_data'])
        h = hashlib.md5(jpg).hexdigest()
        if h in hashes:
            print(f'TRUNG ANH: {pid} == {hashes[h]}')
        hashes[h] = pid
        item['image_data'] = b64
        item['md5'] = h
        item['size'] = len(jpg)
        with open(os.path.join(OUT_DIR, pid + '_1.jpg'), 'wb') as f:
            f.write(jpg)
        total += 1
    json.dump(data, open(FILE, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    sizes = [v['size'] for v in data.values()]
    print(f'Xong {total} anh | {len(hashes)} hash duy nhat | '
          f'trung binh {sum(sizes)//max(1,len(sizes))} B | max {max(sizes) if sizes else 0} B')


if __name__ == '__main__':
    main()
