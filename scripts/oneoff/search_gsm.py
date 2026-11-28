import urllib.request
import urllib.parse
import re

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

def find_gsmarena(q):
    url = f"https://www.gsmarena.com/res.php3?sSearch={urllib.parse.quote(q)}"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            html = r.read().decode('utf-8', errors='ignore')
        # find <img src="..."> in search results
        # e.g. <img src="https://fdn2.gsmarena.com/vv/bigpic/...">
        matches = re.findall(r'<img[^>]+src=["\'](https?://fdn2\.gsmarena\.com/vv/[^"\']+)["\'][^>]*title=["\']([^"\']+)["\']', html)
        if not matches:
            matches = re.findall(r'<img[^>]+title=["\']([^"\']+)["\'][^>]*src=["\'](https?://fdn2\.gsmarena\.com/vv/[^"\']+)["\']', html)
            matches = [(m[1], m[0]) for m in matches]
        return matches
    except Exception as e:
        print("Error searching GSMArena:", e)
        return []

tests = [
    'iPad Pro 11',
    'iPad Pro 13',
    'iPad Air 11',
    'iPad Air 13',
    'Apple Watch Ultra 2',
    'Apple Watch Series 9',
    'Apple Watch SE',
    'Amazfit GTR 4',
    'Amazfit T-Rex Ultra',
    'Amazfit Bip 5',
    'Amazfit Active',
    'Garmin Fenix 7 Pro',
    'Garmin Epix Pro'
]

for t in tests:
    m = find_gsmarena(t)
    print(f"=== {t} -> {len(m)} ===")
    for img_url, title in m[:3]:
        print(f"  {title}: {img_url}")
