import sys
sys.stdout.reconfigure(encoding='utf-8')
import json

plan = json.load(open('scripts/restore_plan_200.json', encoding='utf-8'))
extras = [p for p in plan if not p['isExact']]
with open('scripts/extra_names.txt', 'w', encoding='utf-8') as f:
    for p in extras:
        f.write(f"{p['id']}\t{p['cat']}\t{p['name']}\n")
print(len(extras))
