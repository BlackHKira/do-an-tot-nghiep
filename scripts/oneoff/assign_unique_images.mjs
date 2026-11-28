// scripts/assign_unique_images.mjs
// Gán ảnh DUY NHẤT cho từng sản phẩm trong Firestore (collection `products`).
//
// VÌ SAO CẦN:
//   Lần migrate trước (scripts/apply_product_updates.mjs) gán ảnh theo từ khoá ->
//   nhiều sản phẩm dùng chung 1 ảnh (200 sản phẩm chỉ có 34 ảnh khác nhau).
//   Script này đảm bảo MỖI sản phẩm MỘT ảNH RIÊNG.
//
// CÁCH CHẠY:
//   node scripts/assign_unique_images.mjs                 # xem trước khi ghi (dry-run)
//   node scripts/apply_unique_images.mjs --write          # ghi vào Firestore
//
// NGUON ANH:
//   1. Openverse API (https://api.openverse.org) - khong can API key, tra ve anh
//      thật theo tu khoa (dang muc san pham), moi ket qua khu vuc khac nhau.
//   2. Fallback: placehold.co voi ten san pham - luon ton tai, khong trung.
//
// ANH DUOC DUNG:
import fs from 'fs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = 'https://firestore.googleapis.com/v1';
const OPENVERSE = 'https://api.openverse.org/v1/images/';
const WRITE = process.argv.includes('--write');

// ── Firebase auth (reuse token cua firebase-tools) ──────────────────────────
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

// ── Firestore: doc san pham ────────────────────────────────────────────────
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
      });
    }
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return products;
}

// ── Openverse: tim anh theo tu khoa ────────────────────────────────────────
const QUERIES = {
  'dien-thoai': ['smartphone', 'mobile phone', 'cell phone'],
  laptop: ['laptop computer', 'notebook computer', 'macbook'],
  'may-tinh-bang': ['tablet computer', 'ipad tablet'],
  'pc-nguyen-bo': ['desktop computer', 'computer tower', 'all in one pc'],
  'linh-kien-pc': ['computer hardware', 'graphics card', 'cpu processor', 'motherboard', 'memory chip', 'solid state drive', 'computer case'],
  'man-hinh': ['computer monitor', 'gaming monitor', 'ultrawide monitor'],
  'gaming-gear': ['mechanical keyboard', 'computer mouse', 'gaming headset', 'gaming chair', 'mousepad'],
  'am-thanh': ['wireless earbuds', 'headphones', 'bluetooth speaker', 'soundbar'],
  camera: ['digital camera', 'security camera', 'action camera', 'webcam'],
  smartwatch: ['smartwatch', 'smart watch', 'fitness tracker'],
  'phu-kien': ['power adapter charger', 'power bank', 'usb hub', 'backpack', 'laptop stand'],
};

async function searchOpenverse(query, page = 1) {
  const url = `${OPENVERSE}?q=${encodeURIComponent(query)}&page_size=20&page=${page}&mature=false`;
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

/// Kiem tra anh co that (HTTP 200 + content-type image/*) truoc khi gan.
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

async function poolForCategory(cat) {
  const queries = QUERIES[cat] || ['technology', 'computer hardware'];
  const urls = new Set();
  for (const q of queries) {
    for (const page of [1, 2]) {
      const results = await searchOpenverse(q, page);
      for (const r of results) {
        // Uu tien URL goc (flickr/wikimedia...) — it hon endpoint proxy /thumb/ cua Openverse.
        if (r.url && /^https?:\/\//.test(r.url)) urls.add(r.url);
        if (r.thumbnail && /^https?:\/\//.test(r.thumbnail)) urls.add(r.thumbnail);
      }
      if (results.length === 0) break;
    }
  }
  return [...urls];
}

/// Kiem tra nhieu anh cung luc (gioi han 12 luong) de nhanh hon.
async function filterValid(pool, need) {
  const valid = [];
  const queue = [...pool];
  const workers = Array.from({ length: 12 }, async () => {
    while (queue.length && valid.length < need) {
      const url = queue.shift();
      if (await isValidImage(url)) valid.push(url);
    }
  });
  await Promise.all(workers);
  return valid;
}

function fallbackUrl(product) {
  const label = encodeURIComponent(`${product.name}`.slice(0, 40));
  const bg = ['e2e8f0', 'dbeafe', 'dcfce7', 'fef3c7', 'fee2e2', 'ede9fe'][
    product.id.length % 6
  ];
  return `https://placehold.co/600x450?text=${label}&bg=${bg}`;
}

// ── Chu trinh chinh ───────────────────────────────────────────────────────
const products = await fetchProducts();
console.log(`San pham trong Firestore: ${products.length}`);

// Gom theo danh muc
const byCat = {};
for (const p of products) {
  (byCat[p.cat] ||= []).push(p);
}

const assignments = new Map(); // productId -> image url
const used = new Set();
let fallbackCount = 0;

for (const [cat, items] of Object.entries(byCat)) {
  console.log(`\n[${cat}] ${items.length} san pham - dang tai anh ung vien...`);
  const pool = await poolForCategory(cat);

  // Kiem tra anh nao that, bo anh hong.
  const valid = await filterValid(
    pool.filter((u) => !used.has(u)),
    items.length,
  );
  console.log(`  pool: ${pool.length} url -> ${valid.length} url hop le`);

  let i = 0;
  for (const p of items) {
    if (i < valid.length) {
      assignments.set(p.id, valid[i]);
      used.add(valid[i]);
      i += 1;
    } else {
      assignments.set(p.id, fallbackUrl(p));
      used.add(fallbackUrl(p));
      fallbackCount += 1;
    }
  }
}

// Thong ke
const distinct = new Set(assignments.values());
console.log(`\n=== KET QUA ===`);
console.log(`Gan anh: ${assignments.size}`);
console.log(`Anh duy nhat: ${distinct.size}`);
console.log(`Fallback placehold: ${fallbackCount}`);

// Kiem tra trung
const counts = {};
for (const url of assignments.values()) counts[url] = (counts[url] || 0) + 1;
const dup = Object.entries(counts).filter(([, v]) => v > 1);
console.log(`Anh bi trung con: ${dup.length}`);

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi vao Firestore.');
  process.exit(0);
}

// ── Ghi vao Firestore ──────────────────────────────────────────────────────
const token = await getAccessToken();
const writes = [...assignments.entries()].map(([id, url]) => ({
  update: {
    name: `projects/${PROJECT}/databases/(default)/documents/products/${id}`,
    fields: { image_data: { stringValue: url } },
  },
  updateMask: { fieldPaths: ['image_data'] },
}));

const chunkSize = 200;
for (let i = 0; i < writes.length; i += chunkSize) {
  const chunk = writes.slice(i, i + chunkSize);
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
  console.log(
    `Da gan ${i + chunk.length}/${writes.length} san pham`,
  );
}
console.log('XONG — moi san pham mot anh rieng.');
