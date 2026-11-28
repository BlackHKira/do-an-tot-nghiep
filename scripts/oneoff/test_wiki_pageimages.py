import urllib.request
import urllib.parse
import json

headers = {'User-Agent': 'DHHShop-App/1.0 (black@example.com)'}

def search_wikipedia_image(title):
    # Query Wikipedia page for pageimages
    url = f"https://en.wikipedia.org/w/api.php?action=query&titles={urllib.parse.quote(title)}&prop=pageimages&format=json&pithumbsize=600"
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            data = json.loads(r.read().decode('utf-8'))
        pages = data.get('query', {}).get('pages', {})
        for pid, pinfo in pages.items():
            if 'thumbnail' in pinfo:
                return pinfo['thumbnail']['source']
    except Exception as e:
        print("Error:", e)
    return None

tests = [
    'Apple Watch Series 9',
    'Apple Watch Ultra 2',
    'Apple Watch SE',
    'IPad Pro (7th generation)',
    'IPad Air (6th generation)',
    'IMac (Apple silicon)',
    'Mac Mini',
    'Mac Studio',
    'Google Pixel 8',
    'GoPro',
    'DJI'
]

for t in tests:
    img = search_wikipedia_image(t)
    print(f"{t} -> {img}")
