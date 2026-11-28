import urllib.request, urllib.parse, re

headers = {'User-Agent': 'Mozilla/5.0'}
queries = [
    'ASUS ROG Phone 8 Pro',
    'Dell U2724D',
    'Kingston MobileLite Plus',
    'Anker Soundcore Motion Plus',
    'ASUS NUC 14 Pro',
    'Minisforum UM780 XTX',
    'iPad mini 6',
    'iPad 9th gen',
    'iPad Air M2',
    'iPad Pro M4',
    'Acer Swift Go 14 AI',
    'ASUS Zen AiO 24',
    'Lian Li O11 Dynamic gaming PC',
    'Beelink SER5',
    'Dell OptiPlex 7000'
]

for q in queries:
    url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', html)
        print(f'{q} -> found {len(murls)} results')
    except Exception as e:
        print(f'{q} -> Error: {e}')
