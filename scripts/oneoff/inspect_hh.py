import urllib.request
import urllib.parse
import re

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

url = "https://hoanghamobile.com/tim-kiem?kwd=Marshall+Acton+III"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req, timeout=8) as r:
    html = r.read().decode('utf-8', errors='ignore')

matches = re.findall(r'<div class="item">.*?<img[^>]+src=["\']([^"\']+)["\'][^>]*alt=["\']([^"\']+)["\']', html, re.DOTALL)
print("Matches with alt:", len(matches))
for u, alt in matches[:5]:
    print("  Alt:", alt, "->", u)
