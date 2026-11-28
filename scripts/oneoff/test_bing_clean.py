import urllib.request
import urllib.parse
import re

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def search_bing(q):
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1&adlt=off'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=8) as r:
            html = r.read().decode('utf-8', errors='ignore')
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        turls = re.findall(r'turl&quot;:&quot;(https?://[^&"]+)', html)
        return list(zip(murls, turls))
    except Exception as e:
        print("Bing error:", e)
        return []

tests = [
    'Logitech MX Master 3S',
    'DJI Osmo Pocket 3',
    'GoPro Hero 12',
    'Marshall Acton III',
    'JBL Boombox 3',
    'JBL Charge 5',
    'Ezviz C6N',
    'Imou Ranger 2C',
    'BenQ ZOWIE XL2546K',
    'Dell UltraSharp U2724D',
    'Aula F75 keyboard',
    'Anker Soundcore Motion Plus'
]

for t in tests:
    res = search_bing(t)
    print(f"=== {t} -> {len(res)} results ===")
    if res:
        print("  Candidate 1:", res[0][0][:90])
        print("  Candidate 2:", res[1][0][:90] if len(res)>1 else "none")
