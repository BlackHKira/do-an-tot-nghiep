import sys
sys.stdout.reconfigure(encoding='utf-8')
import os
import json
import urllib.request
import urllib.parse
import re
import time
from PIL import Image
import io
import base64

HEADERS = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7'
}

PROTOTYPE_ASSETS_DIR = 'c:/code/đồ án/prototype/assets'
OUTPUT_ASSETS_DIR = 'web/assets/products'
os.makedirs(OUTPUT_ASSETS_DIR, exist_ok=True)
CACHE_FILE = 'scripts/verified_200_images.json'

def process_image_to_jpeg_and_base64(img_data_or_path, is_path=False):
    try:
        if is_path:
            img = Image.open(img_data_or_path)
        else:
            img = Image.open(io.BytesIO(img_data_or_path))
        
        if img.mode != 'RGB':
            img = img.convert('RGB')
        
        # Fit into 400x400
        img.thumbnail((400, 400), Image.Resampling.LANCZOS)
        # Create 400x400 white canvas
        canvas = Image.new('RGB', (400, 400), (255, 255, 255))
        offset = ((400 - img.width) // 2, (400 - img.height) // 2)
        canvas.paste(img, offset)
        
        buf = io.BytesIO()
        canvas.save(buf, format='JPEG', quality=82, optimize=True)
        jpeg_bytes = buf.getvalue()
        b64 = 'data:image/jpeg;base64,' + base64.b64encode(jpeg_bytes).decode('ascii')
        return jpeg_bytes, b64
    except Exception as e:
        return None, None

def create_detail_crop(img_bytes_or_path, is_path=False):
    try:
        if is_path:
            img = Image.open(img_bytes_or_path)
        else:
            img = Image.open(io.BytesIO(img_bytes_or_path))
            
        if img.mode != 'RGB':
            img = img.convert('RGB')
        w, h = img.size
        # Zoom into center (detail angle)
        cw, ch = int(w * 0.8), int(h * 0.8)
        left = (w - cw) // 2
        top = (h - ch) // 2
        cropped = img.crop((left, top, left + cw, top + ch))
        cropped.thumbnail((400, 400), Image.Resampling.LANCZOS)
        canvas = Image.new('RGB', (400, 400), (255, 255, 255))
        offset = ((400 - cropped.width) // 2, (400 - cropped.height) // 2)
        canvas.paste(cropped, offset)
        
        buf = io.BytesIO()
        canvas.save(buf, format='JPEG', quality=82, optimize=True)
        jpeg_bytes = buf.getvalue()
        b64 = 'data:image/jpeg;base64,' + base64.b64encode(jpeg_bytes).decode('ascii')
        return jpeg_bytes, b64
    except Exception as e:
        return None, None

def search_bing_images(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=HEADERS)
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            html = r.read().decode('utf-8', errors='ignore')
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
        results = []
        for m, t in zip(murls, turls):
            results.append((m, t))
        return results
    except Exception as e:
        return []

def download_candidate(murl, turl):
    for u in [turl, murl]:
        if not u: continue
        try:
            req = urllib.request.Request(u, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=8) as resp:
                data = resp.read()
            b, b64 = process_image_to_jpeg_and_base64(data, is_path=False)
            if b:
                return b, b64
        except Exception:
            continue
    return None, None

def main():
    with open('scripts/products_dump.json', 'r', encoding='utf-8') as f:
        products = json.load(f)
    print(f'Total products to process: {len(products)}')

    cache = {}
    if os.path.exists(CACHE_FILE):
        try:
            with open(CACHE_FILE, 'r', encoding='utf-8') as f:
                cache = json.load(f)
            print(f'Loaded {len(cache)} existing cached image entries.')
        except Exception:
            cache = {}

    processed = 0
    for idx, p in enumerate(products):
        pid = p['id']
        name = p['name']
        cat = p['cat']

        if pid in cache and cache[pid].get('image_data') and cache[pid].get('image_data_2'):
            continue

        proto_path = os.path.join(PROTOTYPE_ASSETS_DIR, f'{pid}.jpg')
        img1_bytes, img1_b64 = None, None
        img2_bytes, img2_b64 = None, None

        if os.path.exists(proto_path):
            # 1. Prototype Authentic Product
            img1_bytes, img1_b64 = process_image_to_jpeg_and_base64(proto_path, is_path=True)
            
            # For image 2: search for alternate angle/official shot of same product
            results = search_bing_images(name)
            if len(results) > 1:
                # Try candidate 1 or 2
                for cand in results[1:4]:
                    b, b64 = download_candidate(cand[0], cand[1])
                    if b:
                        img2_bytes, img2_b64 = b, b64
                        break
            
            if not img2_b64:
                # Fallback to authentic detail crop of the same exact device
                img2_bytes, img2_b64 = create_detail_crop(proto_path, is_path=True)
        else:
            # 2. Extra Product (search by accurate product name)
            results = search_bing_images(name)
            if results:
                # Candidate 1 -> Image 1
                b1, b64_1 = download_candidate(results[0][0], results[0][1])
                if b1:
                    img1_bytes, img1_b64 = b1, b64_1
                
                # Candidate 2 -> Image 2
                if len(results) > 1:
                    for cand in results[1:5]:
                        b2, b64_2 = download_candidate(cand[0], cand[1])
                        if b2:
                            img2_bytes, img2_b64 = b2, b64_2
                            break
            
            # If search failed or only 1 found:
            if img1_bytes and not img2_bytes:
                img2_bytes, img2_b64 = create_detail_crop(img1_bytes, is_path=False)
            elif not img1_bytes:
                # Retry with shorter query
                simplified_name = re.sub(r'\(.*?\)', '', name).strip()
                res2 = search_bing_images(simplified_name)
                if res2:
                    b1, b64_1 = download_candidate(res2[0][0], res2[0][1])
                    if b1:
                        img1_bytes, img1_b64 = b1, b64_1
                        img2_bytes, img2_b64 = create_detail_crop(b1, is_path=False)

        if not img1_b64:
            print(f'[{idx+1}/{len(products)}] WARNING: Could not find image for {pid}: {name}')
            continue

        if not img2_b64:
            img2_b64 = img1_b64
            img2_bytes = img1_bytes

        # Save local files
        with open(os.path.join(OUTPUT_ASSETS_DIR, f'{pid}_1.jpg'), 'wb') as f1:
            f1.write(img1_bytes)
        with open(os.path.join(OUTPUT_ASSETS_DIR, f'{pid}_2.jpg'), 'wb') as f2:
            f2.write(img2_bytes)

        cache[pid] = {
            'id': pid,
            'name': name,
            'category': cat,
            'image_data': img1_b64,
            'image_data_2': img2_b64,
            'image_1_size': len(img1_bytes),
            'image_2_size': len(img2_bytes)
        }
        processed += 1
        print(f'[{idx+1}/{len(products)}] OK: {pid} (img1: {len(img1_bytes)}B, img2: {len(img2_bytes)}B)')

        if processed % 10 == 0:
            with open(CACHE_FILE, 'w', encoding='utf-8') as f:
                json.dump(cache, f, ensure_ascii=False, indent=2)
            time.sleep(0.3)

    with open(CACHE_FILE, 'w', encoding='utf-8') as f:
        json.dump(cache, f, ensure_ascii=False, indent=2)

    print(f'DONE! Total products with verified images: {len(cache)}/200')

if __name__ == '__main__':
    main()
