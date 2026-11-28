// scripts/assign_matching_images.mjs
// Gán ảnh ĐÚNG VỚI TỪNG SẢN PHẨM (không trùng, không sai nội dung).
//
// VÌ SAO CẦN:
//   - assign_unique_images.mjs: ảnh đúng "danh mục" nhưng nhiều ảnh vô nghĩa
//     (người, hoa, bàn làm việc) -> sai nghĩa với sản phẩm.
//   - apply_product_updates.mjs (cũ): ảnh đúng nhưng 200 sản phẩm chỉ 34 ảnh -> trùng.
//
// CÁCH LÀM:
//   1. Với từng sản phẩm, tạo query từ TÊN + THƯƠNG HIỆU + MODEL
//      (bỏ phần thông số kỹ thuật trong ngoặc).
//   2. Gọi Openverse API (không cần key) -> ảnh thật của đúng thiết bị đó.
//   3. Chấm điểm ứng viên theo số từ khóa trùm trong title/tags, chỉ nhận
//      ứng viên có điểm >= 1 (tránh ảnh lạc đề).
//   4. Kiểm tra HTTP 200 + content-type image/* rồi mới gán.
//   5. Mỗi URL chỉ dùng 1 lần -> KHÔNG TRÙNG.
//   6. Hết ảnh -> fallback ảnh dự phòng của danh mục, cuối cùng là placehold.co.
//
// CÁCH CHẠY:
//   node scripts/assign_matching_images.mjs                # dry-run, gán lại toàn bộ
//   node scripts/assign_matching_images.mjs --write        # ghi Firestore
//   node scripts/assign_matching_images.mjs --only-missing # chỉ gán SP chưa có ảnh
//   node scripts/assign_matching_images.mjs --only-missing --write
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = 'https://firestore.googleapis.com/v1';
const OPENVERSE = 'https://api.openverse.org/v1/images/';
const WRITE = process.argv.includes('--write');

// ── Firebase auth ──────────────────────────────────────────────────────────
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
    const url =
      `${FIREBASE}/projects/${PROJECT}/databases/(default)/documents/products?pageSize=300` +
      (pageToken ? `&pageToken=${pageToken}` : '');
    const res = await fetch(url, {
      headers: { Authorization: 'Bearer ' + token },
    }).then((r) => r.json());
    if (!res.documents) break;
    for (const doc of res.documents) {
      const f = doc.fields;
      products.push({
        id: doc.name.split('/').pop(),
        name: f.name?.stringValue || '',
        cat: f.category_id?.stringValue || '',
        sku: f.sku?.stringValue || '',
        image: f.image_data?.stringValue || '',
      });
    }
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return products;
}

// ── Chuẩn hoá tên sản phẩm để query ───────────────────────────────────────
const STOP = new Set([
  'the', 'and', 'for', 'with', 'plus', 'new', 'inch', 'gb', 'tb', 'ssd',
  'hdd', 'ram', 'rom', 'core', 'intel', 'amd', 'ryzen', 'rtx', 'gtx', 'lcd',
  'oled', 'led', 'mhd', 'uhd', 'wifi', 'bluetooth', 'type', 'c', 'model',
  'series', 'edition', 'plus', 'pro', 'max', 'mini', 'ultra', 'se', 'year',
  'dien-thoai', 'laptop', 'may-tinh-bang', 'pc-nguyen-bo', 'linh-kien-pc',
  'man-hinh', 'gaming-gear', 'am-thanh', 'camera', 'smartwatch', 'phu-kien',
]);

function significantTokens(name) {
  return name
    .toLowerCase()
    .replace(/\([^)]*\)/g, ' ') // bo phan thong so trong ngoac
    .replace(/[^\p{L}\p{N}\s.+-]/gu, ' ')
    .split(/\s+/)
    .map((t) => t.trim())
    .filter((t) => t.length >= 3 && !STOP.has(t) && !/^\d+gb$/i.test(t));
}

function queriesFor(product) {
  const base = product.name.replace(/\([^)]*\)/g, '').trim();
  const tokens = significantTokens(base);
  const out = [];
  if (base) out.push(base);
  if (tokens.length >= 2) out.push(tokens.slice(0, 3).join(' '));
  if (tokens.length >= 1) out.push(tokens[0]);
  return [...new Set(out)].slice(0, 3);
}

// ── Openverse ──────────────────────────────────────────────────────────────
async function search(query, pageSize = 20) {
  const url = `${OPENVERSE}?q=${encodeURIComponent(query)}&page_size=${pageSize}&mature=false`;
  try {
    const res = await fetch(url, {
      headers: { 'User-Agent': 'dhhshop-seed/1.0 (seed script)' },
    });
    if (!res.ok) return [];
    const json = await res.json();
    return json.results || [];
  } catch {
    return [];
  }
}

function score(result, tokens) {
  const haystack = [
    result.title || '',
    result.creator || '',
    ...(result.tags || []).map((t) => (typeof t === 'string' ? t : t.name || '')),
  ]
    .join(' ')
    .toLowerCase();
  let s = 0;
  for (const t of tokens) if (haystack.includes(t)) s += 1;
  return s;
}

async function isValidImage(url) {
  try {
    const res = await fetch(url, {
      method: 'HEAD',
      headers: { 'User-Agent': 'dhhshop-seed/1.0' },
    });
    if (!res.ok) return false;
    const type = res.headers.get('content-type') || '';
    return type.startsWith('image/');
  } catch {
    return false;
  }
}

// ── Chạy ───────────────────────────────────────────────────────────────────
const ONLY_MISSING = process.argv.includes('--only-missing');
const allProducts = await fetchProducts();
console.log(`San pham: ${allProducts.length}`);

const products = ONLY_MISSING
  ? allProducts.filter((p) => !p.image)
  : allProducts;
console.log(`Can gan anh: ${products.length}${ONLY_MISSING ? ' (--only-missing)' : ''}`);

const assignments = new Map();
// URL đã dùng cho sản phẩm khác -> không được gán trùng
const used = new Set(allProducts.map((p) => p.image).filter(Boolean));
const stats = { exact: 0, fallback: 0, placeholder: 0 };
const missing = [];

for (const p of products) {
  const tokens = significantTokens(p.name);
  const queries = queriesFor(p);
  const candidates = new Map(); // url -> score

  for (const q of queries) {
    const results = await search(q);
    for (const r of results) {
      const url = r.url || r.thumbnail;
      if (!url || !/^https?:\/\//.test(url)) continue;
      const s = score(r, tokens);
      if (s < 1) continue; // bo anh khong lien quan
      const prev = candidates.get(url);
      if (prev === undefined || s > prev) candidates.set(url, s);
    }
    if (candidates.size >= 8) break;
  }

  // uu tien diem cao, khong dung lai URL da gan
  const ranked = [...candidates.entries()].sort((a, b) => b[1] - a[1]);
  let picked = null;
  for (const [url] of ranked) {
    if (used.has(url)) continue;
    if (await isValidImage(url)) {
      picked = url;
      break;
    }
  }

  if (picked) {
    assignments.set(p.id, picked);
    used.add(picked);
    stats.exact += 1;
  } else {
    missing.push(p);
  }
}

// ── Fallback: dung anh du phong cua danh muc ───────────────────────────────
if (missing.length) {
  console.log(`\n${missing.length} san pham chua tim duoc anh -> dung anh du phong theo danh muc`);
  const byCat = {};
  for (const p of missing) (byCat[p.cat] ||= []).push(p);

  const CAT_QUERY = {
    'dien-thoai': 'smartphone product photo',
    laptop: 'laptop computer product photo',
    'may-tinh-bang': 'tablet computer product photo',
    'pc-nguyen-bo': 'desktop computer tower product photo',
    'linh-kien-pc': 'computer hardware component product photo',
    'man-hinh': 'computer monitor product photo',
    'gaming-gear': 'gaming keyboard mouse headset product photo',
    'am-thanh': 'headphones earbuds speaker product photo',
    camera: 'digital camera product photo',
    smartwatch: 'smartwatch product photo',
    'phu-kien': 'charger power bank usb hub product photo',
  };

  for (const [cat, items] of Object.entries(byCat)) {
    const results = await search(CAT_QUERY[cat] || 'electronics product photo', 40);
    const pool = [];
    for (const r of results) {
      const url = r.url || r.thumbnail;
      if (url && /^https?:\/\//.test(url) && !used.has(url)) pool.push(url);
    }
    const curated = (CURATED[cat] || []).filter((u) => !used.has(u));
    let ci = 0;
    let i = 0;
    for (const p of items) {
      let picked = null;
      while (i < pool.length) {
        const url = pool[i++];
        if (used.has(url)) continue;
        if (await isValidImage(url)) {
          picked = url;
          break;
        }
      }
      if (!picked && ci < curated.length) {
        const url = curated[ci++];
        if (await isValidImage(url)) picked = url;
      }
      if (picked) {
        assignments.set(p.id, picked);
        used.add(picked);
        stats.fallback += 1;
      } else {
        const label = encodeURIComponent(p.name.slice(0, 40));
        const bg = ['e2e8f0', 'dbeafe', 'dcfce7', 'fef3c7', 'fee2e2', 'ede9fe'][
          p.id.length % 6
        ];
        assignments.set(p.id, `https://placehold.co/600x450?text=${label}&bg=${bg}`);
        used.add(`ph:${p.id}`);
        stats.placeholder += 1;
      }
    }
  }
}

// ── Thong ke ───────────────────────────────────────────────────────────────
const distinct = new Set(assignments.values());
console.log('\n=== KET QUA ===');
console.log(`Gan anh: ${assignments.size}`);
console.log(`Anh duy nhat: ${distinct.size}`);
console.log(`Anh khop ten san pham: ${stats.exact}`);
console.log(`Anh du phong theo danh muc: ${stats.fallback}`);
console.log(`Anh placeholder: ${stats.placeholder}`);

if (missing.length) {
  console.log('\nSan pham chua co anh khop:');
  for (const p of missing) console.log('  -', p.name, `[${p.cat}]`);
}

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi vao Firestore.');
  process.exit(0);
}

// ── Ghi Firestore ──────────────────────────────────────────────────────────
const token = await getAccessToken();
const writes = [...assignments.entries()].map(([id, url]) => ({
  update: {
    name: `projects/${PROJECT}/databases/(default)/documents/products/${id}`,
    fields: { image_data: { stringValue: url } },
  },
  updateMask: { fieldPaths: ['image_data'] },
}));

for (let i = 0; i < writes.length; i += 200) {
  const chunk = writes.slice(i, i + 200);
  const res = await fetch(
    `${FIREBASE}/projects/${PROJECT}/databases/(default)/documents:commit`,
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token,
      },
      body: JSON.stringify({ writes: chunk }),
    },
  );
  if (!res.ok) {
    console.error('Chunk failed:', await res.text());
    process.exit(1);
  }
  console.log(`Da gan ${i + chunk.length}/${writes.length}`);
}
console.log('XONG');
