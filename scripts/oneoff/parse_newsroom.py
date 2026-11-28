import re

with open(r'C:/Users/black/.gemini/antigravity-ide/brain/4712a7f6-51bf-415f-be2b-8e5a0931d5fc/.system_generated/steps/2689/content.md', 'r', encoding='utf-8') as f:
    text = f.read()

m = re.findall(r'https://www\.apple\.com/newsroom/images/[^\s"\'<>]+\.(?:jpg|png|webp)', text)
print("Unique newsroom images:", len(set(m)))
for u in sorted(list(set(m))):
    print(" ", u)
