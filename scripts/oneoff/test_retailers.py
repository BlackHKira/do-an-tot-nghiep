import urllib.request
import urllib.parse
import json
import re

headers = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36'
}

def search_cellphones(q):
    # CellphoneS search API
    url = f'https://api.cellphones.com.vn/v2/search?query={urllib.parse.quote(q)}'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return json.loads(r.read().decode('utf-8'))
    except Exception as e:
        return {'error': str(e)}

def search_fpt(q):
    url = f'https://fptshop.com.vn/api-data/search?key={urllib.parse.quote(q)}'
    req = urllib.request.Request(url, headers=headers)
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return json.loads(r.read().decode('utf-8'))
    except Exception as e:
        return {'error': str(e)}

print("CellphoneS test:")
res = search_cellphones('Huawei MatePad 11.5')
print(json.dumps(res, indent=2)[:500])

print("CellphoneS test 2:")
res2 = search_cellphones('Blackview Tab 18')
print(json.dumps(res2, indent=2)[:500])
