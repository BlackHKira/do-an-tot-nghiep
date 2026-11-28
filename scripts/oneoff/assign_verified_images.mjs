// scripts/assign_verified_images.mjs
// Gán ảnh ĐÚNG sản phẩm: mỗi SP một ảnh riêng, ảnh nói đúng model/đúng loại.
// Nguồn: Wikimedia Commons + Wikipedia (ảnh CC, ảnh sản phẩm thật).
//
// VÌ SAO LÀM LẠI:
//   assign_matching_images.mjs chấm điểm ">= 1 từ khóa trùm" nên ảnh lạc đề
//   cũng qua -> "Google Pixel 8" ra ảnh người cầm hoa, "Galaxy S24 Ultra" ra
//   ảnh chim, "Galaxy A55" ra ảnh xe buýt.
//
// QUY TẮC:
//   1. Tách token lõi (đặc điểm model) và token thương hiệu từ tên sản phẩm,
//      loại mọi thông số chung (2K, 1080p, 165Hz, 256GB, 18 inch...).
//   2. Ứng viên chỉ được nhận khi:
//      - có đủ MÃ MODEL (token chứa số) trong tên file,
//      - độ phủ token lõi >= 50%,
//      - tên file không chứa từ loại trừ (hộp, logo, cửa hàng, người, hoa...).
//   3. Mỗi URL chỉ dùng cho 1 sản phẩm -> không trùng ảnh.
//   4. Không tìm được ảnh model -> ảnh đúng LOẠI sản phẩm theo danh mục,
//      cuối cùng mới dùng placehold.co có ghi tên sản phẩm.
//
// CÁCH CHẠY:
//   node scripts/assign_verified_images.mjs            # dry-run
//   node scripts/assign_verified_images.mjs --write
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const WRITE = process.argv.includes('--write');
const UA = 'dhhshop-seed/1.0 (demo project)';
const COMMONS = 'https://commons.wikimedia.org/w/api.php';
const WIKI = 'https://en.wikipedia.org/w/api.php';

// ── Firebase ───────────────────────────────────────────────────────────────
const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8'),
).tokens;

async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id:
        '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
      client_secret: 'j9iVZfS8kkCEFUPaAeJV0sAi',
      grant_type: 'refresh_token',
      refresh_token: tokenData.refresh_token,
    }),
  }).then((r) => r.json());
  return res.access_token;
}

async function fetchProducts() {
  const token = await getAccessToken();
  let pageToken = '';
  const products = [];
  do {
    const url = `${FIREBASE}/products?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
    const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then((r) => r.json());
    if (!res.documents) break;
    for (const doc of res.documents) {
      const f = doc.fields;
      products.push({
        id: doc.name.split('/').pop(),
        name: f.name?.stringValue || '',
        cat: f.category_id?.stringValue || '',
        image: f.image_data?.stringValue || '',
      });
    }
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return products;
}

// ── Hàng đợi + chống 429 ───────────────────────────────────────────────────
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
let queue = Promise.resolve();

/** Chạy tuần tự các request Wikimedia, giãn cách + retry khi 429. */
function wikimediaQueue(fn, gapMs = 800) {
  const run = queue.then(async () => {
    for (let attempt = 0; attempt < 4; attempt += 1) {
      try {
        const res = await fetch(fn.url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(25000) });
        if (res.status === 429) {
          await sleep(4000 * (attempt + 1));
          continue;
        }
        if (!res.ok) return null;
        return await res.json();
      } catch {
        await sleep(1500);
      }
    }
    return null;
  });
  queue = run.then(async () => {
    await sleep(gapMs);
  });
  return run;
}

// ── Chuẩn hoá tên ──────────────────────────────────────────────────────────
function strip(s) {
  return s
    .toLowerCase()
    .replace(/[Đđ]/g, (c) => (c === 'Đ' ? 'D' : 'd'))
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '');
}

// Từ chỉ nêu thông số chung hoặc nhãn danh mục -> không mang thông tin nhận dạng
const NOISE = new Set([
  'ban', 'phim', 'co', 'chuot', 'tai', 'nghe', 'loa', 'camera', 'an', 'ninh',
  'ngoai', 'troi', 'hanh', 'dong', 'trinh', 'bo', 'tui', 'chan', 'may', 'anh',
  'dau', 'doc', 'the', 'nho', 'man', 'hinh', 'cong', 'dien', 'thoai', 'tinh',
  'bang', 'pc', 'gaming', 'do', 'hoa', 'van', 'phong', 'mini', 'all', 'in',
  'one', 'mainboard', 'cpu', 'ram', 'ssd', 'vga', 'nguon', 'case', 'tan',
  'nhiet', 'cap', 'sac', 'cu', 'day', 'am', 'thanh', 'dac', 'amp', 've',
  'sinh', 'but', 'cam', 'ung', 'balo', 'di', 'gear', 'phu', 'kien', 'linh',
  'nguyen', 'lo', 'va', 'voi', 'dung', 'khong', 'de', 'cho', 'la', 'moi',
  'hang', 'gia', 're', 'ca', 'tu', 'chong', 'shoc', 'kem', 'trang', 'viet',
  'dinh', 'vi', 'tre', 'em', 'luong', 'phat', 'go', 'chua', 'vang', 'edison',
  'edition', 'black', 'white', 'silver', 'gray', 'grey', 'space', 'gold',
  'rose', 'wifi', 'bluetooth', 'wireless', 'rgb', 'led', 'lcd', 'mhd', 'uhd',
  'ips', 'oled', 'va', 'tn', 'inch', 'mm', 'hz', 'mah', 'gb', 'tb', 'mp',
  'type', 'c', 'pro', 'max', 'plus', 'ultra', 'se', 'gen', 'ion', 'ition',
]);

// Thương hiệu: giữ làm token nhưng trọng số thấp (tên file hay thiếu)
const BRANDS = new Set([
  'samsung', 'apple', 'xiaomi', 'oppo', 'vivo', 'realme', 'honor', 'lenovo',
  'asus', 'acer', 'dell', 'hp', 'lg', 'aoc', 'msi', 'gigabyte', 'logitech',
  'razer', 'corsair', 'keychron', 'akko', 'steelseries', 'jbl', 'marshall',
  'harman', 'kardon', 'sony', 'dji', 'gopro', 'insta360', 'ezviz', 'imou',
  'kingston', 'anker', 'baseus', 'ugreen', 'belkin', 'transcend', 'crucial',
  'deepcool', 'nzxt', 'thermaltake', 'arctic', 'fractal', 'lian', 'hyperx',
  'trust', 'kingmax', 'adata', 'tomtoc', 'artisan', 'benq', 'zowie', 'esports',
  'intel', 'amd', 'nvidia', 'microsoft', 'surface', 'fujifilm', 'canon',
  'nikon', 'olympus', 'sandisk', 'seagate', 'garmin', 'coros', 'amazfit',
  'huawei', 'blackview', 'cubot', 'romoss', 'silverstone', 'fantech', 'havit',
  'logitech', 'soundcore', 'anker', 'remax', 'ugreen', 'aukey', 'baseus',
]);

function isCodeToken(t) {
  return /\d/.test(t);
}

function modelTokens(name) {
  const cleaned = name
    .replace(/\([^)]*\)/g, ' ')
    .replace(/\b\d{1,3}\s?(gb|tb)\b/gi, ' ')
    .replace(/\b\d{1,2}([.,]\d)?\s?inch\b/gi, ' ')
    .replace(/\b\d{2,3}\s?hz\b/gi, ' ')
    .replace(/\b\d{1,3}\s?mm\b/gi, ' ')
    .replace(/\b\d{3,4}\s?w\b/gi, ' ')
    .replace(/\b\d{3,5}\s?mah\b/gi, ' ')
    .replace(/\b\d{1,4}\s?mp\b/gi, ' ')
    .replace(/\b\d{3,4}p\b/gi, ' ')
    .replace(/\b\d{1,2}k\b/gi, ' ')
    .replace(/\b\d{1,2}\.\d\b/g, ' ')
    .replace(/[()/,]/g, ' ');
  const raw = strip(cleaned)
    .replace(/[^a-z0-9+]+/g, ' ')
    .split(/\s+/)
    .filter(Boolean);
  const core = [];
  const brand = [];
  for (const t of raw) {
    if (t.length < 2) continue;
    if (/^\d+$/.test(t)) continue;
    if (NOISE.has(t)) continue;
    (BRANDS.has(t) ? brand : core).push(t);
  }
  return { core: [...new Set(core)], brand: [...new Set(brand)] };
}

// Các biến thể truy vấn cho một sản phẩm
function queriesFor(name, tokens) {
  const out = [];
  const core = tokens.core;
  if (core.length) {
    const codeIdx = core.findIndex(isCodeToken);
    if (codeIdx >= 0) {
      const start = codeIdx > 2 ? codeIdx - 2 : 0;
      out.push(core.slice(start, codeIdx + 2).join(' '));
      out.push(core[codeIdx]);
    }
    out.push(core.slice(0, 3).join(' '));
  }
  const plain = strip(name)
    .replace(/\([^)]*\)/g, '')
    .replace(/[^a-z0-9+ ]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim();
  if (plain) out.push(plain);
  return [...new Set(out.filter(Boolean))].slice(0, 3);
}

// ── Chấm điểm ──────────────────────────────────────────────────────────────
const REJECT =
  /(box|package|packaging|logo|sticker|store|shop|sign|banner|poster|book|cover|magazine|diagram|chart|screenshot|icon|flag|map|building|street|concert|festival|meetup|person|people|portrait|man |woman |girl |boy |family|wedding|cat |dog |food|restaurant|landscape|mountain|beach|sky|flower|plant|nature|city|street|office|meeting|presentation|drawing|painting|illustration|patent|plaque|award|museum|exhibition|holding|stage|booth|conference|event |fair|station|airport|train|bus|leaflet|leaflets|usage|use at|in use|wrist|hand |hands|wall|storefront)/i;

// Ảnh CHI TIẾT (cổng, cân, nắp, linh kiện rời) không phải ảnh sản phẩm
const DETAIL_REJECT =
  /(port|connector|hinge|chassis|underside|interior|disassembly|teardown|manual|repair|serial|label|schematic|exploded|macro|close-?up|lid|battery|slot|detail|weight|dimension|keyboard layout|keycap|unboxing|opened|opened up)/i;

function scoreCandidate(candidate, tokens) {
  const title = strip(candidate.title).replace(/[^a-z0-9+]+/g, ' ').trim();
  const words = title.split(/\s+/).filter(Boolean);

  const all = [...tokens.core, ...tokens.brand];
  for (const t of all.filter(isCodeToken)) {
    if (!words.includes(t)) return 0; // thiếu mã model -> loại
  }
  if (!tokens.core.length) return 0;

  let coreHit = 0;
  for (const t of tokens.core) {
    if (words.includes(t) || title.includes(t)) coreHit += 1;
  }
  // Cần khớp >= 2 token lõi (trừ khi sản phẩm chỉ có 1 token) để tránh trùng
  // tên bằng mã số vô tình (VD "Apple S3 module" cho "Xiaomi Watch S3").
  if (tokens.core.length >= 2 && coreHit < 2) return 0;
  const coverage = coreHit / tokens.core.length;
  if (coverage < 0.5 || coreHit < 1) return 0;
  if (REJECT.test(candidate.title)) return 0;
  if (DETAIL_REJECT.test(candidate.title)) return 0;

  const phrase = tokens.core.join(' ');
  const bonus = title.includes(phrase) ? 0.4 : 0;
  const brandBonus = tokens.brand.some((b) => words.includes(b)) ? 0.1 : 0;
  return coverage + bonus + brandBonus;
}

// ── Nguồn ảnh ───────────────────────────────────────────────────────────────
const CACHE_FILE = 'scripts/.image_search_cache.json';
const cache = fs.existsSync(CACHE_FILE) ? JSON.parse(fs.readFileSync(CACHE_FILE, 'utf8')) : {};
let cacheDirty = false;

async function commonsSearch(query) {
  const key = `commons:${query}`;
  if (cache[key]) return cache[key];
  const json = await wikimediaQueue({
    url:
      `${COMMONS}?action=query&generator=search&gsrsearch=` +
      `${encodeURIComponent(`${query} filetype:bitmap`)}` +
      '&gsrnamespace=6&gsrlimit=25&prop=imageinfo&iiprop=url|size|mime&iiurlwidth=1000&format=json',
  });
  if (!json) return [];
  const list = Object.values(json.query?.pages || {})
    .map((p) => ({
      title: (p.title || '').replace(/^File:/, ''),
      url: p.imageinfo?.[0]?.thumburl || p.imageinfo?.[0]?.url || '',
      source: 'commons',
    }))
    .filter((x) => x.url);
  cache[key] = list;
  cacheDirty = true;
  return list;
}

// Ảnh infobox của bài Wikipedia về sản phẩm (tìm bài bằng search API)
async function wikipediaImages(query) {
  const key = `wiki:${query}`;
  if (cache[key]) return cache[key];
  const json = await wikimediaQueue({
    url:
      `${WIKI}?action=query&generator=search&gsrsearch=` +
      `${encodeURIComponent(query)}&gsrlimit=5&prop=pageimages&piprop=original|thumbnail&pithumbsize=1000&format=json`,
  });
  if (!json) return [];
  const list = Object.values(json.query?.pages || {})
    .map((p) => {
      // Ưu tiên thumbnail (ảnh đã thu nhỏ ~1000px): nhẹ hơn, tải nhanh hơn.
      const info = p.thumbnail || p.original;
      return info?.source ? { title: p.title, url: info.source, source: 'wikipedia' } : null;
    })
    .filter(Boolean);
  cache[key] = list;
  cacheDirty = true;
  return list;
}

// ── Chạy ───────────────────────────────────────────────────────────────────
const OVERRIDES = fs.existsSync('scripts/image_overrides.json')
  ? JSON.parse(fs.readFileSync('scripts/image_overrides.json', 'utf8'))
  : {};
const overrideKeys = new Map();
for (const [k, v] of Object.entries(OVERRIDES)) {
  overrideKeys.set(k.toLowerCase(), v);
  overrideKeys.set(strip(k).replace(/[^a-z0-9]+/g, '').toLowerCase(), v);
}

const all = await fetchProducts();
console.log(`San pham: ${all.length}`);

const stats = { commons: 0, wikipedia: 0, curated: 0, override: 0, placeholder: 0 };
const assignments = new Map();
const problems = [];
const used = new Set(all.map((p) => p.image).filter(Boolean));

// Giai đoạn 1: tìm ứng viên cho từng sản phẩm (hàng đợi Wikimedia tự giãn cách)
const rankedByProduct = new Map();
const saveCacheNow = () => {
  if (cacheDirty) fs.writeFileSync(CACHE_FILE, JSON.stringify(cache), 'utf8');
};

for (const [i, p] of all.entries()) {
  const tokens = modelTokens(p.name);
  const queries = queriesFor(p.name, tokens);
  const raw = [];
  for (const q of queries.slice(0, 2)) {
    raw.push(...(await commonsSearch(q)));
  }
  const byUrl = new Map();
  for (const c of raw) {
    const s = scoreCandidate(c, tokens);
    if (s <= 0) continue;
    const prev = byUrl.get(c.url);
    if (!prev || s > prev.s) byUrl.set(c.url, { c, s });
  }
  const list = [...byUrl.values()].sort((a, b) => b.s - a.s).map((x) => x.c);
  rankedByProduct.set(p.id, list);
  if ((i + 1) % 10 === 0) {
    saveCacheNow();
    console.log(`  da tim ${i + 1}/${all.length}`);
  }
}
saveCacheNow();
// Giai đoạn 2: chọn ảnh, mỗi URL dùng đúng 1 sản phẩm
for (const p of all) {
  const manual =
    overrideKeys.get(p.id.toLowerCase()) ||
    overrideKeys.get(p.name.toLowerCase()) ||
    overrideKeys.get(strip(p.name).replace(/[^a-z0-9]+/g, '').toLowerCase());
  if (manual) {
    assignments.set(p.id, manual);
    used.add(manual);
    stats.override += 1;
    continue;
  }
  const tokens = modelTokens(p.name);
  const queries = queriesFor(p.name, tokens);

  // 1. Wikipedia infobox: ảnh sản phẩm chắc chắn đúng model (ưu tiên cao nhất)
  let picked = null;
  for (const q of queries.slice(0, 2)) {
    for (const c of await wikipediaImages(q)) {
      if (used.has(c.url)) continue;
      if (scoreCandidate(c, tokens) <= 0) continue;
      picked = c;
      break;
    }
    if (picked) break;
  }

  // 2. Commons: file tên chứa model
  if (!picked) {
    const list = rankedByProduct.get(p.id) || [];
    for (const c of list.slice(0, 6)) {
      if (used.has(c.url)) continue;
      picked = c;
      break;
    }
  }
  if (picked) {
    assignments.set(p.id, picked.url);
    used.add(picked.url);
    stats[picked.source] += 1;
  }
}

// Giai đoạn 3: sản phẩm còn thiếu -> ảnh đúng LOẠI theo danh mục
const CAT_QUERIES = {
  'dien-thoai': ['smartphone front back', 'android phone device', 'iphone device'],
  'may-tinh-bang': ['tablet computer device', 'ipad tablet device'],
  laptop: ['laptop computer open', 'notebook laptop device'],
  'pc-nguyen-bo': ['desktop computer tower case', 'gaming pc build'],
  'linh-kien-pc': ['cpu processor chip', 'graphics card vga', 'computer memory module', 'ssd m2 drive', 'cpu cooler fan', 'computer power supply', 'motherboard chipset'],
  'man-hinh': ['computer monitor display', 'gaming monitor screen'],
  'gaming-gear': ['mechanical keyboard', 'computer mouse device', 'gaming headset'],
  'am-thanh': ['bluetooth speaker device', 'wireless headphones', 'earbuds product'],
  camera: ['digital camera device', 'action camera', 'security camera cctv', 'camera lens'],
  smartwatch: ['smartwatch device', 'fitness watch tracker'],
  'phu-kien': ['usb charger adapter', 'power bank device', 'usb cable connector', 'backpack bag laptop', 'stylus pen'],
};

const CAT_MUST = {
  'dien-thoai': ['phone', 'smartphone', 'iphone', 'pixel', 'galaxy', 'mobile'],
  'may-tinh-bang': ['tablet', 'ipad', 'galaxy tab', 'kindle'],
  laptop: ['laptop', 'macbook', 'notebook', 'computer'],
  'pc-nguyen-bo': ['computer', 'pc', 'tower', 'imac', 'desktop', 'workstation'],
  'linh-kien-pc': ['cpu', 'processor', 'graphics', 'card', 'memory', 'ram', 'ssd', 'mainboard', 'motherboard', 'fan', 'cooler', 'power supply', 'board', 'chip'],
  'man-hinh': ['monitor', 'display', 'screen'],
  'gaming-gear': ['keyboard', 'mouse', 'headset', 'headphone', 'mousepad'],
  'am-thanh': ['speaker', 'headphone', 'earbud', 'soundbar', 'audio'],
  camera: ['camera', 'lens', 'camcorder', 'cctv', 'webcam'],
  smartwatch: ['watch', 'smartwatch', 'tracker'],
  'phu-kien': ['charger', 'cable', 'adapter', 'power bank', 'bag', 'backpack', 'pen', 'hub', 'usb', 'dock'],
};

const missing = all.filter((p) => !assignments.has(p.id));
console.log(`\nCon ${missing.length} san pham chua co anh model -> tim anh dung loai`);

for (const cat of Object.keys(CAT_QUERIES)) {
  const items = missing.filter((p) => p.cat === cat);
  if (!items.length) continue;
  const pool = [];
  const seen = new Set();
  // 1. Pool đã thu hoạch sẵn (curated_images.mjs)
  for (const u of CURATED[cat] || []) {
    if (seen.has(u) || used.has(u)) continue;
    seen.add(u);
    pool.push(u);
  }
  // 2. Tìm thêm trên Commons theo truy vấn danh mục
  for (const q of CAT_QUERIES[cat]) {
    for (const c of await commonsSearch(q)) {
      const title = strip(c.title);
      if (seen.has(c.url) || used.has(c.url)) continue;
      if (REJECT.test(c.title)) continue;
      if (!CAT_MUST[cat].some((k) => title.includes(k))) continue;
      seen.add(c.url);
      pool.push(c.url);
    }
    if (pool.length >= items.length * 2) break;
  }
  let i = 0;
  for (const p of items) {
    while (i < pool.length && used.has(pool[i])) i += 1;
    if (i >= pool.length) break;
    assignments.set(p.id, pool[i]);
    used.add(pool[i]);
    stats.curated += 1;
    problems.push(`${p.name} [${p.cat}]`);
    i += 1;
  }
}

// Giai đoạn 4: còn thiếu -> placeholder có ghi tên sản phẩm
for (const p of all) {
  if (assignments.has(p.id)) continue;
  const label = encodeURIComponent(p.name.slice(0, 48));
  const bg = ['e2e8f0', 'dbeafe', 'dcfce7', 'fef3c7', 'fee2e2', 'ede9fe'][p.id.length % 6];
  assignments.set(p.id, `https://placehold.co/600x450?text=${label}&bg=${bg}`);
  stats.placeholder += 1;
  problems.push(`${p.name} [${p.cat}] — placeholder`);
}

console.log('\n=== KET QUA ===');
console.log(`Gan anh: ${assignments.size}`);
console.log(`Anh duy nhat: ${new Set(assignments.values()).size}`);
console.log(`  - Wikimedia Commons: ${stats.commons}`);
console.log(`  - Wikipedia: ${stats.wikipedia}`);
console.log(`  - Anh dung loai (theo danh muc): ${stats.curated}`);
console.log(`  - Placeholder: ${stats.placeholder}`);
if (problems.length) {
  console.log(`\nDung anh dung loai (${problems.length}) — can kiem tra bang mat:`);
  for (const x of problems) console.log('  -', x);
}

fs.writeFileSync(
  'scripts/verified_image_map.json',
  JSON.stringify(Object.fromEntries(assignments), null, 2),
  'utf8',
);
if (cacheDirty) fs.writeFileSync(CACHE_FILE, JSON.stringify(cache), 'utf8');
console.log('\nDa luu scripts/verified_image_map.json');

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi vao Firestore.');
  process.exit(0);
}

const token = await getAccessToken();
const writes = [...assignments.entries()].map(([id, url]) => ({
  update: {
    name: `projects/${PROJECT}/databases/(default)/documents/products/${id}`,
    fields: { image_data: { stringValue: url } },
  },
  updateMask: { fieldPaths: ['image_data'] },
}));
for (let i = 0; i < writes.length; i += 400) {
  const chunk = writes.slice(i, i + 400);
  const res = await fetch(`${FIREBASE}:batchWrite`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ writes: chunk }),
  });
  if (!res.ok) {
    console.error('batchWrite failed:', await res.text());
    process.exit(1);
  }
  console.log(`Da gan ${i + chunk.length}/${writes.length}`);
}
console.log('XONG');
