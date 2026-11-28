import urllib.request
import urllib.parse
import re
import json

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def search(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
        return list(zip(murls, turls))
    except Exception as e:
        print("Search error:", e)
        return []

tests = [
    'Blackview Tab 18 256GB tablet',
    'Huawei MatePad 11.5S PaperMatte tablet',
    'Huawei MatePad Pro 13.2 tablet',
    'Huawei MatePad SE 11 inch tablet',
    'Lenovo Legion Y700 Gen 2 gaming tablet',
    'iPad Pro 11 inch M4 256GB WiFi Apple tablet'
]

for t in tests:
    res = search(t)
    print(f"=== {t} -> {len(res)} results ===")
    for m, tu in res[:3]:
        print("  murl:", m)
        print("  turl:", tu)
