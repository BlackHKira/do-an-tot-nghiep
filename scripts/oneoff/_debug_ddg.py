import sys
sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, 'scripts')
import urllib.request, urllib.parse, re
from fetch_final_images import UA

q = 'Acer Aspire Lite 14'
url = 'https://duckduckgo.com/?q=' + urllib.parse.quote(q) + '&iax=images&ia=images&kl=us-en'
req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept-Language': 'en-US,en;q=0.9'})
r = urllib.request.urlopen(req, timeout=20)
html = r.read().decode('utf-8', 'ignore')
print('status', r.status, 'len', len(html), 'final', r.geturl())
print(html[:800])
print('vqd?', re.findall(r'vqd[^,;\"]{0,80}', html)[:5])
