# scripts/resolve_all_duplicates.py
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
import time

HEADERS = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7'
}

OUTPUT_ASSETS_DIR = 'web/assets/products'
os.makedirs(OUTPUT_ASSETS_DIR, exist_ok=True)
CACHE_FILE = 'scripts/verified_200_images.json'

def process_image(img_data):
    try:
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
    except Exception as e:
        return None, None

def detail_crop(img_bytes):
    try:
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
    except Exception:
        return None, None

def search_bing(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q + " product white background")}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        return list(zip(murls, turls))
    except Exception as e:
        print(f'Error searching {q}: {e}')
        return []

def download_candidate(urls):
    for u in urls:
        if not u: continue
        try:
            req = urllib.request.Request(u, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=8) as resp:
                data = resp.read()
            b, b64 = process_image(data)
            if b:
                return b, b64
        except Exception:
            continue
    return None, None

TARGETS = [
    ('asus-rog-phone-7', 'ASUS ROG Phone 7 gaming smartphone', 'dien-thoai'),
    ('asus-rog-phone-8-pro', 'ASUS ROG Phone 8 Pro smartphone', 'dien-thoai'),
    ('acer-swift-go-14-ai', 'Acer Swift Go 14 AI laptop silver', 'laptop'),
    ('all-in-one-apple-imac-24-inch-m3', 'Apple iMac 24 inch M3 blue All in one', 'pc-nguyen-bo'),
    ('all-in-one-asus-zen-aio-24', 'ASUS Zen AiO 24 white all in one pc', 'pc-nguyen-bo'),
    ('all-in-one-hp-pavilion-27-inch', 'HP Pavilion 27 all in one desktop pc', 'pc-nguyen-bo'),
    ('ipad-air-11-inch-m2-128gb', 'Apple iPad Air 11 inch M2 blue tablet', 'may-tinh-bang'),
    ('ipad-air-13-inch-m2-128gb', 'Apple iPad Air 13 inch M2 purple tablet', 'may-tinh-bang'),
    ('ipad-gen-9-64gb-wifi', 'Apple iPad 9th gen 10.2 inch silver', 'may-tinh-bang'),
    ('ipad-mini-6-64gb-wifi', 'Apple iPad mini 6 starlight tablet', 'may-tinh-bang'),
    ('ipad-pro-11-inch-m4-256gb-wifi', 'Apple iPad Pro 11 inch M4 space black', 'may-tinh-bang'),
    ('ipad-pro-13-inch-m4-256gb-wifi', 'Apple iPad Pro 13 inch M4 silver', 'may-tinh-bang'),
    ('kindle-scribe-16gb-k-m-b-t', 'Amazon Kindle Scribe 10.2 with Pen', 'may-tinh-bang'),
    ('u-c-th-nh-kingston-mobilelite-plus-sd', 'Kingston MobileLite Plus SD Reader USB-C', 'phu-kien'),
    ('loa-bluetooth-anker-soundcore-motion-plus', 'Anker Soundcore Motion Plus Bluetooth speaker black', 'am-thanh'),
    ('m-n-h-nh-dell-ultrasharp-u2724d-27-inch-2k-120hz', 'Dell UltraSharp U2724D monitor 27 inch', 'man-hinh'),
    ('mini-pc-asus-nuc-14-pro', 'ASUS NUC 14 Pro Mini PC black', 'pc-nguyen-bo'),
    ('mini-pc-minisforum-um780-xtx', 'Minisforum UM780 XTX Mini PC RGB', 'pc-nguyen-bo'),
    ('pc-gaming-amd-ryzen-5-7600-rtx-4060-ti-16gb-512gb', 'Gaming PC tower white fish tank RGB case', 'pc-nguyen-bo'),
    ('pc-gaming-amd-ryzen-7-7800x3d-rtx-4070-super-32gb-1tb', 'Custom Gaming PC Lian Li O11 Dynamic RGB', 'pc-nguyen-bo'),
    ('pc-gaming-intel-core-i7-13700kf-rtx-4060-ti-16gb-512gb', 'NZXT H5 Flow Black Gaming PC build', 'pc-nguyen-bo'),
    ('pc-h-a-amd-ryzen-7-7700x-rtx-4080-32gb-1tb', 'Fractal Design North wood front workstation PC', 'pc-nguyen-bo'),
    ('pc-mini-amd-ryzen-5-5500u-16gb-512gb', 'Beelink SER5 Mini PC black desktop', 'pc-nguyen-bo'),
    ('pc-v-n-ph-ng-intel-core-i5-12400-16gb-512gb', 'Dell OptiPlex Small Form Factor office PC', 'pc-nguyen-bo'),
]

with open(CACHE_FILE, 'r', encoding='utf-8') as f:
    cache = json.load(f)

for pid, q, cat in TARGETS:
    print(f'Fetching accurate image for {pid} -> "{q}"...')
    results = search_bing(q)
    if not results:
        print(f'  No results for {q}')
        continue
    
    b1, b64_1 = None, None
    b2, b64_2 = None, None
    
    # Try finding candidate 1
    for cand in results[:3]:
        b, b64 = download_candidate([cand[1], cand[0]])
        if b:
            b1, b64_1 = b, b64
            break
            
    # Try candidate 2
    if len(results) > 1:
        for cand in results[1:5]:
            b, b64 = download_candidate([cand[1], cand[0]])
            if b and b != b1:
                b2, b64_2 = b, b64
                break
                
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
        print(f'  SUCCESS: {pid} saved ({len(b1)}B, {len(b2)}B)')
    else:
        print(f'  FAILED to download for {pid}')
    time.sleep(0.3)

with open(CACHE_FILE, 'w', encoding='utf-8') as f:
    json.dump(cache, f, ensure_ascii=False, indent=2)

print('Done updating cache.')
