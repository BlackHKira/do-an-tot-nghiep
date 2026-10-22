// scripts/replace_wikimedia_images.mjs
// Thay ảnh đang nằm trên upload.wikimedia.org bằng ảnh tương đương trên
// live.staticflickr.com (Flickr) — Wikimedia chặn/rate-limit theo IP nên ảnh
// có thể không hiện khi mở nhiều thẻ cùng lúc.
//
// Cách làm: tìm lại ảnh theo đúng tên sản phẩm nhưng chỉ lấy nguồn Flickr
// (Openverse hỗ trợ tham số source=flickr), chấm điểm độ liên quan, verify
// HTTP 200 + content-type image/*, không dùng lại URL đã có.
// Nếu không tìm được -> ảnh dự phòng theo danh mục (Unsplash).
//
// CÁCH CHẠY:
//   node scripts/replace_wikimedia_images.mjs           # dry-run
//   node scripts/replace_wikimedia_images.mjs --write
import fs from 'fs';
import { CURATED } from './curated_images.mjs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const OPENVERSE = 'https://api.openverse.org/v1/images/';
const WRITE = process.argv.includes('--write');
const BAD_HOST = 'upload.wikimedia.org';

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

const STOP = new Set([
  'the', 'and', 'for', 'with', 'plus', 'new', 'inch', 'gb', 'tb', 'ssd',
  'hdd', 'ram', 'rom', 'core', 'intel', 'amd', 'ryzen', 'rtx', 'gtx', 'lcd',
  'oled', 'led', 'mhd', 'uhd', 'wifi', 'bluetooth', 'type', 'c', 'model',
  'series', 'edition', 'pro', 'max', 'mini', 'ultra', 'se', 'year',
  'dien-thoai', 'laptop', 'may-tinh-bang', 'pc-nguyen-bo', 'linh-kien-pc',
  'man-hinh', 'gaming-gear', 'am-thanh', 'camera', 'smartwatch', 'phu-kien',
]);

function significantTokens(name) {
  return name
    .toLowerCase()
    .replace(/\([^)]*\)/g, ' ')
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

function score(result, tokens) {
  const haystack = [
    result.title || '',
    result.creator || '',
    ...(result.tags || []).map((t) => (typeof t === 'string' ? t : t.name || '')),
  ].join(' ').toLowerCase();
  let s = 0;
  for (const t of tokens) if (haystack.includes(t)) s += 1;
  return s;
}

async function search(query, pageSize = 20) {
  const url = `${OPENVERSE}?q=${encodeURIComponent(query)}&page_size=${pageSize}&source=flickr&mature=false`;
  try {
    const res = await fetch(url, { headers: { 'User-Agent': 'dhhshop-seed/1.0' } });
    if (!res.ok) return [];
    return (await res.json()).results || [];
  } catch {
    return [];
  }
}

async function isValidImage(url) {
  try {
    const res = await fetch(url, { method: 'HEAD', headers: { 'User-Agent': 'dhhshop-seed/1.0' } });
    return res.ok && (res.headers.get('content-type') || '').startsWith('image/');
  } catch {
    return false;
  }
}

const products = await fetchProducts();
const used = new Set(products.map((p) => p.image).filter(Boolean));
const targets = products.filter((p) => p.image.includes(BAD_HOST));
console.log(`Tong san pham: ${products.length}`);
console.log(`Anh tren ${BAD_HOST}: ${targets.length}`);

const writes = [];
let replaced = 0;
let fallback = 0;

for (const p of targets) {
  const tokens = significantTokens(p.name);
  const candidates = new Map();
  for (const q of queriesFor(p)) {
    const results = await search(q);
    for (const r of results) {
      const url = r.url || r.thumbnail;
      if (!url || !/^https?:\/\//.test(url)) continue;
      if (url.includes(BAD_HOST)) continue;
      if (used.has(url)) continue;
      const s = score(r, tokens);
      if (s < 1) continue;
      const prev = candidates.get(url);
      if (prev === undefined || s > prev) candidates.set(url, s);
    }
    if (candidates.size >= 6) break;
  }

  const ranked = [...candidates.entries()].sort((a, b) => b[1] - a[1]);
  let picked = null;
  for (const [url] of ranked) {
    if (used.has(url)) continue;
    if (await isValidImage(url)) {
      picked = url;
      break;
    }
  }

  if (!picked) {
    const pool = (CURATED[p.cat] || []).filter((u) => !used.has(u));
    for (const url of pool) {
      if (await isValidImage(url)) {
        picked = url;
        fallback += 1;
        break;
      }
    }
  }

  if (!picked) {
    console.log(`  !! khong tim duoc anh cho ${p.name}`);
    continue;
  }

  used.add(picked);
  replaced += 1;
  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${p.id}`,
      fields: { image_data: { stringValue: picked } },
    },
    updateMask: { fieldPaths: ['image_data'] },
  });
  console.log(`  ${p.name}\n     -> ${picked.slice(0, 95)}`);
}

console.log(`\nThay: ${replaced} (${replaced - fallback} anh Flickr, ${fallback} anh du phong)`);

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi.');
  process.exit(0);
}
if (!writes.length) {
  console.log('Khong co gi de ghi.');
  process.exit(0);
}

const token = await getAccessToken();
const res = await fetch(`${FIREBASE}:batchWrite`, {
  method: 'POST',
  headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
  body: JSON.stringify({ writes }),
});
if (!res.ok) {
  console.error('batchWrite failed:', await res.text());
  process.exit(1);
}
console.log(`XONG — da thay ${writes.length} anh.`);
