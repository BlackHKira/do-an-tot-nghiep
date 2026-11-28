import urllib.request

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

urls = [
    ('blackview-tab-18-256gb', 'https://fdn2.gsmarena.com/vv/pics/blackview/blackview-tab18-2.jpg'),
    ('huawei-matepad-11-5s-papermatte', 'https://fdn2.gsmarena.com/vv/pics/huawei/huawei-matepad-115-s-1.jpg'),
    ('huawei-matepad-pro-13-2', 'https://fdn2.gsmarena.com/vv/pics/huawei/huawei-matepad-pro-132-1.jpg'),
    ('huawei-matepad-se-11-inch', 'https://fdn2.gsmarena.com/vv/pics/huawei/huawei-matepad-se-11-1.jpg'),
    ('ipad-air-11-inch-m2-128gb', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-air-11-2024-1.jpg'),
    ('ipad-air-13-inch-m2-128gb', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-air-13-2024-1.jpg'),
    ('ipad-gen-9-64gb-wifi', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-102-2021-1.jpg'),
    ('ipad-mini-6-64gb-wifi', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-mini-2021-1.jpg'),
    ('ipad-pro-11-inch-m4-256gb-wifi', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-pro-11-2024-1.jpg'),
    ('ipad-pro-13-inch-m4-256gb-wifi', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-ipad-pro-13-2024-1.jpg'),
    ('lenovo-legion-y700-gen-2', 'https://fdn2.gsmarena.com/vv/pics/lenovo/lenovo-legion-y700-2023-1.jpg'),
    ('asus-rog-phone-7', 'https://fdn2.gsmarena.com/vv/pics/asus/asus-rog-phone-7-1.jpg'),
    ('asus-rog-phone-8-pro', 'https://fdn2.gsmarena.com/vv/pics/asus/asus-rog-phone-8-pro-1.jpg'),
    ('google-pixel-8-128gb', 'https://fdn2.gsmarena.com/vv/pics/google/google-pixel-8-1.jpg'),
    ('apple-watch-ultra-2-gps-cellular-49mm-titan', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-watch-ultra-2-1.jpg'),
    ('apple-watch-series-9-45mm-gps-vi-n-nh-m', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-watch-series-9-1.jpg'),
    ('apple-watch-series-9-41mm-gps-vi-n-nh-m', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-watch-series-9-1.jpg'),
    ('apple-watch-se-2023-40mm-gps', 'https://fdn2.gsmarena.com/vv/pics/apple/apple-watch-se-2023-1.jpg'),
    ('amazfit-gtr-4', 'https://fdn2.gsmarena.com/vv/pics/amazfit/amazfit-gtr-4-1.jpg'),
    ('amazfit-t-rex-ultra', 'https://fdn2.gsmarena.com/vv/pics/amazfit/amazfit-t-rex-ultra-1.jpg'),
    ('amazfit-active-42mm', 'https://fdn2.gsmarena.com/vv/pics/amazfit/amazfit-active-1.jpg'),
]

for pid, u in urls:
    try:
        req = urllib.request.Request(u, headers=headers)
        with urllib.request.urlopen(req, timeout=5) as r:
            b = r.read()
        print(f"OK: {pid} ({len(b)} bytes)")
    except Exception as e:
        print(f"FAILED: {pid} -> {e}")
