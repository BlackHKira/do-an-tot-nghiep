from duckduckgo_search import DDGS
import json

tests = [
    'Blackview Tab 18 256GB tablet',
    'Huawei MatePad 11.5S PaperMatte tablet',
    'Huawei MatePad Pro 13.2 tablet',
    'Huawei MatePad SE 11 inch tablet',
    'iPad Pro 11 inch M4 256GB WiFi Apple tablet',
    'ASUS ROG Phone 7 smartphone'
]

with DDGS() as ddgs:
    for t in tests:
        results = list(ddgs.images(t, max_results=3))
        print(f"=== {t} ===")
        for r in results:
            print("  Title:", r.get('title'))
            print("  Image:", r.get('image'))
