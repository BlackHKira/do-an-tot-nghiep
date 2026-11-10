// scripts/rebuild_images_wiki.mjs
// Gán ảnh CHÍNH XÁC bằng Wikipedia infobox (ảnh sản phẩm thật).
// - Dùng Wikipedia search API để tìm bài viết đúng model (không đoán tên).
// - Chỉ chấp nhận bài viết whose title chứa mã model.
// - Nếu không tìm được → ảnh đúng LOẠI sản phẩm từ pool Commons.
// - Nếu không có pool → placeholder có tên SP (không bao giờ ảnh sai).
//
// CÁCH CHẠY:
//   node scripts/rebuild_images_wiki.mjs            # dry-run
//   node scripts/rebuild_images_wiki.mjs --write    # ghi vào Firestore + web/assets/products/<id>_1.jpg
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const WRITE = process.argv.includes('--write');
const UA = 'dhhshop-seed/1.0 (demo project)';
const COMMONS = 'https://commons.wikimedia.org/w/api.php';
const WIKI = 'https://en.wikipedia.org/w/api.php';
const OUT_DIR = 'web/assets/products';
const MANIFEST = 'scripts/wiki_images_manifest.json';

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// ── Firebase ───────────────────────────────────────────────────────────────
const tokenData = JSON.parse(fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')).tokens;
async function getAccessToken() {
  const res = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      client_id: '563584335869-fgrhgmd47bqnekij5i8b5pr03ho849e6.apps.googleusercontent.com',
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
      products.push({ id: doc.name.split('/').pop(), name: f.name?.stringValue || '', cat: f.category_id?.stringValue || '' });
    }
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return products;
}

// ── Chuẩn hoá ──────────────────────────────────────────────────────────────
function strip(s) {
  return s.toLowerCase().replace(/[Đđ]/g, (c) => (c === 'Đ' ? 'D' : 'd')).normalize('NFD').replace(/[\u0300-\u036f]/g, '');
}

const NOISE = new Set(['ban','phim','co','chuot','tai','nghe','loa','camera','an','ninh','ngoai','troi','hanh','dong','trinh','bo','tui','chan','may','anh','dau','doc','the','nho','man','hinh','cong','dien','thoai','tinh','bang','pc','gaming','do','hoa','van','phong','mini','all','in','one','mainboard','cpu','ram','ssd','vga','nguon','case','tan','nhiet','cap','sac','cu','day','am','thanh','dac','amp','ve','sinh','but','cam','ung','balo','di','gear','phu','kien','linh','nguyen','lo','va','voi','dung','khong','de','cho','la','moi','hang','gia','re','ca','tu','chong','shoc','kem','trang','viet','dinh','vi','tre','em','luong','phat','go','chua','vang','edison','edition','black','white','silver','gray','grey','space','gold','rose','wifi','bluetooth','wireless','rgb','led','lcd','mhd','uhd','ips','oled','va','tn','inch','mm','hz','mah','gb','tb','mp','type','c','pro','max','plus','ultra','se','gen','ion','gb','tb','inch','mm','hz']);
const BRANDS = new Set(['samsung','apple','xiaomi','oppo','vivo','realme','honor','lenovo','asus','acer','dell','hp','lg','aoc','msi','gigabyte','logitech','razer','corsair','keychron','akko','steelseries','jbl','marshall','harman','kardon','sony','dji','gopro','insta360','ezviz','imou','kingston','anker','baseus','ugreen','belkin','transcend','crucial','deepcool','nzxt','thermaltake','arctic','fractal','lian','hyperx','trust','kingmax','adata','tomtoc','artisan','benq','zowie','esports','intel','amd','nvidia','microsoft','surface','fujifilm','canon','nikon','olympus','sandisk','seagate','garmin','coros','amazfit','huawei','blackview','cubot','romoss','silverstone','fantech','havit','soundcore','aukey','ifi','fiio','edifier','viewsonic','ugreen','anker']);
const isCode = (t) => /\d/.test(t);

function tokensOf(name) {
  const cleaned = name.replace(/\([^)]*\)/g, ' ').replace(/\b\d{1,3}\s?(gb|tb)\b/gi, ' ').replace(/\b\d{1,2}([.,]\d)?\s?inch\b/gi, ' ').replace(/\b\d{2,3}\s?hz\b/gi, ' ').replace(/\b\d{1,3}\s?mm\b/gi, ' ').replace(/\b\d{3,4}\s?w\b/gi, ' ').replace(/\b\d{3,5}\s?mah\b/gi, ' ').replace(/\b\d{1,4}\s?mp\b/gi, ' ').replace(/\b\d{3,4}p\b/gi, ' ').replace(/\b\d{1,2}k\b/gi, ' ').replace(/\b\d{1,2}\.\d\b/g, ' ').replace(/[()/,]/g, ' ');
  const raw = strip(cleaned).replace(/[^a-z0-9+]+/g, ' ').split(/\s+/).filter(Boolean);
  const core = [], brand = [];
  for (const t of raw) {
    if (t.length < 2 || /^\d+$/.test(t) || NOISE.has(t)) continue;
    (BRANDS.has(t) ? brand : core).push(t);
  }
  return { core: [...new Set(core)], brand: [...new Set(brand)] };
}

// ── Wikimedia queue ─────────────────────────────────────────────────────────
let queue = Promise.resolve();
function wm(url) {
  const run = queue.then(async () => {
    for (let attempt = 0; attempt < 4; attempt += 1) {
      try {
        const res = await fetch(url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(25000) });
        if (res.status === 429) { await sleep(4000 * (attempt + 1)); continue; }
        if (!res.ok) return null;
        return await res.json();
      } catch { await sleep(1500); }
    }
    return null;
  });
  queue = run.then(() => sleep(900));
  return run;
}

// ── Wikipedia search ────────────────────────────────────────────────────────
async function wikiSearch(modelQuery) {
  const url = `${WIKI}?action=query&list=search&srsearch=${encodeURIComponent(modelQuery)}&srlimit=8&format=json`;
  const json = await wm(url);
  if (!json) return [];
  return (json.query?.search || []).map((s) => ({ title: s.title, snippet: s.snippet }));
}

async function wikiThumbnail(title) {
  const url = `${WIKI}?action=query&titles=${encodeURIComponent(title)}&prop=pageimages&piprop=thumbnail|original&pithumbsize=600&format=json`;
  const json = await wm(url);
  if (!json) return null;
  const page = Object.values(json.query?.pages || {})[0];
  const info = page?.thumbnail || page?.original;
  return info?.source ? { title: page.title, url: info.source } : null;
}

// ── Commons search ──────────────────────────────────────────────────────────
async function commonsSearch(q) {
  const url = `${COMMONS}?action=query&generator=search&gsrsearch=${encodeURIComponent(q + ' filetype:bitmap')}&gsrnamespace=6&gsrlimit=15&prop=imageinfo&iiprop=url&iiurlwidth=600&format=json`;
  const json = await wm(url);
  if (!json) return [];
  return Object.values(json.query?.pages || {}).map((p) => ({
    title: (p.title || '').replace(/^File:/, ''),
    url: p.imageinfo?.[0]?.thumburl || p.imageinfo?.[0]?.url || '',
  })).filter((x) => x.url);
}

const REJECT = /(box|package|packaging|logo|sticker|store|shop|sign|banner|poster|book|cover|magazine|diagram|chart|screenshot|icon|flag|map|building|street|concert|festival|meetup|person|people|portrait|man |woman |girl |boy |family|wedding|cat |dog |food|restaurant|landscape|mountain|beach|sky|flower|plant|nature|city|street|office|meeting|presentation|drawing|painting|illustration|patent|plaque|award|museum|exhibition|holding|stage|booth|conference|event |fair|station|airport|train|bus|leaflet|usage|use at|in use|wrist|hand |hands|wall|storefront|macro|close-?up)/i;

function scoreTitle(title, tokens) {
  const t = strip(title).replace(/[^a-z0-9+]+/g, ' ');
  const words = t.split(/\s+/).filter(Boolean);
  const all = [...tokens.core, ...tokens.brand];
  for (const code of all.filter(isCode)) if (!words.includes(code)) return 0;
  if (!tokens.core.length) return 0;
  let hit = 0;
  for (const c of tokens.core) if (words.includes(c) || t.includes(c)) hit += 1;
  if (tokens.core.length >= 2 && hit < 2) return 0;
  if (hit < 1) return 0;
  if (REJECT.test(title)) return 0;
  return hit / tokens.core.length + (words.includes(tokens.core.join(' ')) ? 0.4 : 0);
}

// ── Chạy ───────────────────────────────────────────────────────────────────
const products = await fetchProducts();
console.log(`San pham: ${products.length}`);

const manifest = {};
const used = new Set();

for (const [i, p] of products.entries()) {
  const tokens = tokensOf(p.name);
  const modelQuery = tokens.core.slice(0, 4).join(' ');

  try {
    // 1. Wikipedia: tìm bài viết đúng model
    let picked = null;
    let kind = 'model';
    if (modelQuery) {
      const results = await wikiSearch(modelQuery);
      const scored = results
        .map((r) => ({ r, s: scoreTitle(r.title, tokens) }))
        .filter((x) => x.s > 0)
        .sort((a, b) => b.s - a.s);
      for (const { r } of scored) {
        const thumb = await wikiThumbnail(r.title);
        if (thumb && !used.has(thumb.url)) { picked = thumb; kind = 'wiki'; break; }
      }
    }

    // 2. Commons: file tên chứa model
    if (!picked && modelQuery) {
      const cands = await commonsSearch(modelQuery);
      const ranked = cands
        .map((c) => ({ c, s: scoreTitle(c.title, tokens) }))
        .filter((x) => x.s > 0)
        .sort((a, b) => b.s - a.s);
      for (const { c } of ranked) {
        if (!used.has(c.url)) { picked = c; kind = 'commons'; break; }
      }
    }

    // 3. Pool ảnh đúng loại sản phẩm
    if (!picked) {
      kind = 'type';
      for (const url of CURATED[p.cat] || []) {
        if (!used.has(url)) { picked = { title: `(anh dung loai - ${p.cat})`, url }; break; }
      }
    }

    // 4. Placeholder có tên SP
    if (!picked) {
      kind = 'placeholder';
      const label = encodeURIComponent(p.name.slice(0, 48));
      picked = { title: '(placeholder)', url: `https://placehold.co/600x450?text=${label}&bg=e2e8f0` };
    }

    if (picked) {
      used.add(picked.url);
      manifest[p.id] = { name: p.name, cat: p.cat, kind, title: picked.title, url: picked.url };
    }
  } catch (err) {
    console.error(`Loi o ${p.name}:`, err.message);
    // Dung anh du phong
    const label = encodeURIComponent(p.name.slice(0, 48));
    manifest[p.id] = { name: p.name, cat: p.cat, kind: 'placeholder', title: '(placeholder)', url: `https://placehold.co/600x450?text=${label}&bg=e2e8f0` };
    used.add(manifest[p.id].url);
  }

  if ((i + 1) % 20 === 0) {
    console.log(`  ${i + 1}/${products.length}`);
    fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2), 'utf8');
  }
}

console.log('\n=== KET QUA ===');
const stats = {};
for (const m of Object.values(manifest)) stats[m.kind] = (stats[m.kind] || 0) + 1;
console.log('Gan anh:', Object.keys(manifest).length);
console.log('Anh duy nhat:', new Set(Object.values(manifest).map((m) => m.url)).size);
for (const [k, v] of Object.entries(stats)) console.log(`  - ${k}: ${v}`);

fs.writeFileSync(MANIFEST, JSON.stringify(manifest, null, 2), 'utf8');
console.log('\nDa luu', MANIFEST);

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi vao Firestore + luu anh local.');
  process.exit(0);
}

// ── Ghi vào Firestore + lưu ảnh local ─────────────────────────────────────
const token = await getAccessToken();
const writes = [];
for (const [id, m] of Object.entries(manifest)) {
  const localPath = m.kind === 'placeholder' ? null : `assets/products/${id}_1.jpg`;
  if (localPath && m.kind !== 'placeholder') {
    // tải về local
    try {
      const res = await fetch(m.url, { headers: { 'User-Agent': UA }, signal: AbortSignal.timeout(30000) });
      if (res.ok && (res.headers.get('content-type') || '').startsWith('image/')) {
        fs.writeFileSync(`${OUT_DIR}/${id}_1.jpg`, Buffer.from(await res.arrayBuffer()));
      }
    } catch { /* ignore */ }
  }
  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${id}`,
      fields: { image_data: { stringValue: localPath || m.url }, image_data_2: { stringValue: '' } },
    },
    updateMask: { fieldPaths: ['image_data', 'image_data_2'] },
  });
}

for (let i = 0; i < writes.length; i += 200) {
  const res = await fetch(`${FIREBASE}:batchWrite`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ writes: writes.slice(i, i + 200) }),
  });
  if (!res.ok) { console.error('batchWrite failed:', await res.text()); process.exit(1); }
  console.log(`Da gan ${i + Math.min(200, writes.length - i)}/${writes.length}`);
}
console.log('XONG');
