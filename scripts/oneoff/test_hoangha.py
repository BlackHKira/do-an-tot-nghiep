import urllib.request
import urllib.parse
import re

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def search_hoangha(q):
    url = f"https://hoanghamobile.com/tim-kiem?kwd={urllib.parse.quote(q)}"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            html = r.read().decode('utf-8', errors='ignore')
        # find product image
        # e.g. <img src="https://cdn.hoanghamobile.com/..." or class="img-product"
        imgs = re.findall(r'<div class="item">.*?<img[^>]+src=["\']([^"\']+)["\']', html, re.DOTALL)
        if not imgs:
            imgs = re.findall(r'src=["\'](https?://cdn\.hoanghamobile\.com/upload/[^"\']+)["\']', html)
        return imgs
    except Exception as e:
        print("HoangHa error:", e)
        return []

tests = [
    'JBL Boombox 3',
    'Marshall Acton III',
    'Logitech MX Master 3S',
    'Insta360 X4',
    'GoPro Hero 12 Black',
    'Kindle Scribe'
]

for t in tests:
    res = search_hoangha(t)
    print(f"=== {t} -> {len(res)} results ===")
    for u in res[:2]:
        print(" ", u)
