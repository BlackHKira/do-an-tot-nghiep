import urllib.request
import urllib.parse
import json

headers = {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'}

def search_haravan(domain, q):
    url = f"https://{domain}/search?type=product&q={urllib.parse.quote(q)}&view=json"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return json.loads(r.read().decode('utf-8'))
    except Exception as e:
        return {'error': str(e)}

print("GearVN test:")
res = search_haravan('gearvn.com', 'Aula F75')
if isinstance(res, list):
    print("Found products in GearVN:", len(res))
    for p in res[:3]:
        print("  Title:", p.get('title'))
        print("  Image:", p.get('featured_image') or p.get('image'))
else:
    print(res)

print("\nMemoryZone test:")
res2 = search_haravan('memoryzone.com.vn', 'Kingston MobileLite Plus')
if isinstance(res2, list):
    print("Found products in MemoryZone:", len(res2))
    for p in res2[:3]:
        print("  Title:", p.get('title'))
        print("  Image:", p.get('featured_image') or p.get('image'))
else:
    print(res2)

print("\nAnPhatPC test:")
res3 = search_haravan('www.anphatpc.com.vn', 'Dell UltraSharp U2724D')
print(res3 if not isinstance(res3, list) else len(res3))
