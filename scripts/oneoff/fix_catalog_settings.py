from pathlib import Path

p = Path('lib/features/catalog/catalog_providers.dart')
text = p.read_text(encoding='utf-8')

start = text.find('/// Cấu hình cửa hàng')
if start == -1:
    start = text.find('final storeSettingsProvider = StreamProvider<StoreSettings?>')
end = text.find('\n/// Nhãn tiếng Việt', start)
if start == -1 or end == -1:
    raise SystemExit('markers not found')

text = text[:start] + "export '../../core/settings_providers.dart' show storeSettingsProvider;\n\n" + text[end+1:]
p.write_text(text, encoding='utf-8', newline='\n')
print('ok')
