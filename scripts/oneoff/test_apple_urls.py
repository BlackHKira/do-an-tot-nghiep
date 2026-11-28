import urllib.request

urls = {
    'imac-24-m3': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/imac-24-blue-selection-hero-202310?wid=904&hei=840&fmt=jpeg&qlt=90',
    'mac-mini-m2': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/mac-mini-hero-202301?wid=904&hei=840&fmt=jpeg&qlt=90',
    'mac-studio-m2-max': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/mac-studio-select-202306?wid=904&hei=840&fmt=jpeg&qlt=90',
    'ipad-pro-11-m4': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/ipad-pro-finish-select-202405-11inch-spaceblack-wifi_FMT_WHH?wid=1280&hei=720&fmt=jpeg&qlt=90',
    'ipad-pro-13-m4': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/ipad-pro-finish-select-202405-13inch-silver-wifi_FMT_WHH?wid=1280&hei=720&fmt=jpeg&qlt=90',
    'ipad-air-11-m2': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/ipad-air-finish-select-gallery-202405-11inch-purple-wifi_FMT_WHH?wid=1280&hei=720&fmt=jpeg&qlt=90',
    'ipad-air-13-m2': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/ipad-air-finish-select-gallery-202405-13inch-blue-wifi_FMT_WHH?wid=1280&hei=720&fmt=jpeg&qlt=90',
    'pencil-pro': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/MX2D3?wid=1144&hei=1144&fmt=jpeg&qlt=90',
    'thunderbolt-4': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/MWP32?wid=1144&hei=1144&fmt=jpeg&qlt=90',
    'watch-ultra-2': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/ultra-case-unselect-gallery-1-202409_GEO_US_FMT_WHH?wid=1280&hei=720&fmt=p-jpg&qlt=80',
    'watch-s9': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/s9-case-unselect-gallery-1-202309_GEO_US_FMT_WHH?wid=1280&hei=720&fmt=p-jpg&qlt=80',
    'watch-se': 'https://store.storeimages.cdn-apple.com/1/as-images.apple.com/is/se-case-unselect-gallery-1-202309_GEO_US_FMT_WHH?wid=1280&hei=720&fmt=p-jpg&qlt=80'
}

for k, u in urls.items():
    try:
        req = urllib.request.Request(u, headers={'User-Agent': 'Mozilla/5.0'})
        with urllib.request.urlopen(req, timeout=5) as r:
            b = r.read()
        print(f"OK: {k} ({len(b)} bytes)")
    except Exception as e:
        print(f"FAIL: {k} -> {e}")
