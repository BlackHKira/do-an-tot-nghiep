import fs from 'fs';

const tokenData = JSON.parse(
  fs.readFileSync('C:/Users/black/.config/configstore/firebase-tools.json', 'utf8')
).tokens;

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
  }).then(r => r.json());
  return res.access_token;
}

const token = await getAccessToken();

let pageToken = '';
const products = [];
do {
  const url = 'https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents/products?pageSize=300' + (pageToken ? '&pageToken=' + pageToken : '');
  const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
  if (!res.documents) break;
  for (const doc of res.documents) {
    const id = doc.name.split('/').pop();
    const name = doc.fields?.name?.stringValue || '';
    const cat = doc.fields?.category_id?.stringValue || '';
    products.push({ id, name, cat });
  }
  pageToken = res.nextPageToken || '';
} while (pageToken);

console.log('Total products:', products.length);
fs.writeFileSync('scripts/firestore_all_names.json', JSON.stringify(products, null, 2));

for (const p of products) {
  console.log(`[${p.id}]: "${p.name}"`);
}
