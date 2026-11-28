// scripts/harvest_category_images.mjs
// Thu hoạch pool ảnh "đúng loại sản phẩm" cho từng danh mục, dùng làm ảnh dự
// phòng khi không tìm được ảnh đúng model (sản phẩm niche không có ảnh trên
// Wikimedia/Openverse).
//
// Tiêu chí: tên ảnh phải chứa từ khóa của đúng loại sản phẩm (vd "smartphone",
// "mechanical keyboard") và KHÔNG chứa từ loại trừ (người, hoa, đồ ăn...).
// Kiểm tra HTTP 200 + content-type image/* trước khi nhận.
//
// CÁCH CHẠY:
//   node scripts/harvest_category_images.mjs            # xem trước
//   node scripts/harvest_category_images.mjs --write    # ghi scripts/curated_images.mjs
import fs from 'fs';

const OPENVERSE = 'https://api.openverse.org/v1/images/';
const WRITE = process.argv.includes('--write');
const UA = 'dhhshop-seed/1.0 (demo project)';
const PER_CAT = 26;

// Từ khóa phải có trong tên ảnh để được coi là "đúng loại"
const MUST_HAVE = {
  'dien-thoai': ['phone', 'smartphone', 'iphone', 'samsung galaxy', 'pixel', 'mobile', 'smart phone'],
  'may-tinh-bang': ['tablet', 'ipad', 'galaxy tab', 'matepad', 'kindle'],
  laptop: ['laptop', 'macbook', 'notebook', 'ultrabook', 'computer'],
  'pc-nguyen-bo': ['desktop', 'computer tower', 'pc ', 'workstation', 'all-in-one', 'imac', 'mini pc', 'computer case'],
  'linh-kien-pc': ['processor', 'cpu', 'graphics card', 'gpu', 'ram', 'memory', 'ssd', 'mainboard', 'motherboard', 'cooler', 'fan', 'power supply', 'hard drive', 'hardware', 'circuit board'],
  'man-hinh': ['monitor', 'display', 'screen', 'ultrawide'],
  'gaming-gear': ['keyboard', 'mouse', 'gaming', 'mousepad', 'deskmat', 'headset', 'gamepad', 'keycap'],
  'am-thanh': ['headphone', 'earbuds', 'speaker', 'bluetooth speaker', 'soundbar', 'amplifier', 'dac', 'audio'],
  camera: ['camera', 'camcorder', 'gopro', 'action camera', 'webcam', 'security camera', 'lens', 'tripod', 'drone'],
  smartwatch: ['watch', 'smartwatch', 'fitness tracker', 'wearable'],
  'phu-kien': ['charger', 'power bank', 'cable', 'adapter', 'backpack', 'bag', 'pen', 'stylus', 'hub', 'usb', 'keyboard', 'mouse'],
};

// Từ loại trừ: ảnh có mấy từ này là ảnh không liên quan
const REJECT = /(person|people|man\b|woman|girl|boy|portrait|face|hand|hands|family|wedding|cat\b|dog|puppy|bird|horse|flower|plant|tree|forest|mountain|beach|sea|sky|sunset|sunrise|landscape|city|street|building|food|coffee|beer|wine|restaurant|dessert|fruit|vegetable|sport|football|bike|car|motorcycle|train|plane|festival|concert|crowd|concert|drawing|painting|illustration|sketch|diagram|chart|screenshot|text|document|book cover|poster|sign|logo|box|package|packaging|store|shop|market|shopping|mall)/i;

async function search(query) {
  const url = `${OPENVERSE}?q=${encodeURIComponent(query)}&page_size=50&source=flickr,stocksnap,rawpixel&mature=false`;
  try {
    const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(20000) });
    if (!res.ok) return [];
    return (await res.json()).results || [];
  } catch {
    return [];
  }
}

async function isValidImage(url) {
  try {
    const res = await fetch(url, { method: 'HEAD', headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(20000) });
    return res.ok && (res.headers.get('content-type') || '').startsWith('image/');
  } catch {
    return false;
  }
}

const QUERIES = {
  'dien-thoai': ['smartphone product', 'iphone smartphone', 'android phone product photo', 'mobile phone on white'],
  'may-tinh-bang': ['tablet device product', 'ipad tablet', 'android tablet product photo'],
  laptop: ['laptop computer product photo', 'notebook laptop open', 'ultrabook laptop'],
  'pc-nguyen-bo': ['desktop computer tower', 'gaming pc case', 'computer workstation tower'],
  'linh-kien-pc': ['computer processor cpu', 'graphics card gpu', 'computer memory ram module', 'ssd drive product', 'cpu cooler fan', 'computer power supply unit', 'motherboard chipset'],
  'man-hinh': ['computer monitor product', 'gaming monitor screen', 'ultrawide monitor desk'],
  'gaming-gear': ['mechanical keyboard product', 'gaming mouse product', 'gaming headset product', 'gaming mousepad desk'],
  'am-thanh': ['bluetooth speaker product', 'wireless headphones product', 'earbuds product photo', 'soundbar speaker'],
  camera: ['digital camera product photo', 'action camera gopro', 'security camera cctv', 'webcam product', 'camera lens product'],
  smartwatch: ['smartwatch product photo', 'fitness tracker watch', 'apple watch product'],
  'phu-kien': ['usb charger adapter', 'power bank charger', 'usb c cable', 'backpack laptop bag', 'stylus pen tablet', 'usb hub dock'],
};

const pool = {};
const usedGlobal = new Set();

for (const cat of Object.keys(QUERIES)) {
  const must = MUST_HAVE[cat];
  const found = [];
  const seen = new Set();
  for (const q of QUERIES[cat]) {
    const results = await search(q);
    for (const r of results) {
      const title = (r.title || '').toLowerCase();
      const url = r.url || r.thumbnail;
      if (!url || !/^https?:\/\//.test(url)) continue;
      if (!/^https?:\/\/(upload\.wikimedia\.org|live\.staticflickr\.com)/.test(url)) continue;
      if (seen.has(url) || usedGlobal.has(url)) continue;
      if (REJECT.test(title)) continue;
      if (!must.some((k) => title.includes(k))) continue;
      seen.add(url);
      found.push({ title: r.title, url });
    }
    if (found.length >= PER_CAT * 2) break;
  }

  const accepted = [];
  for (const c of found) {
    if (accepted.length >= PER_CAT) break;
    if (await isValidImage(c.url)) accepted.push(c);
  }
  pool[cat] = accepted.map((c) => c.url);
  accepted.forEach((c) => usedGlobal.add(c.url));
  console.log(`${cat.padEnd(14)} -> ${accepted.length} anh`);
}

const total = Object.values(pool).reduce((s, v) => s + v.length, 0);
console.log(`\nTong pool: ${total}`);

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi scripts/curated_images.mjs');
  process.exit(0);
}

const body = Object.entries(pool)
  .map(([cat, urls]) => {
    const list = urls.map((u) => `    '${u}',`).join('\n');
    return `  '${cat}': [\n${list}\n  ],`;
  })
  .join('\n');

const out = `// scripts/curated_images.mjs
// Pool ảnh dự phòng theo danh mục — ảnh SẢN PHẨM đúng loại, đã kiểm tra
// HTTP 200 + content-type image/*. Sinh bằng scripts/harvest_category_images.mjs.
// Mỗi URL chỉ dùng cho 1 sản phẩm.
export const CURATED = {
${body}
};
`;
fs.writeFileSync('scripts/curated_images.mjs', out, 'utf8');
console.log('Da ghi scripts/curated_images.mjs');
