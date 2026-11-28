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
const fieldCounts = {};
section:
do {
  const url = `https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents/products?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
  const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
  if (!res.documents) break;
  for (const doc of res.documents) {
    for (const k of Object.keys(doc.fields || {})) fieldCounts[k] = (fieldCounts[k] || 0) + 1;
  }
  pageToken = res.nextPageToken || '';
} while (pageToken);

console.log(fieldCounts);

const sample = await fetch('https://firestore.googleapis.com/v1/projects/hddshop-bea07/databases/(default)/documents/products/acer-aspire-7', {
  headers: { Authorization: 'Bearer ' + token },
}).then(r => r.json());
console.log(JSON.stringify(sample, null, 2).slice(0, 2500));
