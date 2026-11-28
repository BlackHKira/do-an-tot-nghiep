import urllib.request
import urllib.parse
import re
import json

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
    'Accept-Language': 'en-US,en;q=0.9'
}

q = 'Logitech MX Master 3S mouse'
url = f'https://www.bing.com/images/search?q={urllib.parse.quote(q)}&first=1'
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req, timeout=10) as r:
    html = r.read().decode('utf-8', errors='ignore')

# Look for murl in iusc
cards = re.findall(r'<a[^>]+class="iusc"[^>]+m="([^"]+)"', html)
print(f"Found {len(cards)} iusc cards")
for c in cards[:5]:
    try:
        data = json.loads(c.replace('&quot;', '"'))
        print("  murl:", data.get('murl'))
        print("  turl:", data.get('turl'))
        print("  title:", data.get('t'))
    except Exception as e:
        print("  error:", e)
