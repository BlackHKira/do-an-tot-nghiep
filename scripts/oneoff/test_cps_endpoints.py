import urllib.request
import urllib.parse
import json

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Origin': 'https://cellphones.com.vn',
    'Referer': 'https://cellphones.com.vn/'
}

endpoints = [
    'https://api.cellphones.com.vn/v2/search/products?query=JBL+Boombox+3',
    'https://gw.cellphones.com.vn/eps/search/v1/products?keyword=JBL+Boombox+3',
    'https://api.cellphones.com.vn/v1/search?keyword=JBL+Boombox+3',
    'https://search.cellphones.com.vn/search?query=JBL+Boombox+3'
]

for ep in endpoints:
    try:
        req = urllib.request.Request(ep, headers=headers)
        with urllib.request.urlopen(req, timeout=5) as r:
            print("OK:", ep, "Status:", r.status)
            print("Response:", r.read()[:200])
    except Exception as e:
        print("FAIL:", ep, "->", e)
