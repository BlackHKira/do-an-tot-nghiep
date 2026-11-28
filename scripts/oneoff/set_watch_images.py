#!/usr/bin/env python3
"""Ghi de anh cho mot so san pham Apple Watch bi chon nham anh marketing/variant."""
import sys
sys.stdout.reconfigure(encoding='utf-8')

import hashlib
import json
import os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fetch_final_images import download, process_image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FILE = os.path.join(ROOT, 'scripts', 'final_product_images.json')
MANIFEST = os.path.join(ROOT, 'scripts', 'final_images_manifest.json')
OUT_DIR = os.path.join(ROOT, 'web', 'assets', 'products')

ITEMS = {
    'apple-watch-se-2023-40mm-gps': {
        'title': 'Apple Watch SE (2nd Gen) 40mm Midnight Aluminum',
        'source': 'https://www.bestbuy.com/site/apple-watch-se-2nd-generation-gps-cellular-40mm-aluminum-case-with-sport-band-s-m-midnight/6572877.p',
        'image_url': 'https://pisces.bbystatic.com/image2/BestBuy_US/images/products/2bd0be31-c88d-4ec1-a593-f69c36fba7e4.jpg',
    },
    'apple-watch-series-9-41mm-gps-vi-n-nh-m': {
        'title': 'Apple Watch Series 9 GPS 41mm Midnight Aluminum',
        'source': 'https://www.apple.com/shop/buy-watch/apple-watch/41mm-gps-midnight-aluminium-midnight-sport-band-s-m',
        'image_url': 'https://store.storeimages.cdn-apple.com/4982/as-images.apple.com/is/41-nc-alum-midnight-sport-band-midnight-s9?wid=2000&hei=2000&fmt=jpeg&qlt=95&.v=1693282256171',
    },
    'apple-watch-series-9-45mm-gps-vi-n-nh-m': {
        'title': 'Apple Watch Series 9 GPS 45mm Midnight Aluminum',
        'source': 'https://www.apple.com/shop/buy-watch/apple-watch/45mm-gps-midnight-aluminium-midnight-sport-band-m-l',
        'image_url': 'https://store.storeimages.cdn-apple.com/4982/as-images.apple.com/is/45-nc-alum-midnight-sport-band-midnight-s9?wid=2000&hei=2000&fmt=jpeg&qlt=95',
    },
}


def main():
    data = json.load(open(FILE, encoding='utf-8'))
    manifest = json.load(open(MANIFEST, encoding='utf-8'))
    used = {v['md5'] for v in data.values() if v['id'] not in ITEMS}
    for pid, item in ITEMS.items():
        raw = download(item['image_url'], item['source'])
        jpg, b64 = process_image(raw)
        h = hashlib.md5(jpg).hexdigest()
        if h in used:
            raise SystemExit(f'Anh trung lap: {pid}')
        used.add(h)
        data[pid].update({
            'kind': 'bing',
            'title': item['title'],
            'source': item['source'],
            'image_url': item['image_url'],
            'score': 99,
            'md5': h,
            'size': len(jpg),
            'image_data': b64,
        })
        manifest[pid] = {k: v for k, v in data[pid].items() if k != 'image_data'}
        with open(os.path.join(OUT_DIR, pid + '_1.jpg'), 'wb') as f:
            f.write(jpg)
        print(f'OK {pid} {len(jpg)//1024}KB | {item["title"]}')
    json.dump(data, open(FILE, 'w', encoding='utf-8'), ensure_ascii=False)
    json.dump(manifest, open(MANIFEST, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
