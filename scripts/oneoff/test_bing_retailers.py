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
        return murls
    except Exception as e:
        return []

tests = [
    'Logitech MX Master 3S site:cellphones.com.vn',
    'DJI Osmo Pocket 3 site:cellphones.com.vn',
    'GoPro Hero 12 Black site:cellphones.com.vn',
    'Marshall Acton III site:cellphones.com.vn',
    'Ezviz C6N site:cellphones.com.vn',
    'Dell UltraSharp U2724D site:phucanh.vn',
    'Aula F75 site:gearvn.com',
    'Akko 5075B Plus site:gearvn.com',
    'Anker Soundcore Motion Plus site:cellphones.com.vn'
]

for t in tests:
    m = search_bing(t)
    print(f"=== {t} -> {len(m)} ===")
    for u in m[:3]:
        print(" ", u)
