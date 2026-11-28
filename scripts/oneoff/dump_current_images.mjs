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
const rows = [];
do {
  const url = `https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents/products?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
  const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
  if (!res.documents) break;
  for (const doc of res.documents) {
    const f = doc.fields || {};
    const img = f.image_data?.stringValue || '';
    const img2 = f.image_data_2?.stringValue || '';
    const kind = img.startsWith('data:image') ? 'base64' : img.startsWith('http') ? 'url' : img ? 'path' : 'empty';
    rows.push({
      id: doc.name.split('/').pop(),
      name: f.name?.stringValue || '',
      cat: f.category_id?.stringValue || '',
      kind,
      len: img.length,
      head: img.slice(0, 80),
      img2Len: img2.length,
    });
  }
  pageToken = res.nextPageToken || '';
} while (pageToken);

rows.sort((a, b) => a.id.localeCompare(b.id));
fs.writeFileSync('scripts/current_images_state.json', JSON.stringify(rows, null, 2));
const counts = {};
for (const r of rows) counts[r.kind] = (counts[r.kind] || 0) + 1;
console.log('total', rows.length, counts);
for (const r of rows.slice(0, 8)) console.log(r.id, '|', r.kind, r.len, '|', r.head);
