#!/usr/bin/env python3
"""Lay anh DUNG model cho 200 san pham.

- 100 san pham goc: dung anh that trong prototype/assets.
- 100 san pham bo sung: tim anh bang Bing Images (async endpoint), cham diem
  theo brand/model token, tai anh goc (fallback thumbnail), cat vuong 500x500.
- Xuat base64 vao scripts/final_product_images.json de day len Firestore.

Chay thu:  python scripts/fetch_final_images.py --dry-run --only-extra --limit 10
Chay that: python scripts/fetch_final_images.py
"""
import sys
sys.stdout.reconfigure(encoding='utf-8')

import argparse
import base64
import hashlib
import html as htmlmod
import io
import json
import os
import re
import time
import unicodedata
import urllib.parse
import urllib.request

from PIL import Image, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAN = os.path.join(ROOT, 'scripts', 'restore_plan_200.json')
PROTO_DIR = r'C:\code\đồ án\prototype\assets'
OUT_DIR = os.path.join(ROOT, 'web', 'assets', 'products')
CACHE_FILE = os.path.join(ROOT, 'scripts', 'image_search_cache.json')
MANIFEST = os.path.join(ROOT, 'scripts', 'final_images_manifest.json')
RESULT_FILE = os.path.join(ROOT, 'scripts', 'final_product_images.json')

UA = ('Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36')

# Tu khoa tieng Viet chi loai / thong so -> bo khoi query model
GENERIC = {
    'man', 'hinh', 'to', 'nho', 'ban', 'phim', 'co', 'chuot', 'tai', 'nghe',
    'loa', 'bluetooth', 'camera', 'an', 'ninh', 'hanh', 'trinh', 'ngoai', 'troi',
    'may', 'anh', 'dien', 'thoai', 'dong', 'ho', 'dinh', 'vi', 'tre', 'em',
    'sac', 'nhanh', 'cu', 'cap', 'balo', 'laptop', 'chong', 'soc', 'o', 'cung',
    'the', 'nho', 'nguon', 'tan', 'nhiet', 'nuoc', 'vga', 'mainboard', 'ram',
    'webcam', 'tay', 'cam', 'ung', 'but', 'hub', 'usb', 'pc', 'gaming', 'do',
    'hoa', 'van', 'phong', 'mini', 'all', 'in', 'one', 'chinh', 'hang', 'vien',
    'nhom', 'mau', 'den', 'trang', 'xanh', 'hong', 'inch', 'ips', 'fhd', 'wqhd',
    'uhd', 'hz', 'gb', 'tb', 'ddr4', 'ddr5', 'wifi', 'gps', 'cellular', '5g',
    '4g', 'lte', 'edition', 'kit', 'combo', 'bao', 'hanh', 'gia', 're', 'moi',
    'full', 'box', 'khong', 'day', 'voi', 'cua', 'va', 'cho', 'tren', 'duoi',
    'sang', 'kem', 'tang', 'qua', 'phu', 'chuyen', 'dung', 'loai',
}

BRANDS = {
    'acer', 'asus', 'apple', 'samsung', 'xiaomi', 'redmi', 'oppo', 'vivo', 'realme',
    'sony', 'jbl', 'marshall', 'harman', 'kardon', 'anker', 'ugreen', 'logitech',
    'razer', 'corsair', 'steelseries', 'keychron', 'akko', 'aula', 'fl', 'esports',
    'benq', 'zowie', 'dell', 'lg', 'aoc', 'msi', 'gigabyte', 'nzxt', 'deepcool',
    'kingston', 'wd', 'sandisk', 'crucial', 'intel', 'amd', 'nvidia', 'gopro',
    'dji', 'insta360', 'ezviz', 'imou', 'huawei', 'lenovo', 'amazfit', 'garmin',
    'coros', 'fitbit', 'blackview', 'kindle', '8bitdo', 'ifi', 'fiio', 'benro',
    'tomtoc', 'belkin', 'baseus', 'pisen', 'elgato', 'hyperx', 'adata', 'lexar',
    'seagate', 'tuf', 'rog', 'predator', 'nitro', 'aspire', 'swift', 'ideapad',
    'thinkbook', 'legion', 'vivobook', 'zenbook', 'macbook', 'imac', 'ipad',
    'iphone', 'galaxy', 'pixel', 'matepad', 'surface', 'thinkpad', 'minisforum',
    'soundcore', 'boombox', 'charge', 'flip', 'acton', 'kilburn', 'emberton',
    'powerline', 'ganprime', 'prime', 'mobilelite', 'nuc', 'mag', 'vengeance',
    'fury', 'blackshark', 'arctis', 'kraken', 'gigantus', 'qck', 'artisan',
    'ninja', 'g-sr', 'mx', 'keys', 'master', 'hey', 'g502', 'c920', 't880ex',
    't66', 'navigator', '5075b', 'k70', 'og87', 'q1', 'f75', 'zen', 'aio',
}

STOCK_DOMAINS = (
    'shutterstock', 'istockphoto', 'dreamstime', 'alamy', 'vecteezy', 'freepik',
    'pngtree', 'cleanpng', 'seekpng', 'clipart', 'pinclipart', 'pngwing',
    'gettyimages', 'depositphotos', '123rf', 'stock.adobe', 'canstockphoto',
    'lovepik', 'pngitem', 'klipartz',
)

GOOD_DOMAINS = (
    'apple.com', 'samsung.com', 'asus.com', 'acer.com', 'dell.com', 'lg.com',
    'lenovo.com', 'huawei.com', 'xiaomi.com', 'oppo.com', 'vivo.com', 'sony.com',
    'jbl.com', 'harmanaudio.com', 'marshallheadphones.com', 'anker.com',
    'ugreen.com', 'logitech.com', 'razer.com', 'corsair.com', 'steelseries.com',
    'keychron.com', 'benq.com', 'aoc.com', 'msi.com', 'gigabyte.com', 'nzxt.com',
    'deepcool.com', 'kingston.com', 'westerndigital.com', 'sandisk.com',
    'crucial.com', 'intel.com', 'amd.com', 'nvidia.com', 'gopro.com', 'dji.com',
    'insta360.com', 'ezviz.com', 'imou.com', 'amazfit.com', 'garmin.com',
    'coros.com', 'blackview.hk', 'amazon.com', 'media-amazon.com', 'walmart.com',
    'bestbuy.com', 'bhphotovideo.com', 'newegg.com', 'rtings.com', 'theverge.com',
    'techradar.com', 'cnet.com', 'gsmarena.com', 'notebookcheck.net',
)

# Query rieng cho cac san pham de bi nham model/variant.
QUERY_OVERRIDES = {
    'pc-gaming-amd-ryzen-7-7800x3d-rtx-4070-super-32gb-1tb':
        'gaming pc Ryzen 7 7800X3D RTX 4070 Super tower',
    'pc-h-a-amd-ryzen-7-7700x-rtx-4080-32gb-1tb':
        'gaming pc Ryzen 7 7700X RTX 4080 tower',
    'lenovo-legion-y700-gen-2':
        'Lenovo Legion Y700 2023 gaming tablet',
    'garmin-fenix-7-pro-sapphire-solar':
        'Garmin Fenix 7 Pro Sapphire Solar 47mm smartwatch',
    'b-n-di-chu-t-benq-zowie-g-sr-ii':
        'BenQ ZOWIE G-SR II gaming mousepad',
    'camera-h-nh-tr-nh-gopro-hero-12-black':
        'GoPro HERO12 Black action camera product photo',
    'loa-bluetooth-anker-soundcore-motion-plus':
        'Soundcore Motion+ Bluetooth speaker product photo',
    'apple-watch-se-2023-40mm-gps':
        'Apple Watch SE GPS 40mm midnight aluminium official product image',
}


def strip_accents(s):
    s = s.replace('đ', 'd').replace('Đ', 'D')
    return ''.join(c for c in unicodedata.normalize('NFD', s)
                   if unicodedata.category(c) != 'Mn')


def norm(s):
    return re.sub(r'[^a-z0-9]+', ' ', strip_accents(s).lower()).strip()


def type_hint(name, cat):
    n = ' ' + norm(name) + ' '
    if cat == 'laptop':
        return 'laptop'
    if cat == 'pc-nguyen-bo':
        if 'mini pc' in n:
            return 'mini pc'
        if 'all in one' in n:
            return 'all in one pc'
        return 'desktop pc'
    if cat == 'dien-thoai':
        return 'smartphone'
    if cat == 'may-tinh-bang':
        return 'tablet'
    if cat == 'man-hinh':
        return 'monitor'
    if cat == 'smartwatch':
        if 'tre em' in n or 'mykid' in n:
            return 'kids smartwatch'
        return 'smartwatch'
    if cat == 'camera':
        if 'webcam' in n:
            return 'webcam'
        if 'tripod' in n or 'chan may' in n:
            return 'tripod'
        if 'dau doc' in n or 'reader' in n:
            return 'card reader'
        if 'hanh trinh' in n or 'action' in n:
            return 'action camera'
        return 'camera'
    if cat == 'am-thanh':
        if 'soundbar' in n:
            return 'soundbar'
        if 'dac' in n or 'amp' in n:
            return 'dac amp'
        if 'cap' in n or 'day' in n:
            return 'audio cable'
        if 'loa' in n:
            return 'bluetooth speaker'
        if 'tai nghe' in n:
            return 'headphones'
        return 'audio'
    if cat == 'gaming-gear':
        if 'ban phim' in n:
            return 'keyboard'
        if 'chuot' in n:
            return 'gaming mouse'
        if 'tai nghe' in n:
            return 'gaming headset'
        if 'tay cam' in n:
            return 'game controller'
        if 'deskmat' in n or 'di chuot' in n:
            return 'mousepad'
        return 'gaming accessory'
    if cat == 'phu-kien':
        if 'balo' in n:
            return 'laptop backpack'
        if 'but' in n:
            return 'stylus'
        if 'cap' in n:
            return 'cable'
        if 'sac' in n or 'gan' in n:
            return 'charger'
        if 'pin' in n or 'du phong' in n:
            return 'power bank'
        if 've sinh' in n:
            return 'cleaning kit'
        if 'ban phim' in n:
            return 'keyboard'
        return 'accessory'
    if cat == 'linh-kien-pc':
        if 'ssd' in n:
            return 'ssd'
        if 'nguon' in n:
            return 'power supply'
        if 'tan nhiet' in n:
            return 'cpu cooler'
        if 'vga' in n:
            return 'graphics card'
        if 'mainboard' in n:
            return 'motherboard'
        if 'ram' in n:
            return 'ram memory'
        return 'pc component'
    return ''


def model_tokens(name):
    """Token model: bo phan trong ngoac, phan sau '/', tu loai va thong so."""
    name = re.sub(r'\([^)]*\)', ' ', name)
    # Chi bo phan thong so sau dau "/" khi co khoang trang hai ben (PC gaming / RTX...).
    # Cac ten nhu "DAC/AMP" hay "Q27G2S/EU" la mot phan cua model, khong duoc cat.
    name = re.sub(r'\s+/\s+.*$', ' ', name)
    toks = []
    for w in norm(name).split():
        if w in GENERIC:
            continue
        if len(w) == 1 and not w.isdigit():
            continue
        if w in {'type', 'to', 'and', 'with', 'for', 'the'}:
            continue
        if w not in toks:
            toks.append(w)
    return toks


def build_query(pid, name, cat):
    if pid in QUERY_OVERRIDES:
        return QUERY_OVERRIDES[pid]
    toks = model_tokens(name)
    hint = type_hint(name, cat)
    # Vai tu khoa dac biet cho phu kien
    extra = ''
    n = ' ' + norm(name) + ' '
    if 'type c' in n and 'lightning' in n:
        extra = 'usb c to lightning'
    elif ' c to c ' in n:
        extra = 'usb c to c'
    elif 'rca' in n:
        extra = 'rca'
    q = ' '.join(toks[:10])
    if extra and extra not in q:
        q += ' ' + extra
    if hint and hint not in q:
        q += ' ' + hint
    if not q.strip():
        q = norm(name) + ' ' + hint
    return re.sub(r'\s+', ' ', q).strip()


def search_bing(query):
    url = ('https://www.bing.com/images/async?q=' + urllib.parse.quote(query) +
           '&first=1&count=35&scenario=ImageBasicHover&datsrc=N_I'
           '&layout=RowBased&mmasync=1&cc=us&setlang=en')
    req = urllib.request.Request(url, headers={
        'User-Agent': UA,
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
    })
    with urllib.request.urlopen(req, timeout=25) as r:
        body = r.read().decode('utf-8', 'ignore')
    out = []
    for tag in re.findall(r'<a[^>]*class="[^"]*iusc[^"]*"[^>]*>', body):
        m = re.search(r'\bm="([^"]+)"', tag)
        if not m:
            continue
        try:
            d = json.loads(htmlmod.unescape(m.group(1)))
        except Exception:
            continue
        if not d.get('murl'):
            continue
        out.append({
            'title': d.get('t', ''),
            'image': d.get('murl', ''),
            'thumbnail': d.get('turl', ''),
            'url': d.get('purl', ''),
            'width': d.get('mw') or 0,
            'height': d.get('mh') or 0,
        })
    return out


def score_candidate(r, toks, name, cat):
    title = norm(str(r.get('title', '')))
    text = norm(' '.join(str(r.get(k, '')) for k in ('title', 'url', 'image')))
    src = (str(r.get('url', '')) + ' ' + str(r.get('image', ''))).lower()
    if any(d in src for d in STOCK_DOMAINS):
        return -99, 'stock'
    w = int(r.get('width') or 0)
    h = int(r.get('height') or 0)
    if w and h and (w < 280 or h < 280 or w / h > 2.8 or h / w > 2.8):
        return -99, 'size'

    # Tu khoa xau theo loai san pham
    low = ' ' + title + ' '
    hard_bad = ['logo', 'icon', 'clipart', 'vector', 'watermark', 'wallpaper',
                'coloring', 'schematic', 'blueprint', 'teardown', 'disassembly',
                'package', 'box only', 'empty box', 'manual']
    if any(x in low for x in hard_bad):
        return -99, 'bad-word'

    cat = (cat or '').lower()
    type_accessory = cat in ('phu-kien',)
    device_bad = ['case', 'cover', 'skin', 'protector', 'tempered', 'sticker',
                  'replacement', 'charger', 'charging cable', 'dock', 'stand',
                  'holder', 'sleeve', 'bag', 'strap', 'band for']
    if cat in ('dien-thoai', 'may-tinh-bang', 'laptop', 'smartwatch', 'camera') and not type_accessory:
        if any(x in low for x in device_bad):
            return -99, 'accessory'
    if cat == 'pc-nguyen-bo':
        if any(x in low for x in ('graphics card', 'motherboard', 'processor',
                                  'cpu only', 'ram ', 'ssd', 'power supply',
                                  'cooler', 'case fan', 'laptop', 'prozessor')):
            return -99, 'component'
        # Anh CPU/linh kien khong phai anh cua ca bo may.
        if (' cpu' in low or low.startswith('cpu ')) and not any(
                x in low for x in ('gaming pc', 'gaming desktop', 'desktop pc',
                                   'desktop computer', ' pc tower', 'system')):
            return -99, 'cpu-photo'
    if cat == 'gaming-gear':
        pass
    if cat == 'camera':
        if any(x in low for x in ('lens only', 'tripod', 'bag', 'strap')):
            return -99, 'camera-accessory'

    def has(token):
        return re.search(r'(?<![a-z0-9])' + re.escape(token) + r'(?![a-z0-9])', text) is not None

    matched = [t for t in toks if has(t)]
    digits = [t for t in toks if any(c.isdigit() for c in t)]
    hit_digits = [t for t in digits if has(t)]
    brands = [t for t in toks if t in BRANDS]
    if brands and not any(has(b) for b in brands):
        return -99, 'brand'
    if digits and not hit_digits:
        return -99, 'no-model-number'
    ratio = len(matched) / max(1, len(toks))
    if len(toks) >= 3 and ratio < 0.5:
        return -99, 'low-match'
    s = len(matched) * 3 + len(hit_digits) * 5
    s += sum(2 for t in toks if has(t))
    if cat == 'pc-nguyen-bo' and any(
            x in low for x in ('gaming pc', 'gaming desktop', 'desktop pc',
                               'desktop computer', ' pc tower', 'system')):
        s += 8
    if any(d in src for d in GOOD_DOMAINS):
        s += 5
    # Anh A+ / marketing cua Amazon thuong la banner co chu, khong phai anh san pham.
    if '/aplus/' in src or 'aplus-media' in src or 'marketing_page' in src:
        s -= 25
    if 'bing.net' in src or 'tse' in src:
        s -= 1
    if 'review' in low:
        s += 1
    return s, ','.join(matched)


def download(url, referer='https://www.bing.com/'):
    req = urllib.request.Request(url, headers={
        'User-Agent': UA,
        'Accept': 'image/avif,image/webp,image/apng,image/*,*/*;q=0.8',
        'Referer': referer,
    })
    with urllib.request.urlopen(req, timeout=25) as r:
        data = r.read(8 * 1024 * 1024)
        ctype = r.headers.get('content-type', '')
    if len(data) < 3000:
        raise ValueError('too small')
    if ctype and not ctype.startswith('image/'):
        raise ValueError('not image: ' + ctype)
    return data


def process_image(data):
    im = Image.open(io.BytesIO(data))
    im = ImageOps.exif_transpose(im)
    if im.mode in ('RGBA', 'LA', 'P'):
        im = im.convert('RGBA')
        bg = Image.new('RGB', im.size, (255, 255, 255))
        bg.paste(im, mask=im.split()[-1])
        im = bg
    else:
        im = im.convert('RGB')
    if im.width < 200 or im.height < 200:
        raise ValueError('image too small')
    im.thumbnail((500, 500), Image.Resampling.LANCZOS)
    canvas = Image.new('RGB', (500, 500), (255, 255, 255))
    canvas.paste(im, ((500 - im.width) // 2, (500 - im.height) // 2))
    buf = io.BytesIO()
    canvas.save(buf, format='JPEG', quality=84, optimize=True, progressive=True)
    jpg = buf.getvalue()
    b64 = 'data:image/jpeg;base64,' + base64.b64encode(jpg).decode('ascii')
    return jpg, b64


def pick_candidate(results, toks, name, cat, used_hashes, dry_run):
    scored = []
    for i, r in enumerate(results[:40]):
        s, why = score_candidate(r, toks, name, cat)
        if s > -50:
            scored.append((s, -i, r, why))
    scored.sort(key=lambda x: (x[0], x[1]), reverse=True)
    for s, neg_i, r, why in scored:
        if s < 10:
            continue
        for u in (r.get('image'), r.get('thumbnail')):
            if not u:
                continue
            if dry_run:
                return ({'kind': 'bing', 'title': r.get('title', ''),
                         'source': r.get('url', ''), 'image_url': u,
                         'score': s, 'why': why}, None)
            try:
                raw = download(u, r.get('url') or 'https://www.bing.com/')
                jpg, b64 = process_image(raw)
                h = hashlib.md5(jpg).hexdigest()
                if h in used_hashes:
                    continue
                return ({'kind': 'bing', 'title': r.get('title', ''),
                         'source': r.get('url', ''), 'image_url': u,
                         'score': s, 'why': why}, (jpg, b64, h))
            except Exception:
                continue
    return None, None


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry-run', action='store_true')
    ap.add_argument('--only-extra', action='store_true')
    ap.add_argument('--only-proto', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    ap.add_argument('--start', type=int, default=0)
    ap.add_argument('--refresh', action='store_true')
    ap.add_argument('--ids', default='', help='Danh sach id, ngan cach bang dau phay')
    args = ap.parse_args()

    os.makedirs(OUT_DIR, exist_ok=True)
    plan = json.load(open(PLAN, encoding='utf-8'))
    cache = {}
    if os.path.exists(CACHE_FILE) and not args.refresh:
        try:
            cache = json.load(open(CACHE_FILE, encoding='utf-8'))
        except Exception:
            cache = {}
    manifest = json.load(open(MANIFEST, encoding='utf-8')) if os.path.exists(MANIFEST) else {}
    result = json.load(open(RESULT_FILE, encoding='utf-8')) if os.path.exists(RESULT_FILE) else {}

    todolist = []
    wanted = {x.strip() for x in args.ids.split(',') if x.strip()}
    for p in plan:
        if wanted and p['id'] not in wanted:
            continue
        is_proto = bool(p.get('isExact')) and os.path.exists(os.path.join(PROTO_DIR, p['id'] + '.jpg'))
        if args.only_extra and is_proto:
            continue
        if args.only_proto and not is_proto:
            continue
        todolist.append((p, is_proto))
    todolist = todolist[args.start:args.start + (args.limit or len(todolist))]
    print(f'Cần xử lý {len(todolist)} sản phẩm')

    used_hashes = set()
    for pid, m in result.items():
        if m.get('md5'):
            used_hashes.add(m['md5'])

    ok = fail = 0
    for idx, (p, is_proto) in enumerate(todolist, 1):
        pid, name, cat = p['id'], p['name'], p['cat']
        try:
            if is_proto:
                path = os.path.join(PROTO_DIR, pid + '.jpg')
                raw = open(path, 'rb').read()
                jpg, b64 = process_image(raw)
                h = hashlib.md5(jpg).hexdigest()
                info = {'kind': 'prototype', 'title': os.path.basename(path),
                        'source': path, 'image_url': path, 'score': 99,
                        'why': 'prototype'}
            else:
                toks = model_tokens(name)
                q = build_query(pid, name, cat)
                if args.dry_run:
                    print(f'[{idx}/{len(todolist)}] {pid}\n   Q: {q}\n   TOK: {toks}')
                entry = cache.get(pid)
                if entry is None or entry.get('query') != q or args.refresh:
                    results = search_bing(q)
                    entry = {'query': q, 'results': results}
                    cache[pid] = entry
                    time.sleep(2.2)
                    if len(cache) % 5 == 0:
                        json.dump(cache, open(CACHE_FILE, 'w', encoding='utf-8'),
                                  ensure_ascii=False, indent=1)
                results = entry.get('results', [])
                info, payload = pick_candidate(results, toks, name, cat,
                                               used_hashes, args.dry_run)
                if args.dry_run:
                    if info:
                        print(f'   -> {info["score"]:>3} | {info["title"][:100]}'
                              f'\n      {info["source"][:110]}')
                        ok += 1
                    else:
                        print('   -> KHONG TIM DUOC')
                        for r in results[:6]:
                            print('      cand:', r.get('title', '')[:90],
                                  '|', r.get('width'), r.get('height'),
                                  '|', r.get('image', '')[:80])
                        fail += 1
                    continue
                if not info:
                    print(f'[{idx}/{len(todolist)}] FAIL {pid} | {name} | Q={q}')
                    fail += 1
                    manifest[pid] = {'id': pid, 'name': name, 'kind': 'failed', 'query': q}
                    continue
                jpg, b64, h = payload

            used_hashes.add(h)
            result[pid] = {'id': pid, 'name': name, 'category': cat,
                           'kind': info['kind'], 'title': info['title'],
                           'source': info['source'], 'image_url': info['image_url'],
                           'score': info['score'], 'md5': h, 'size': len(jpg),
                           'image_data': b64}
            manifest[pid] = {k: v for k, v in result[pid].items() if k != 'image_data'}
            with open(os.path.join(OUT_DIR, pid + '_1.jpg'), 'wb') as f:
                f.write(jpg)
            ok += 1
            print(f"[{idx}/{len(todolist)}] OK {pid} ({info['kind']}) "
                  f"{len(jpg)//1024}KB | {info['title'][:70]}")
        except Exception as e:
            print(f'[{idx}/{len(todolist)}] ERROR {pid}: {e}')
            fail += 1

        if idx % 5 == 0:
            json.dump(cache, open(CACHE_FILE, 'w', encoding='utf-8'),
                      ensure_ascii=False, indent=1)
            json.dump(manifest, open(MANIFEST, 'w', encoding='utf-8'),
                      ensure_ascii=False, indent=1)
            json.dump(result, open(RESULT_FILE, 'w', encoding='utf-8'),
                      ensure_ascii=False)
            print(f'  ... đã lưu {len(result)} ảnh, {len(used_hashes)} hash duy nhất')

    if not args.dry_run:
        json.dump(cache, open(CACHE_FILE, 'w', encoding='utf-8'),
                  ensure_ascii=False, indent=1)
        json.dump(manifest, open(MANIFEST, 'w', encoding='utf-8'),
                  ensure_ascii=False, indent=1)
        json.dump(result, open(RESULT_FILE, 'w', encoding='utf-8'),
                  ensure_ascii=False)
    print(f'XONG: ok={ok} fail={fail} total_result={len(result)}')


if __name__ == '__main__':
    main()
