import urllib.request

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'}
req = urllib.request.Request("https://www.gsmarena.com/res.php3?sSearch=iPad", headers=headers)
try:
    with urllib.request.urlopen(req, timeout=5) as r:
        html = r.read().decode('utf-8', errors='ignore')
    print("HTML length:", len(html))
    idx = html.find('makers')
    if idx != -1:
        print(html[idx:idx+1000])
    else:
        print(html[:1000])
except Exception as e:
    print("Error:", e)
