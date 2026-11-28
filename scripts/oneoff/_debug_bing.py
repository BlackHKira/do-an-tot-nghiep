import sys
sys.stdout.reconfigure(encoding='utf-8')
import urllib.request, urllib.parse, re, json, html as htmlmod

UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Safari/537.36'
q = 'Logitech MX Master 3S'

urls = [
    'https://www.bing.com/images/async?q=' + urllib.parse.quote(q) + '&first=1&count=35&scenario=ImageBasicHover&datsrc=N_I&layout=RowBased&mmasync=1&cc=us&setlang=en',
    'https://www.bing.com/images/search?q=' + urllib.parse.quote(q) + '&first=1&count=35&cc=us&setlang=en&form=HDRSC2',
    'https://images.search.yahoo.com/search/images?p=' + urllib.parse.quote(q) + '&n=35&ei=UTF-8',
]
for url in urls:
    print('\n===', url[:90])
    try:
        req = urllib.request.Request(url, headers={
            'User-Agent': UA,
            'Accept-Language': 'en-US,en;q=0.9',
            'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
        })
        r = urllib.request.urlopen(req, timeout=25)
        body = r.read().decode('utf-8', 'ignore')
        print('status', r.status, 'len', len(body))
        if 'iusc' in body:
            cards = re.findall(r'<a[^>]+class="[^"]*iusc[^"]*"[^>]+m="([^"]+)"', body)
            print('iusc cards', len(cards))
            for c in cards[:4]:
                try:
                    d = json.loads(htmlmod.unescape(c))
                    print('  ', d.get('t','')[:80], '|', d.get('murl','')[:100])
                except Exception as e:
                    print('  parse err', e)
        murls = re.findall(r'murl&quot;:&quot;(https?://[^&"]+)', body)
        print('murl matches', len(murls))
        for m in murls[:5]:
            print('  ', htmlmod.unescape(m)[:120])
        if 'challenge' in body.lower() or 'captcha' in body.lower():
            print('  !! challenge/captcha mention')
    except Exception as e:
        print('ERR', type(e).__name__, e)
