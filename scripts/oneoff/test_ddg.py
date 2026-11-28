import urllib.request
import urllib.parse
import re
import json

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'}
q = 'Apple iMac 24 inch M3'
req1 = urllib.request.Request(f'https://duckduckgo.com/?q={urllib.parse.quote(q)}&iax=images&ia=images', headers=headers)
with urllib.request.urlopen(req1) as r:
    html = r.read().decode('utf-8', errors='ignore')

vqd_match = re.search(r'vqd=([0-9\-]+)', html)
if not vqd_match:
    vqd_match = re.search(r'vqd=([0-9\-]+)', r.geturl())

if vqd_match:
    vqd = vqd_match.group(1)
    print('VQD found:', vqd)
    req2 = urllib.request.Request(f'https://duckduckgo.com/i.js?l=us-en&o=json&q={urllib.parse.quote(q)}&vqd={vqd}', headers=headers)
    with urllib.request.urlopen(req2) as r2:
        data = json.loads(r2.read().decode('utf-8'))
        print('Results count:', len(data.get('results', [])))
        for item in data.get('results', [])[:3]:
            print('Title:', item.get('title'))
            print('Image:', item.get('image'))
else:
    print('VQD not found, regex check')
    for m in re.finditer(r'vqd', html):
        idx = m.start()
        print(html[idx:idx+50])
