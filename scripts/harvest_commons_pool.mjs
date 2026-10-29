// scripts/harvest_commons_pool.mjs
// Thu hoạch pool ảnh "đúng LOẠI sản phẩm" cho từng danh mục từ Wikimedia
// Commons (nguồn ảnh CC, ảnh sản phẩm thật) — dùng làm ảnh dự phòng cho sản
// phẩm không có ảnh đúng model trên mạng.
//
// Tiêu chí giữ ảnh:
//   - tên file chứa từ khóa của đúng loại sản phẩm,
//   - tên file KHÔNG chứa từ loại trừ (hộp, logo, người, hoa, phong cảnh...),
//   - HTTP 200 + content-type image/*.
//
// CÁCH CHẠY:
//   node scripts/harvest_commons_pool.mjs            # xem trước
//   node scripts/harvest_commons_pool.mjs --write    # ghi scripts/curated_images.mjs
import fs from 'fs';

const COMMONS = 'https://commons.wikimedia.org/w/api.php';
const WRITE = process.argv.includes('--write');
const UA = 'dhhshop-seed/1.0 (demo project)';
const PER_CAT = 30;
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const CAT_QUERIES = {
  'dien-thoai': ['smartphone front back', 'android phone device', 'iphone smartphone', 'mobile phone white background'],
  'may-tinh-bang': ['tablet computer device', 'ipad tablet device', 'android tablet'],
  laptop: ['laptop computer open', 'notebook laptop device', 'ultrabook'],
  'pc-nguyen-bo': ['desktop computer tower case', 'gaming pc build', 'personal computer tower', 'all in one computer'],
  'linh-kien-pc': ['cpu processor chip', 'graphics card vga', 'computer memory module', 'ssd m2 drive', 'cpu cooler fan', 'computer power supply unit', 'motherboard chipset', 'computer hard drive'],
  'man-hinh': ['computer monitor display', 'gaming monitor screen', 'lcd monitor'],
  'gaming-gear': ['mechanical keyboard', 'computer mouse device', 'gaming headset', 'mouse pad desk'],
  'am-thanh': ['bluetooth speaker device', 'wireless headphones', 'earbuds product', 'soundbar'],
  camera: ['digital camera device', 'action camera', 'security camera cctv', 'camera lens', 'webcam'],
  smartwatch: ['smartwatch device', 'fitness watch tracker', 'sport watch'],
  'phu-kien': ['usb charger adapter', 'power bank device', 'usb cable connector', 'backpack bag laptop', 'stylus pen', 'usb hub'],
};

const CAT_MUST = {
  'dien-thoai': ['phone', 'smartphone', 'iphone', 'pixel', 'galaxy', 'mobile'],
  'may-tinh-bang': ['tablet', 'ipad', 'galaxy tab', 'kindle'],
  laptop: ['laptop', 'macbook', 'notebook', 'computer'],
  'pc-nguyen-bo': ['computer', 'pc', 'tower', 'imac', 'desktop', 'workstation'],
  'linh-kien-pc': ['cpu', 'processor', 'graphics', 'card', 'memory', 'ram', 'ssd', 'mainboard', 'motherboard', 'fan', 'cooler', 'power supply', 'board', 'chip', 'drive'],
  'man-hinh': ['monitor', 'display', 'screen'],
  'gaming-gear': ['keyboard', 'mouse', 'headset', 'headphone', 'mousepad'],
  'am-thanh': ['speaker', 'headphone', 'earbud', 'soundbar', 'audio'],
  camera: ['camera', 'lens', 'camcorder', 'cctv', 'webcam'],
  smartwatch: ['watch', 'smartwatch', 'tracker'],
  'phu-kien': ['charger', 'cable', 'adapter', 'power bank', 'bag', 'backpack', 'pen', 'hub', 'usb', 'dock', 'connector'],
};

const REJECT =
  /(box|package|packaging|logo|sticker|store|shop|sign|banner|poster|book|cover|magazine|diagram|chart|screenshot|icon|flag|map|building|street|concert|festival|meetup|person|people|portrait|man |woman |girl |boy |family|wedding|cat |dog |food|restaurant|landscape|mountain|beach|sky|flower|plant|nature|city|street|office|meeting|presentation|drawing|painting|illustration|patent|plaque|award|museum|exhibition|holding|stage|booth|conference|event |fair|station|airport|train|bus|leaflet|usage|use at|in use|wrist|hand |hands|wall|storefront|mockup|render|3d)/i;

async function commonsSearch(query) {
  const url =
    `${COMMONS}?action=query&generator=search&gsrsearch=` +
    `${encodeURIComponent(`${query} filetype:bitmap`)}` +
    '&gsrnamespace=6&gsrlimit=40&prop=imageinfo&iiprop=url|size&iiurlwidth=1000&format=json';
  for (let attempt = 0; attempt < 4; attempt += 1) {
    try {
      const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(25000) });
      if (res.status === 429) {
        await sleep(4000 * (attempt + 1));
        continue;
      }
      if (!res.ok) return [];
      const json = await res.json();
      return Object.values(json.query?.pages || {})
        .map((p) => ({
          title: (p.title || '').replace(/^File:/, ''),
          url: p.imageinfo?.[0]?.thumburl || p.imageinfo?.[0]?.url || '',
        }))
        .filter((x) => x.url);
    } catch {
      await sleep(1500);
    }
  }
  return [];
}

async function isValidImage(url) {
  try {
    const res = await fetch(url, {
      method: 'HEAD',
      headers: { 'User-Agent': UA },
      signal: AbortSignal.timeout(20000),
    });
    return res.ok && (res.headers.get('content-type') || '').startsWith('image/');
  } catch {
    return false;
  }
}

const pool = {};
const usedGlobal = new Set();

for (const cat of Object.keys(CAT_QUERIES)) {
  const found = [];
  const seen = new Set();
  for (const q of CAT_QUERIES[cat]) {
    for (const c of await commonsSearch(q)) {
      const title = c.title.toLowerCase();
      if (seen.has(c.url) || usedGlobal.has(c.url)) continue;
      if (REJECT.test(title)) continue;
      if (!CAT_MUST[cat].some((k) => title.includes(k))) continue;
      seen.add(c.url);
      found.push(c.url);
    }
    await sleep(1100);
    if (found.length >= PER_CAT * 2) break;
  }

  const accepted = [];
  for (const url of found) {
    if (accepted.length >= PER_CAT) break;
    if (await isValidImage(url)) accepted.push(url);
  }
  pool[cat] = accepted;
  accepted.forEach((u) => usedGlobal.add(u));
  console.log(`${cat.padEnd(14)} -> ${accepted.length} anh`);
}

const total = Object.values(pool).reduce((s, v) => s + v.length, 0);
console.log(`\nTong pool: ${total}`);

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi scripts/curated_images.mjs');
  process.exit(0);
}

const body = Object.entries(pool)
  .map(([cat, urls]) => `  '${cat}': [\n${urls.map((u) => `    '${u}',`).join('\n')}\n  ],`)
  .join('\n');

const out = `// scripts/curated_images.mjs
// Pool ảnh dự phòng theo danh mục — ảnh SẢN PHẨM đúng loại, lấy từ Wikimedia
// Commons (license CC), đã kiểm tra HTTP 200 + content-type image/*.
// Sinh bằng scripts/harvest_commons_pool.mjs. Mỗi URL dùng cho 1 sản phẩm.
export const CURATED = {
${body}
};
`;
fs.writeFileSync('scripts/curated_images.mjs', out, 'utf8');
console.log('Da ghi scripts/curated_images.mjs');
