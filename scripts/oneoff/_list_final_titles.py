import sys, json, re
sys.stdout.reconfigure(encoding='utf-8')
data = json.load(open('scripts/final_product_images.json', encoding='utf-8'))
print('total', len(data), 'unique', len({v['md5'] for v in data.values()}))
bycat = {}
for v in data.values():
    bycat.setdefault(v['category'], []).append(v)
for cat, items in sorted(bycat.items()):
    print(f'\n### {cat} ({len(items)})')
    for v in sorted(items, key=lambda x: x['id']):
        print(f"{v['id']} | {v['kind']} | {v['size']//1024}KB | {v['title'][:110]}")
