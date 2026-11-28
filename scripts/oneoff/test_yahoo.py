import urllib.request
import urllib.parse
import re
# no bs4

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9'
}

def search_yahoo(q):
    url = f"https://images.search.yahoo.com/search/images?p={urllib.parse.quote(q)}"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        # Yahoo images store json data in 'data-url' or imgurl
        # pattern: "imgurl":"https://..."
        imgurls = re.findall(r'"imgurl":"(https?://[^"]+)"', html)
        if not imgurls:
            imgurls = re.findall(r'src=["\'](https?://[^"\']+\.(?:jpg|png|webp))["\']', html)
        return imgurls
    except Exception as e:
        print("Yahoo error:", e)
        return []

tests = [
    'Huawei MatePad 11.5S PaperMatte tablet white background',
    'Blackview Tab 18 tablet',
    'Huawei MatePad Pro 13.2 tablet',
    'Huawei MatePad SE 11 inch tablet'
]

for t in tests:
    res = search_yahoo(t)
    print(f"=== {t} -> {len(res)} results ===")
    for u in res[:3]:
        print(" ", u)
