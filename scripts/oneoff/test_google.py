import urllib.request
import urllib.parse
import re

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'vi,en;q=0.9',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8'
}

def search_google(q):
    url = f"https://www.google.com/search?tbm=isch&q={urllib.parse.quote(q)}"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=10) as r:
            html = r.read().decode('utf-8', errors='ignore')
        # Google images thumbnails or original URLs
        # In Google images: ["https://...jpg", width, height]
        urls = re.findall(r'\["(https?://[^"]+\.(?:jpg|jpeg|png|webp))",\d+,\d+\]', html)
        if not urls:
            urls = re.findall(r'src="(https?://encrypted-tbn0\.gstatic\.com/images\?q=[^"]+)"', html)
        return urls
    except Exception as e:
        print("Google error:", e)
        return []

tests = [
    'Huawei MatePad 11.5S PaperMatte tablet',
    'Blackview Tab 18',
    'Huawei MatePad Pro 13.2',
    'Huawei MatePad SE 11 inch'
]

for t in tests:
    res = search_google(t)
    print(f"=== {t} -> {len(res)} results ===")
    for u in res[:3]:
        print(" ", u)
