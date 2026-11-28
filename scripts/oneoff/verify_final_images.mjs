import fs from 'fs';
import crypto from 'crypto';

const PROJECT = 'hddshop-bea07';
const FIREBASE = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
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

const expected = JSON.parse(fs.readFileSync('scripts/final_product_images.json', 'utf8'));
const token = await getAccessToken();
let pageToken = '';
let checked = 0;
const problems = [];
do {
  const url = `${FIREBASE}/products?pageSize=300` + (pageToken ? `&pageToken=${pageToken}` : '');
  const res = await fetch(url, { headers: { Authorization: 'Bearer ' + token } }).then(r => r.json());
  if (!res.documents) break;
  for (const doc of res.documents) {
    const id = doc.name.split('/').pop();
    const raw = doc.fields?.image_data?.stringValue || '';
    const exp = expected[id];
    if (!exp) {
      problems.push(`${id}: no expected entry`);
      continue;
    }
    if (!raw.startsWith('data:image/jpeg;base64,')) {
      problems.push(`${id}: not base64`);
      continue;
    }
    const jpg = Buffer.from(raw.split(',')[1], 'base64');
    const md5 = crypto.createHash('md5').update(jpg).digest('hex');
    if (md5 !== exp.md5) {
      problems.push(`${id}: md5 mismatch (doc ${md5.slice(0, 8)} vs expected ${exp.md5.slice(0, 8)})`);
    }
    checked += 1;
  }
  pageToken = res.nextPageToken || '';
} while (pageToken);

console.log(`Checked ${checked}/${Object.keys(expected).length} products`);
console.log(problems.length ? problems.join('\n') : 'ALL MATCH');
process.exit(problems.length ? 1 : 0);
