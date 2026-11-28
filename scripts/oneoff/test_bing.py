import sys
sys.stdout.reconfigure(encoding='utf-8')
import urllib.request
import urllib.parse
import re
from PIL import Image
import io
import base64

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9,vi;q=0.8'
}

def search_bing_images(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        # match murl
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
        results = []
        for m, t in zip(murls, turls):
            results.append((m, t))
        return results
    except Exception as e:
        print(f'Error searching {q}: {e}')
        return []

def download_and_process_image(url_candidates):
    for u in url_candidates:
        if not u: continue
        try:
            req = urllib.request.Request(u, headers=headers)
            with urllib.request.urlopen(req, timeout=8) as resp:
                data = resp.read()
            img = Image.open(io.BytesIO(data))
            if img.mode != 'RGB':
                img = img.convert('RGB')
            # Resize fit in 400x400
            img.thumbnail((400, 400), Image.Resampling.LANCZOS)
            # Create square canvas 400x400 with white background
            canvas = Image.new('RGB', (400, 400), (255, 255, 255))
            offset = ((400 - img.width) // 2, (400 - img.height) // 2)
            canvas.paste(img, offset)
            
            buf = io.BytesIO()
            canvas.save(buf, format='JPEG', quality=82, optimize=True)
            jpeg_bytes = buf.getvalue()
            b64 = 'data:image/jpeg;base64,' + base64.b64encode(jpeg_bytes).decode('ascii')
            return jpeg_bytes, b64
        except Exception as e:
            continue
    return None, None

test_queries = [
    'Apple iMac 24 inch M3',
    'Marshall Acton III',
    'GoPro Hero 12 Black',
    'Apple Watch Ultra 2',
    'iPad Pro 11 M4'
]

for q in test_queries:
    res = search_bing_images(q)
    print(f'Query: {q} -> {len(res)} results')
    if res:
        cand = [res[0][1], res[0][0]] # try thumbnail first (very fast & reliable), then source
        b, b64 = download_and_process_image(cand)
        if b:
            print(f'  Successfully downloaded & converted! Size: {len(b)} bytes ({len(b64)} b64 chars)')
        else:
            print('  Failed to download candidates')
