// scripts/find_image_for.mjs
// Tra cứu ảnh cho MỘT sản phẩm và in tên file + URL để chọn tay.
// Dùng khi script gán ảnh tự động chưa tìm được ảnh đúng model.
//
//   node scripts/find_image_for.mjs "Google Pixel 8 128GB"
//   node scripts/find_image_for.mjs "Aula F75" commons
import fs from 'fs';

const UA = 'dhhshop-seed/1.0 (demo project)';
const query = process.argv[2];
const mode = process.argv[3] || 'all';
if (!query) {
  console.error('Dung: node scripts/find_image_for.mjs "<ten san pham>" [commons|wiki]');
  process.exit(1);
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function commons(q) {
  const url =
    'https://commons.wikimedia.org/w/api.php?action=query&generator=search&gsrsearch=' +
    encodeURIComponent(`${q} filetype:bitmap`) +
    '&gsrnamespace=6&gsrlimit=20&prop=imageinfo&iiprop=url|size&iiurlwidth=1000&format=json';
  const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(25000) });
  if (!res.ok) return [];
  const json = await res.json();
  return Object.values(json.query?.pages || {}).map((p) => ({
    title: (p.title || '').replace(/^File:/, ''),
    url: p.imageinfo?.[0]?.thumburl || p.imageinfo?.[0]?.url || '',
  }));
}

async function wiki(q) {
  const url =
    'https://en.wikipedia.org/w/api.php?action=query&generator=search&gsrsearch=' +
    encodeURIComponent(q) +
    '&gsrlimit=6&prop=pageimages|info&piprop=original|thumbnail&pithumbsize=1000&inprop=url&format=json';
  const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(25000) });
  if (!res.ok) return [];
  const json = await res.json();
  return Object.values(json.query?.pages || {})
    .map((p) => ({
      title: p.title,
      url: p.original?.source || p.thumbnail?.source || '',
    }))
    .filter((x) => x.url);
}

if (mode !== 'wiki') {
  console.log(`=== Commons: ${query}`);
  for (const c of await commons(query)) {
    console.log('  ', c.title.slice(0, 80));
    console.log('      ', c.url);
  }
  await sleep(1200);
}

if (mode !== 'commons') {
  console.log(`\n=== Wikipedia: ${query}`);
  for (const c of await wiki(query)) {
    console.log('  ', c.title.slice(0, 80));
    console.log('      ', c.url);
  }
}
