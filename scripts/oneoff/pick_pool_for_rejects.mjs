// scripts/pick_pool_for_rejects.mjs
// Với các sản phẩm bị LOẠI sau khi duyệt ảnh model (ảnh không đúng), chọn ảnh
// trong pool "đúng loại" của danh mục — ưu tiên ảnh có tên file gần với tên SP.
//
//   node scripts/pick_pool_for_rejects.mjs        # xem trước
//   node scripts/pick_pool_for_rejects.mjs --write
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const WRITE = process.argv.includes('--write');
const UA = 'dhhshop-seed/1.0 (demo project)';
const OUT_DIR = 'web/assets/products';
const MANIFEST = 'scripts/new_images_manifest.json';
const CACHE_FILE = 'scripts/.image_search_cache.json';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const rejects = JSON.parse(fs.readFileSync('scripts/reject_ids.json', 'utf8'));
const manifest = JSON.parse(fs.readFileSync(MANIFEST, 'utf8'));
const cache = fs.existsSync(CACHE_FILE) ? JSON.parse(fs.readFileSync(CACHE_FILE, 'utf8')) : {};

// url -> tiêu đề file gốc trên Commons (lấy từ cache tìm kiếm)
const titleOf = new Map();
for (const list of Object.values(cache)) {
  if (!Array.isArray(list)) continue;
  for (const item of list) {
    if (item?.url && item?.title && !titleOf.has(item.url)) titleOf.set(item.url, item.title);
  }
}

const STOP = new Set([
  'ban', 'phim', 'co', 'chuot', 'tai', 'nghe', 'loa', 'camera', 'an', 'ninh',
  'man', 'hinh', 'may', 'tinh', 'bang', 'pc', 'gaming', 'phu', 'kien', 'sac',
  'cap', 'day', 'am', 'thanh', 'cua', 'va', 'cho', 'voi', 'dien', 'thoai',
  'bluetooth', 'wireless', 'inch', 'pro', 'max', 'plus', 'ultra', 'gen',
  'the', 'and', 'for', 'with', 'device', 'product', 'photo', 'white', 'black',
]);

function words(s) {
  return s
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replace(/[^a-z0-9]+/g, ' ')
    .split(' ')
    .filter((w) => w.length > 2 && !STOP.has(w));
}

const used = new Set(Object.entries(manifest).filter(([id]) => !rejects.includes(id)).map(([, m]) => m.url));

for (const [i, id] of rejects.entries()) {
  const meta = manifest[id];
  const cat = meta.cat;
  const pool = (CURATED[cat] || []).filter((u) => !used.has(u));
  const target = new Set(words(meta.name));

  let best = null;
  let bestScore = -1;
  for (const url of pool) {
    const t = new Set(words(titleOf.get(url) || ''));
    let overlap = 0;
    for (const w of target) if (t.has(w)) overlap += 1;
    // ưu tiên ảnh có tiêu đề chứa từ khóa trùng; cộng nhẹ để tránh luôn chọn đầu danh sách
    const s = overlap * 10 + Math.random();
    if (s > bestScore) {
      bestScore = s;
      best = url;
    }
  }

  if (!best) {
    console.log(`[${i + 1}/${rejects.length}] HET POOL  ${id}`);
    continue;
  }

  console.log(`[${i + 1}/${rejects.length}] ${id}  <-  ${(titleOf.get(best) || 'pool').slice(0, 70)}`);
  manifest[id] = { ...meta, kind: 'pool', url: best, title: `(dung loai) ${titleOf.get(best) || ''}` };
  used.add(best);

  if (WRITE) {
    const res = await fetch(best, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(30000) });
    if (!res.ok) {
      console.log('   ! tai that bai', res.status);
      continue;
    }
    const buf = Buffer.from(await res.arrayBuffer());
    fs.writeFileSync(`${OUT_DIR}/${id}_new.jpg`, buf);
    fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2), 'utf8');
    await sleep(700);
  }
}

if (WRITE) fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2), 'utf8');
console.log(WRITE ? '\nDa cap nhat _new.jpg + manifest' : '\nDRY-RUN — them --write de tai anh');
