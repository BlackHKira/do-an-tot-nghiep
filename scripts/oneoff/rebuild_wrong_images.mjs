// scripts/rebuild_wrong_images.mjs
// Tải ảnh MỚI cho các sản phẩm có ảnh sai, lưu vào web/assets/products/<id>_new.jpg
// (chưa ghi đè ảnh cũ — chờ duyệt bằng mắt).
//
// Thứ tự nguồn:
//   1. Wikipedia: ảnh infobox bài viết đúng model.
//   2. Wikimedia Commons: file có tên chứa đúng model.
//   3. Pool ảnh đúng LOẠI sản phẩm (curated_images.mjs, ảnh sản phẩm thật từ Commons).
//
// CÁCH CHẠY:
//   node scripts/rebuild_wrong_images.mjs
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const UA = 'dhhshop-seed/1.0 (demo project)';
const COMMONS = 'https://commons.wikimedia.org/w/api.php';
const WIKI = 'https://en.wikipedia.org/w/api.php';
const OUT_DIR = 'web/assets/products';
const MANIFEST = 'scripts/new_images_manifest.json';
const CACHE_FILE = 'scripts/.image_search_cache.json';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

const cache = fs.existsSync(CACHE_FILE) ? JSON.parse(fs.readFileSync(CACHE_FILE, 'utf8')) : {};
let cacheDirty = false;

let queue = Promise.resolve();
function wm(url) {
  const run = queue.then(async () => {
    for (let attempt = 0; attempt < 4; attempt += 1) {
      try {
        const res = await fetch(url, {
          headers: { 'User-Agent': UA },
          signal: AbortSignal.timeout(25000),
        });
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
  queue = run.then(() => sleep(900));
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
  'type', 'c', 'pro', 'max', 'plus', 'ultra', 'se', 'gen', 'ion',
]);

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
  'soundcore', 'aukey', 'ifl', 'ifi', 'fiio', 'edifier', 'ugreen', 'viewsonic',
]);

const isCode = (t) => /\d/.test(t);

function tokensOf(name) {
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
  const raw = strip(cleaned).replace(/[^a-z0-9+]+/g, ' ').split(/\s+/).filter(Boolean);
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

const REJECT =
  /(box|package|packaging|logo|sticker|store|shop|sign|banner|poster|book|cover|magazine|diagram|chart|screenshot|icon|flag|map|building|street|concert|festival|meetup|person|people|portrait|man |woman |girl |boy |family|wedding|cat |dog |food|restaurant|landscape|mountain|beach|sky|flower|plant|nature|city|street|office|meeting|presentation|drawing|painting|illustration|patent|plaque|award|museum|exhibition|holding|stage|booth|conference|event |fair|station|airport|train|bus|leaflet|usage|use at|in use|wrist|hand |hands|wall|storefront|macro|close-?up)/i;

const DETAIL_REJECT =
  /(port|connector|hinge|chassis|underside|interior|disassembly|teardown|manual|repair|serial|label|schematic|exploded|lid|battery|slot|detail|weight|dimension|keycap|unboxing|opened)/i;

function score(c, tokens) {
  const title = strip(c.title).replace(/[^a-z0-9+]+/g, ' ').trim();
  const words = title.split(/\s+/).filter(Boolean);
  const all = [...tokens.core, ...tokens.brand];
  for (const t of all.filter(isCode)) if (!words.includes(t)) return 0;
  if (!tokens.core.length) return 0;
  let hit = 0;
  for (const t of tokens.core) if (words.includes(t) || title.includes(t)) hit += 1;
  if (tokens.core.length >= 2 && hit < 2) return 0;
  if (hit < 1) return 0;
  if (REJECT.test(c.title) || DETAIL_REJECT.test(c.title)) return 0;
  const phrase = tokens.core.join(' ');
  return hit / tokens.core.length + (title.includes(phrase) ? 0.4 : 0);
}

async function commons(q) {
  const key = `c2:${q}`;
  if (cache[key]) return cache[key];
  const json = await wm(
    `${COMMONS}?action=query&generator=search&gsrsearch=${encodeURIComponent(`${q} filetype:bitmap`)}` +
      '&gsrnamespace=6&gsrlimit=25&prop=imageinfo&iiprop=url|size|mime&iiurlwidth=1000&format=json',
  );
  if (!json) return [];
  const list = Object.values(json.query?.pages || {})
    .map((p) => ({
      title: (p.title || '').replace(/^File:/, ''),
      url: p.imageinfo?.[0]?.thumburl || p.imageinfo?.[0]?.url || '',
    }))
    .filter((x) => x.url);
  cache[key] = list;
  cacheDirty = true;
  return list;
}

async function wiki(q) {
  const key = `w2:${q}`;
  if (cache[key]) return cache[key];
  const json = await wm(
    `${WIKI}?action=query&generator=search&gsrsearch=${encodeURIComponent(q)}` +
      '&gsrlimit=6&prop=pageimages&piprop=thumbnail|original&pithumbsize=1000&format=json',
  );
  if (!json) return [];
  const list = Object.values(json.query?.pages || {})
    .map((p) => {
      const info = p.thumbnail || p.original;
      return info?.source ? { title: p.title, url: info.source } : null;
    })
    .filter(Boolean);
  cache[key] = list;
  cacheDirty = true;
  return list;
}

async function download(url, dest) {
  for (let attempt = 0; attempt < 3; attempt += 1) {
    try {
      const res = await fetch(url, {
        headers: { 'User-Agent': UA },
        signal: AbortSignal.timeout(30000),
      });
      if (res.status === 429) {
        await sleep(4000 * (attempt + 1));
        continue;
      }
      if (!res.ok) return false;
      const type = res.headers.get('content-type') || '';
      if (!type.startsWith('image/')) return false;
      const buf = Buffer.from(await res.arrayBuffer());
      if (buf.length < 3000) return false;
      fs.writeFileSync(dest, buf);
      return true;
    } catch {
      await sleep(1500);
    }
  }
  return false;
}

// ── Chạy ───────────────────────────────────────────────────────────────────
const wrongIds = JSON.parse(fs.readFileSync('scripts/wrong_ids.json', 'utf8'));
const products = JSON.parse(fs.readFileSync('scripts/products_full.json', 'utf8'));
const byId = new Map(products.map((p) => [p.id, p]));

const manifest = fs.existsSync(MANIFEST) ? JSON.parse(fs.readFileSync(MANIFEST, 'utf8')) : {};
const usedUrl = new Set(Object.values(manifest).map((m) => m.url));

for (const [i, id] of wrongIds.entries()) {
  const p = byId.get(id);
  if (!p) {
    console.log(`! khong thay ${id}`);
    continue;
  }
  if (manifest[id]?.url && fs.existsSync(`${OUT_DIR}/${id}_new.jpg`)) {
    console.log(`[${i + 1}/${wrongIds.length}] bo qua (da co) ${id}`);
    continue;
  }

  const tokens = tokensOf(p.name);
  const queries = [];
  if (tokens.core.length) {
    const ci = tokens.core.findIndex(isCode);
    if (ci >= 0) queries.push(tokens.core.slice(Math.max(0, ci - 2), ci + 2).join(' '));
    queries.push(tokens.core.slice(0, 3).join(' '));
  }
  const plain = strip(p.name).replace(/\([^)]*\)/g, '').replace(/[^a-z0-9+ ]+/g, ' ').replace(/\s+/g, ' ').trim();
  if (plain) queries.push(plain);
  const uniqQueries = [...new Set(queries)].slice(0, 2);

  const cands = [];
  for (const q of uniqQueries) {
    cands.push(...(await wiki(q)), ...(await commons(q)));
  }
  const ranked = cands
    .map((c) => ({ c, s: score(c, tokens) }))
    .filter((x) => x.s > 0)
    .sort((a, b) => b.s - a.s)
    .map((x) => x.c)
    .filter((c, idx, arr) => arr.findIndex((z) => z.url === c.url) === idx);

  let pick = null;
  let kind = 'model';
  for (const c of ranked.slice(0, 5)) {
    if (usedUrl.has(c.url)) continue;
    pick = c;
    break;
  }
  if (!pick) {
    kind = 'type';
    for (const url of CURATED[p.cat] || []) {
      if (usedUrl.has(url)) continue;
      pick = { title: `(anh dung loai - ${p.cat})`, url };
      break;
    }
  }
  if (!pick) {
    console.log(`[${i + 1}/${wrongIds.length}] KHONG CO ANH  ${p.name}`);
    continue;
  }

  const dest = `${OUT_DIR}/${id}_new.jpg`;
  const ok = await download(pick.url, dest);
  if (!ok) {
    console.log(`[${i + 1}/${wrongIds.length}] tai that bai  ${p.name}`);
    continue;
  }
  usedUrl.add(pick.url);
  manifest[id] = { name: p.name, cat: p.cat, kind, title: pick.title, url: pick.url };
  fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2), 'utf8');
  console.log(`[${i + 1}/${wrongIds.length}] ${kind.padEnd(5)} ${p.name}  <-  ${pick.title.slice(0, 60)}`);
  await sleep(400);
}

if (cacheDirty) fs.writeFileSync(CACHE_FILE, JSON.stringify(cache), 'utf8');
console.log('\nXONG. Manifest: ' + MANIFEST);
