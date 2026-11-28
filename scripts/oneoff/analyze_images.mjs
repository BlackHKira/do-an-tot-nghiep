import fs from 'fs';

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

async function fetchAllProducts() {
  const token = await getAccessToken();
  let pageToken = '';
  const products = [];
  do {
    const url =
      'https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents/products?pageSize=300' +
      (pageToken ? '&pageToken=' + pageToken : '');
    const res = await fetch(url, {
      headers: { Authorization: 'Bearer ' + token },
    }).then((r) => r.json());
    if (!res.documents) break;
    for (const doc of res.documents) {
      const id = doc.name.split('/').pop();
      const f = doc.fields;
      products.push({
        id,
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

const products = await fetchAllProducts();
const byImg = {};
for (const p of products) {
  byImg[p.image] = (byImg[p.image] || 0) + 1;
}
const entries = Object.entries(byImg).sort((a, b) => b[1] - a[1]);
console.log('total products:', products.length);
console.log('distinct images:', entries.length);
console.log('--- duplicates (top 25) ---');
for (const [k, v] of entries.slice(0, 25)) {
  console.log(String(v).padStart(3), k.replace('https://images.unsplash.com/', '').split('?')[0]);
}
fs.writeFileSync(
  'scripts/products_full.json',
  JSON.stringify(products, null, 2),
  'utf8',
);
console.log('wrote scripts/products_full.json');
