import sys
sys.stdout.reconfigure(encoding='utf-8')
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

# Search for product items in search results
# e.g. class="col-content" or "wrapper-list-product"
items = re.findall(r'<div class="img">.*?<img[^>]+src=["\']([^"\']+)["\'][^>]*alt=["\']([^"\']+)["\']', html, re.DOTALL)
print("Items in div.img:", len(items))
for u, alt in items[:5]:
    print(f"  {alt} -> {u}")

# check data-src as well (lazy load)
lazy_items = re.findall(r'<div class="img">.*?<img[^>]+data-src=["\']([^"\']+)["\'][^>]*alt=["\']([^"\']+)["\']', html, re.DOTALL)
print("Lazy items in div.img:", len(lazy_items))
for u, alt in lazy_items[:5]:
    print(f"  {alt} -> {u}")
