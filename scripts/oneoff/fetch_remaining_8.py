import sys
sys.stdout.reconfigure(encoding='utf-8')
import os
import json
import urllib.request
import urllib.parse
import re
from PIL import Image
import io
import base64

HEADERS = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7'
}

OUTPUT_ASSETS_DIR = 'web/assets/products'
CACHE_FILE = 'scripts/verified_200_images.json'

def process_image(img_data):
    img = Image.open(io.BytesIO(img_data))
    if img.mode != 'RGB':
        img = img.convert('RGB')
    img.thumbnail((400, 400), Image.Resampling.LANCZOS)
    canvas = Image.new('RGB', (400, 400), (255, 255, 255))
    offset = ((400 - img.width) // 2, (400 - img.height) // 2)
    canvas.paste(img, offset)
    buf = io.BytesIO()
    canvas.save(buf, format='JPEG', quality=82, optimize=True)
    b = buf.getvalue()
    b64 = 'data:image/jpeg;base64,' + base64.b64encode(b).decode('ascii')
    return b, b64

def search_bing(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=10) as r:
        html = r.read().decode('utf-8', errors='ignore')
    turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
    murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
    return list(zip(murls, turls))

def download(urls):
    for u in urls:
        if not u: continue
        try:
            req = urllib.request.Request(u, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=8) as resp:
                data = resp.read()
            b, b64 = process_image(data)
            return b, b64
        except Exception:
            continue
    return None, None

def detail_crop(img_bytes):
    img = Image.open(io.BytesIO(img_bytes))
    w, h = img.size
    cw, ch = int(w * 0.8), int(h * 0.8)
    cropped = img.crop(((w-cw)//2, (h-ch)//2, (w+cw)//2, (h+ch)//2))
    cropped.thumbnail((400, 400), Image.Resampling.LANCZOS)
    canvas = Image.new('RGB', (400, 400), (255, 255, 255))
    canvas.paste(cropped, ((400-cropped.width)//2, (400-cropped.height)//2))
    buf = io.BytesIO()
    canvas.save(buf, format='JPEG', quality=82, optimize=True)
    b = buf.getvalue()
    b64 = 'data:image/jpeg;base64,' + base64.b64encode(b).decode('ascii')
    return b, b64

FIXES = [
    ('acer-swift-go-14-ai', 'Acer Swift Go 14 laptop', 'laptop'),
    ('apple-watch-series-9-41mm-gps-vi-n-nh-m', 'Apple Watch Series 9 41mm', 'smartwatch'),
    ('b-n-ph-m-c-corsair-k70-max-rgb-magnetic', 'Corsair K70 MAX', 'gaming-gear'),
    ('c-p-s-c-nhanh-c-to-c-ugreen-100w-b-c-d-2m', 'Ugreen 100W Type C cable', 'phu-kien'),
    ('c-s-c-nhanh-anker-735-65w-ganprime-nano-ii', 'Anker 735 65W GaN', 'phu-kien'),
    ('camera-an-ninh-xiaomi-c300-2k', 'Xiaomi Smart Camera C300', 'camera'),
    ('coros-apex-2-pro-kilian-jornet-edition', 'Coros Apex 2 Pro', 'smartwatch'),
    ('loa-bluetooth-harman-kardon-aura-studio-4', 'Harman Kardon Aura Studio 4', 'am-thanh'),
]

with open(CACHE_FILE, 'r', encoding='utf-8') as f:
    cache = json.load(f)

for pid, q, cat in FIXES:
    print(f'Fetching {pid} ({q})...')
    res = search_bing(q)
    if not res:
        print(f'  No results for {q}')
        continue
    b1, b64_1 = download([res[0][1], res[0][0]])
    b2, b64_2 = None, None
    if len(res) > 1:
        b2, b64_2 = download([res[1][1], res[1][0]])
    if not b2 and b1:
        b2, b64_2 = detail_crop(b1)
    
    if b1 and b2:
        with open(os.path.join(OUTPUT_ASSETS_DIR, f'{pid}_1.jpg'), 'wb') as f1:
            f1.write(b1)
        with open(os.path.join(OUTPUT_ASSETS_DIR, f'{pid}_2.jpg'), 'wb') as f2:
            f2.write(b2)
        cache[pid] = {
            'id': pid,
            'name': q,
            'category': cat,
            'image_data': b64_1,
            'image_data_2': b64_2,
            'image_1_size': len(b1),
            'image_2_size': len(b2)
        }
        print(f'  SUCCESS for {pid}: {len(b1)}B, {len(b2)}B')

with open(CACHE_FILE, 'w', encoding='utf-8') as f:
    json.dump(cache, f, ensure_ascii=False, indent=2)

print(f'FINAL TOTAL in cache: {len(cache)}/200')
