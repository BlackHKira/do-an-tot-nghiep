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

CACHE_FILE = 'scripts/verified_200_images.json'
OUTPUT_ASSETS_DIR = 'web/assets/products'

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

with open(CACHE_FILE, 'r', encoding='utf-8') as f:
    cache = json.load(f)

# 1. acer-swift-go-14-ai
proto_swift = 'c:/code/đồ án/prototype/assets/acer-swift-go-14.jpg'
with open(proto_swift, 'rb') as f:
    swift_data = f.read()
b1, b64_1 = process_image(swift_data)
b2, b64_2 = detail_crop(b1)
cache['acer-swift-go-14-ai'] = {
    'id': 'acer-swift-go-14-ai',
    'name': 'Acer Swift Go 14 AI',
    'category': 'laptop',
    'image_data': b64_1,
    'image_data_2': b64_2,
    'image_1_size': len(b1),
    'image_2_size': len(b2)
}
with open(os.path.join(OUTPUT_ASSETS_DIR, 'acer-swift-go-14-ai_1.jpg'), 'wb') as f1: f1.write(b1)
with open(os.path.join(OUTPUT_ASSETS_DIR, 'acer-swift-go-14-ai_2.jpg'), 'wb') as f2: f2.write(b2)
print('Done acer-swift-go-14-ai')

# 2. b-n-ph-m-c-corsair-k70-max-rgb-magnetic
headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'}
url = 'https://www.bing.com/images/search?q=' + urllib.parse.quote('Corsair K70 keyboard') + '&first=1&adlt=off'
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req, timeout=10) as r:
    html = r.read().decode('utf-8', errors='ignore')
turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
req2 = urllib.request.Request(turls[0], headers=headers)
with urllib.request.urlopen(req2, timeout=8) as r:
    d = r.read()
k1, kb64_1 = process_image(d)
k2, kb64_2 = detail_crop(k1)
cache['b-n-ph-m-c-corsair-k70-max-rgb-magnetic'] = {
    'id': 'b-n-ph-m-c-corsair-k70-max-rgb-magnetic',
    'name': 'Bàn phím cơ Corsair K70 MAX RGB Magnetic',
    'category': 'gaming-gear',
    'image_data': kb64_1,
    'image_data_2': kb64_2,
    'image_1_size': len(k1),
    'image_2_size': len(k2)
}
with open(os.path.join(OUTPUT_ASSETS_DIR, 'b-n-ph-m-c-corsair-k70-max-rgb-magnetic_1.jpg'), 'wb') as f1: f1.write(k1)
with open(os.path.join(OUTPUT_ASSETS_DIR, 'b-n-ph-m-c-corsair-k70-max-rgb-magnetic_2.jpg'), 'wb') as f2: f2.write(k2)
print('Done b-n-ph-m-c-corsair-k70-max-rgb-magnetic')

with open(CACHE_FILE, 'w', encoding='utf-8') as f:
    json.dump(cache, f, ensure_ascii=False, indent=2)

print(f'ALL DONE! Total in cache: {len(cache)}/200')
