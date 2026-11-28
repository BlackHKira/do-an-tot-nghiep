import sys
sys.stdout.reconfigure(encoding='utf-8')
sys.path.insert(0, 'scripts')
import urllib.request, urllib.parse, re, json
from fetch_final_images import UA

q = 'Acer Aspire Lite 14'
url = 'https://duckduckgo.com/?q=' + urllib.parse.quote(q) + '&iax=images&ia=images&kl=us-en'
req = urllib.request.Request(url, headers={'User-Agent': UA, 'Accept-Language': 'en-US,en;q=0.9'})
r = urllib.request.urlopen(req, timeout=20)
html = r.read().decode('utf-8', 'ignore')
m = re.search(r'vqd=["\']?([\d-]+)', html) or re.search(r'vqd=([\d-]+)&', html)
print('m', m.group(1) if m else None)
vqd = m.group(1)
api = ('https://duckduckgo.com/i.js?l=us-en&o=json&q=' + urllib.parse.quote(q) +
       '&vqd=' + vqd + '&f=,,,,,&p=1')
req = urllib.request.Request(api, headers={
    'User-Agent': UA,
    'Accept': 'application/json, text/javascript, */*; q=0.01',
    'Referer': 'https://duckduckgo.com/',
    'X-Requested-With': 'XMLHttpRequest',
    'Accept-Language': 'en-US,en;q=0.9',
})
try:
    r = urllib.request.urlopen(req, timeout=20)
    body = r.read().decode('utf-8', 'ignore')
    print('status', r.status, 'len', len(body))
    print(body[:500])
    data = json.loads(body)
    print('n', len(data.get('results', [])))
except Exception as e:
    print('ERR', type(e).__name__, e)
    try:
        print(e.read().decode('utf-8', 'ignore')[:500])
    except Exception:
        pass
