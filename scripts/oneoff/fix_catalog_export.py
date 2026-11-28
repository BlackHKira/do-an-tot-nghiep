from pathlib import Path

p = Path('lib/features/catalog/catalog_providers.dart')
text = p.read_text(encoding='utf-8')
exp = "export '../../core/settings_providers.dart' show storeSettingsProvider;\n\n"
if exp not in text:
    raise SystemExit('export not found')
text = text.replace(exp, '')
lines = text.splitlines(keepends=True)
imports_end = 0
for i, line in enumerate(lines):
    if line.startswith('import '):
        imports_end = sum(len(l) for l in lines[:i+1])
text = text[:imports_end] + exp + text[imports_end:]
p.write_text(text, encoding='utf-8', newline='\n')
print('fixed')
