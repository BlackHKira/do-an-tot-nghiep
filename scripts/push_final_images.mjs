import fs from 'fs';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const FILE = 'scripts/final_product_images.json';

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

function fieldValue(value) {
  return { stringValue: value };
}

const token = await getAccessToken();
const images = JSON.parse(fs.readFileSync(FILE, 'utf8'));
const entries = Object.values(images);

const missing = entries.filter(e => !e.image_data || !e.image_data.startsWith('data:image/jpeg;base64,'));
if (missing.length) {
  console.error('Entries missing image_data:', missing.map(e => e.id).join(', '));
  process.exit(1);
}
if (entries.length !== 200) {
  console.error(`Expected 200 entries, got ${entries.length}`);
  process.exit(1);
}

const hashes = new Set();
for (const e of entries) {
  if (hashes.has(e.md5)) {
    console.error('Duplicate image hash:', e.id, e.md5);
    process.exit(1);
  }
  hashes.add(e.md5);
}

const chunks = [];
for (let i = 0; i < entries.length; i += 40) chunks.push(entries.slice(i, i + 40));

console.log(`Updating ${entries.length} products (${hashes.size} unique images)...`);
for (let c = 0; c < chunks.length; c += 1) {
  const writes = chunks[c].map(e => ({
    update: {
      name: `projects/${PROJECT}/databases/(default)/documents/products/${e.id}`,
      fields: {
        image_data: fieldValue(e.image_data),
        image_data_2: fieldValue(''),
      },
    },
    updateMask: { fieldPaths: ['image_data', 'image_data_2'] },
  }));
  const resp = await fetch(`${FIREBASE}:commit`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Authorization: 'Bearer ' + token },
    body: JSON.stringify({ writes }),
  });
  if (!resp.ok) {
    console.error(`Chunk ${c + 1} failed:`, await resp.text());
    process.exit(1);
  }
  console.log(`  updated chunk ${c + 1}/${chunks.length}`);
}

// Verify
let pageToken = '';
const kinds = {};
let total = 0;
do {
  const url = `${FIREBASE}/products?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
  const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
  if (!res.documents) break;
  for (const doc of res.documents) {
    total += 1;
    const img = doc.fields?.image_data?.stringValue || '';
    const kind = img.startsWith('data:image') ? 'base64' : img.startsWith('http') ? 'url' : img ? 'path' : 'empty';
    kinds[kind] = (kinds[kind] || 0) + 1;
  }
  pageToken = res.nextPageToken || '';
} while (pageToken);

console.log('Verify:', { total, ...kinds });
if (kinds.base64 !== 200) process.exit(1);
console.log('DONE');
