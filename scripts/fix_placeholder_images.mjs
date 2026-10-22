// scripts/fix_placeholder_images.mjs
// Gan anh THAT cho cac san pham dang bi placeholder (placehold.co).
// Chi xu ly nhung san pham co image_data bat dau bang 'https://placehold.co'.
import fs from 'fs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = 'https://firestore.googleapis.com/v1';
const WRITE = process.argv.includes('--write');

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
        image: f.image_data?.stringValue || '',
      });
    }
    pageToken = res.nextPageToken || '';
  } while (pageToken);
  return products;
}

// Anh Unsplash da kiem tra HTTP 200 truoc day, dung theo danh muc.
const CURATED = {
  'dien-thoai': [
    'https://images.unsplash.com/photo-1592750475338-74b7b21085ab?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1610945415295-d9bbf067e59c?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1598327105666-5b89351aff97?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1580910051074-3eb694886505?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1511707171634-5f897ff02aa9?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1567581935884-3349723552ca?w=500&auto=format&fit=crop&q=80',
  ],
  laptop: [
    'https://images.unsplash.com/photo-1517336714731-489689fd1ca8?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1496181133206-80ce9b88a853?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1603302576837-37561b2e2302?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1531297484001-80022131f5a1?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1588872657578-7efd1f1555ed?w=500&auto=format&fit=crop&q=80',
  ],
  'may-tinh-bang': [
    'https://images.unsplash.com/photo-1544244015-0df4b3ffc6b0?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1561154464-82e9adf32764?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1585790050230-5dd28404ccb9?w=500&auto=format&fit=crop&q=80',
  ],
  'pc-nguyen-bo': [
    'https://images.unsplash.com/photo-1593640408182-31c70c8268f5?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1587202372775-e229f172b9d7?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1591799264318-7e6ef8ddb7ea?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1547082299-de196ea013d6?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?w=500&auto=format&fit=crop&q=80',
  ],
  'linh-kien-pc': [
    'https://images.unsplash.com/photo-1555680202-c86f0e12f086?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1587202372634-32705e3bf49c?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1518770660439-4636190af475?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1562976540-1502c2145186?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1597872200969-2b65d56bd16b?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1544652478-6653e09f18a2?w=500&auto=format&fit=crop&q=80',
  ],
  'man-hinh': [
    'https://images.unsplash.com/photo-1547658719-da2b51169166?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1585792180666-f7547e67f835?w=500&auto=format&fit=crop&q=80',
  ],
  'gaming-gear': [
    'https://images.unsplash.com/photo-1587829741301-dc798b83add3?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1615663245857-ac93bb7c39e7?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1546435770-a3e426bf472b?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1598550476439-6847785fcea6?w=500&auto=format&fit=crop&q=80',
  ],
  'am-thanh': [
    'https://images.unsplash.com/photo-1600294037681-c80b4cb5b434?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1545454675-3531b543be5d?w=500&auto=format&fit=crop&q=80',
  ],
  camera: [
    'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1557597774-9d273605dfa9?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?w=500&auto=format&fit=crop&q=80',
  ],
  smartwatch: [
    'https://images.unsplash.com/photo-1508685096489-7aacd43bd3b1?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1575311373937-040b8e1fd5b6?w=500&auto=format&fit=crop&q=80',
  ],
  'phu-kien': [
    'https://images.unsplash.com/photo-1583863788434-e58a36330cf0?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1609592806596-b33364f0ea68?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1625842268584-8f3296236761?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=500&auto=format&fit=crop&q=80',
    'https://images.unsplash.com/photo-1527864550417-7fd91fc51a46?w=500&auto=format&fit=crop&q=80',
  ],
};

async function isValidImage(url) {
  try {
    const res = await fetch(url, {
      method: 'HEAD',
      headers: { 'User-Agent': 'dhhshop-seed/1.0' },
    });
    return res.ok && (res.headers.get('content-type') || '').startsWith('image/');
  } catch {
    return false;
  }
}

const products = await fetchProducts();
const placeholders = products.filter((p) => p.image.startsWith('https://placehold.co'));
console.log(`San pham placeholder: ${placeholders.length}`);
for (const p of placeholders) console.log('  -', p.name, `[${p.cat}]`);

const used = new Set(products.map((p) => p.image).filter((i) => !i.startsWith('https://placehold.co')));
const writes = [];
for (const p of placeholders) {
  const pool = (CURATED[p.cat] || []).filter((u) => !used.has(u));
  let picked = null;
  for (const url of pool) {
    if (await isValidImage(url)) {
      picked = url;
      used.add(url);
      break;
    }
  }
  if (!picked) {
    console.log(`  !! khong tim duoc anh cho ${p.name}`);
    continue;
  }
  writes.push({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${p.id}`,
      fields: { image_data: { stringValue: picked } },
    },
    updateMask: { fieldPaths: ['image_data'] },
  });
  console.log(`  -> ${p.name} : ${picked.slice(0, 70)}`);
}

if (!WRITE) {
  console.log('\nDRY-RUN — them --write de ghi.');
  process.exit(0);
}
if (!writes.length) {
  console.log('Khong co gi de ghi.');
  process.exit(0);
}

const token = await getAccessToken();
const res = await fetch(
  `${FIREBASE}/projects/${PROJECT}/databases/(default)/documents:commit`,
  {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: 'Bearer ' + token,
    },
    body: JSON.stringify({ writes }),
  },
);
if (!res.ok) {
  console.error('Commit failed:', await res.text());
  process.exit(1);
}
console.log(`XONG — da gan ${writes.length} anh that.`);
